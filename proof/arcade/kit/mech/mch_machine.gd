class_name MchMachine
extends ActBody
## A machine with parts, from data: a hull, guns, eyes, legs or belts. Every part is hit for itself, shows its wounds, breaks off or hangs; the hull
## goes through states, blows up and leaves a burning wreck.
##   var crab := MchMachine.make(MchMachine.read("res://game/crab.json"))          the words of the file: chapter 37; an example: kit/mech/machines
##   world.add_child(crab); crab.place(Vector2(300, 200)); crab.facing = -1; crab.vel.x = -0.4          it drives, its legs follow the ground
##   crab.part_broke.connect(func(id: String) -> void: ...)      crab.state_changed    crab.wrecked
##   crab.aim("gun", hero.middle())    crab.muzzle("gun") -> Vector2    crab.kick("gun")
##   crab.get_in(hero)    crab.get_out()          for who has "ride": he jumps into the seat, it fights on his side, and throws him out when it is beaten
##   crab.take({"at": Vector2(436, 146), "dir": 1, "damage": 4, "weight": 2})      the same hit Dictionary as ActFoe.take; "at" says which part
## A blow that reaches several parts hurts one, the smaller ones first. Paint it before the game with kit/mech/tools/mech.gd.

signal part_broke(id: String)
signal state_changed(number: int)
signal wrecked
signal was_hit(id: String, damage: int)
signal entered(who: ActBody)
signal left(who: ActBody, thrown: bool)

const FALL: float = 0.24               # px a step and step
const SAME_BLOW: int = 12              # steps in which one blow of one body counts once
const TURN: float = 2.5                # degrees a step a gun turns
const WHITE_EVERY: int = 20            # steps between two white pictures of one part: under 3 a second, however fast it is shot at
const LIGHT: Shader = preload("mch_light.gdshader")
const CRATE: Dictionary = {"name": "crate", "ramps": [["#22242c", "#4a4e5a", "#7c828e", "#b4bac4"]], "parts": [
	{"id": "hull", "hp": 10, "shape": [["poly", 0, [-20, 0, 20, 0, 20, -36, -20, -36]], ["seam", 0, [-18, -34, 18, -2]], ["seam", 0, [18, -34, -18, -2]]]}]}
const DIES: int = 40                   # steps from the last hit to the big blast

var data: Dictionary
var sheet: MchSheet
var team: int = ActBox.FOE
var parts: Dictionary = {}             # id -> Part, in the order they are drawn
var main: Part
var stage: int = 0                     # 0 whole, then the number of its state
var gone: bool = false                 # beaten: it can not be hit any more
var dead: int = -1                     # steps since then
var rider: ActBody = null              # who sits in it
var _enter: int = 0                    # steps until he sits
var _from: Vector2
var _rig: Node2D
var _phase: float = 0.0
var _pace: float = 9.0                 # px of the ground in one round of the pictures of legs or belts
var _bob: float = 0.0
var _bob_speed: float = 0.0
var _sink: float = 0.0
var _burn: Array[BngBlast] = []
var _last: Dictionary = {}             # the blow that hit last: from, name, blow (its number, if it has one), step
var _t: int = 0


class Part extends RefCounted:
	var id: String
	var data: Dictionary
	var hp: float = 0.0                # 0 from the start: it can not break, hits go to what it sits on
	var most: float = 0.0
	var gone: bool = false
	var hangs: bool = false
	var condition: int = 0
	var number: int = 0                # of its picture
	var angle: float = 0.0             # degrees, of a part that aims
	var want: float = 0.0
	var swing: float = 0.0             # radians from straight down, of a part that hangs
	var swing_speed: float = 0.0
	var back: float = 0.0              # px it is kicked back
	var flash: int = -99               # the step until which it is white
	var sprite: Sprite2D
	var box: ActBox


static func read(path: String) -> Dictionary:
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not j is Dictionary:
		push_error("MchMachine: %s is no JSON file with a machine. next: copy kit/mech/machines/kettle_crab.json and change it" % path)
		return {}
	j.file = path
	return j


## With a fault in its data it says so in words, and a grey crate stands in for it.
static func make(of: Dictionary, side: int = ActBox.FOE) -> MchMachine:
	var faults := MchFaults.of(of)
	for f in faults:
		push_error("MchMachine: %s. next: mend %s" % [f, of.get("file", "the data")])
	if not faults.is_empty():
		of = CRATE
	var m := MchMachine.new()
	m.data = of
	m.team = side
	m.sheet = MchSheet.of(of)
	m.painter = func(_body: ActBody, _state: Dictionary) -> void: pass          # its parts are pictures of their own
	m._rig = Node2D.new()
	m.add_child(m._rig)
	for d: Dictionary in of.parts:
		var p := Part.new()
		p.id = d.id
		p.data = d
		p.hp = d.get("hp", 0.0)
		p.most = p.hp
		p.angle = clampf(0.0, d.aims[0], d.aims[1]) if d.has("aims") else 0.0
		p.want = p.angle
		p.sprite = Sprite2D.new()
		p.sprite.centered = false
		p.sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if m.sheet.smooth() else CanvasItem.TEXTURE_FILTER_NEAREST
		p.sprite.region_enabled = true
		p.sprite.texture = m.sheet.texture
		m._rig.add_child(p.sprite)
		m.parts[p.id] = p
		if not d.has("on"):
			m.main = p
		for s: Array in d.shape:
			if s[0] == "leg":
				m._pace = float(s[2][9]) * 4.0 * m.sheet.scale
	var seen: Rect2 = m.sheet.look(m.main.id, "0").box
	m.size = Vector2i(int(seen.size.x * 0.8), int(-seen.position.y - MchSheet.joint(m.main.data).y * m.sheet.scale))
	for turn in 2:                                 # the hull last: a blow on both hurts the part
		for p: Part in m.parts.values():
			if (p == m.main) == (turn == 1):
				p.box = ActBox.make(m, side, m._struck.bind(p.id))
				m.add_child(p.box)
	m._show()
	return m


# --- what it does -----------------------------------------------------------------------------------------------------------------

func _ready() -> void:
	BngBlast.warm(["small", "puff", "trail", "plume", "burn", data.get("wreck", {}).get("blast", "fuel")])          # so that no hit waits for a picture


## Turns a gun toward a place of the world; it needs its time.
func aim(id: String, target: Vector2) -> void:
	var p: Part = parts[id]
	var way := (target - position) * Vector2(facing, 1) - _joint(p).origin
	p.want = clampf(rad_to_deg(way.angle()), p.data.aims[0], p.data.aims[1])


## The end of its barrel, in the world.
func muzzle(id: String) -> Vector2:
	var p: Part = parts[id]
	for s: Array in p.data.shape:
		if s[0] == "tube" and s.size() > 3:
			var end := Vector2(s[2][-3], s[2][-2]).rotated(MchSheet.aim_angle(p.data, p.number)) * sheet.scale
			return position + (_joint(p).origin + end) * Vector2(facing, 1)
	return position + _joint(p).origin * Vector2(facing, 1)


## A shot leaves it: the barrel jumps back, the whole machine feels it, a cartridge flies.
func kick(id: String, hard: float = 5.0) -> void:
	var p: Part = parts[id]
	p.back = hard * sheet.scale
	_bob_speed += hard * 0.16
	BngStorm.on(get_parent()).casing(position + _joint(p).origin * Vector2(facing, 1), Vector2(-facing * randf_range(0.8, 1.8), -2.6) * sheet.scale, true)


## Where a part sits on the machine, in px of the world, facing right.
func _joint(p: Part) -> Transform2D:
	var tilt: float = data.states[stage - 1].get("tilt", 0.0) if stage > 0 else 0.0
	if dead > DIES:
		tilt = data.get("wreck", {}).get("tilt", 5.0)
	var turned := func(d: Dictionary) -> float: return MchSheet.aim_angle(d, parts[d.id].number) if d.has("on") else deg_to_rad(tilt)
	var t := MchSheet.place(data, p.data, turned, Vector2(0, _bob + _sink) / sheet.scale)
	return Transform2D(t.get_rotation(), t.origin * sheet.scale)


func _physics_process(_delta: float) -> void:
	if not ActStep.running():
		return
	_t += 1
	vel.y = minf(vel.y + FALL * sheet.scale, 7.0 * sheet.scale)
	var fast := vel.y
	move(vel)
	if on_floor:
		_bob_speed += maxf(fast - 2.0 * sheet.scale, 0.0) * 0.4
		vel.y = 0.0
	_phase += vel.x * facing / _pace
	_bob_speed = (_bob_speed - _bob * 0.2) * 0.8
	_bob = clampf(_bob + _bob_speed, -4.0 * sheet.scale, 4.0 * sheet.scale)
	for p: Part in parts.values():
		p.angle = move_toward(p.angle, p.want, TURN)
		p.back = move_toward(p.back, 0.0, 0.5 * sheet.scale)
		if p.hangs:
			p.swing_speed = (p.swing_speed - sin(p.swing) * 0.03 - vel.x * facing * 0.002) * 0.985
			p.swing = clampf(p.swing + p.swing_speed, -1.0, 1.0)
	if gone:
		_die_on()
	elif rider != null:
		_carry()
	_show()


func _show() -> void:
	_rig.scale.x = facing
	var purr := 0.0 if gone else float(_t % 14 < 7) * sheet.scale        # the engine runs
	for p: Part in parts.values():
		var condition := str(p.condition)
		if p.hangs:
			condition = "hang"
			p.number = roundi((p.swing / deg_to_rad(120.0) + 0.5) * (MchSheet.HANGS - 1))
		elif p.gone:
			condition = "stump" if dead < DIES else ""
			p.number = 0
		elif dead > DIES:
			condition = "burnt"
			p.number = 0
		elif p.data.has("aims"):
			p.number = MchSheet.aim_number(p.data, p.angle)
		elif MchSheet.moves(p.data):
			p.number = int(fposmod(_phase, 1.0) * MchSheet.PHASES)
			condition = "0"
		var l := sheet.look(p.id, condition, p.number)
		p.sprite.visible = not l.is_empty()
		p.box.on = p.sprite.visible and not p.gone and not gone
		if l.is_empty():
			continue
		var at := _joint(p).origin - Vector2.from_angle(MchSheet.aim_angle(p.data, p.number)) * p.back
		if not MchSheet.moves(p.data):
			at.y -= purr
		p.sprite.region_rect = l.from
		p.sprite.position = at.round() - l.middle
		p.sprite.material = _white(p == main or p.most <= 0.0) if p.flash > _t and not ActJuice.calm else null
		p.box.part = Rect2i(Rect2(at + l.box.position, l.box.size).grow(-2.0 * sheet.scale))
	for i in _burn.size():
		if is_instance_valid(_burn[i]):
			_burn[i].position = (_joint(main) * (_wound(i) * sheet.scale)).round()


static var _whites: Dictionary = {}


## A part turns white, the hull and its belts only lighter.
static func _white(large: bool) -> ShaderMaterial:
	if not _whites.has(large):
		_whites[large] = ShaderMaterial.new()
		_whites[large].shader = LIGHT if large else FxWhite.SHADER
	return _whites[large]


## The highest open wounds: here it smokes.
func _wound(i: int) -> Vector2:
	var many: int = data.states[stage - 1].get("dents", 1) if stage > 0 else 1
	var open: Array = sheet.wounds.slice(0, maxi(many, 1))
	open.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	var box: Rect2 = sheet.look(main.id, "0").box
	return Vector2(open[i % open.size()][0], open[i % open.size()][1]).lerp(box.get_center() / sheet.scale, 0.35)            # from the torn edge a little inward


# --- what is done to it -----------------------------------------------------------------------------------------------------------

func take(hit: Dictionary) -> String:
	var at: Vector2 = hit.get("at", middle())
	var best: Part = main
	var near := INF
	for p: Part in parts.values():
		if p.box.on:
			var r := Rect2(p.box.rect())
			var far := at.distance_to(at.clamp(r.position, r.end)) + (0.5 if p == main else 0.0)
			if far < near:
				near = far
				best = p
	return _hurt(best, hit)


func _struck(hit: Dictionary, id: String) -> String:
	if ["from", "name", "blow"].all(func(word: String) -> bool: return _last.get(word) == hit.get(word)) and _t - _last.step < (SAME_BLOW if hit.get("kind") != "shot" else 1) and _last.id != id:
		return "miss"                              # the same blow already hurts another part
	_last = {"from": hit.get("from"), "name": hit.get("name"), "blow": hit.get("blow"), "step": _t, "id": id}
	return _hurt(parts[id], hit)


func _hurt(p: Part, hit: Dictionary) -> String:
	if gone or p.gone:
		return "miss"
	var hit_first := p
	while p.most <= 0.0 and p != main:
		p = parts[p.data.on]
	for one: Part in [hit_first, p]:
		if _t - one.flash >= WHITE_EVERY:
			one.flash = _t + 3
	var damage: int = hit.get("damage", 1)
	var at: Vector2 = hit.get("at", middle())
	var dir: int = hit.get("dir", 1)
	p.hp -= damage
	_bob_speed += 0.2 * ActWeight.of(hit.get("weight", 1))
	var storm := BngStorm.on(get_parent())
	for i in 3:
		storm.spark(at, Vector2(-dir * randf_range(0.6, 2.6), randf_range(-2.6, 0.4)) * sheet.scale)
	if randf() < 0.6:
		storm.bit("shard", at, Vector2(-dir * randf_range(0.2, 1.8), randf_range(-3.0, -1.0)) * sheet.scale, Color(data.ramps[int(p.data.shape[0][1])][3]))
	was_hit.emit(p.id, damage)
	tell("hurt", {"at": at, "push": hit.get("push", ActBox.push_of(hit)), "weight": ActWeight.of(hit.get("weight", 1)), "part": p.id})
	if p == main:
		_state(at)
		if p.hp <= 0.0:
			_die()
	else:
		p.condition = 0 if p.hp > p.most * 0.66 else (1 if p.hp > p.most * 0.33 else 2)
		if p.hp <= 0.0:
			_break(p, dir)
	return "hit"


func _state(at: Vector2) -> void:
	var now: int = data.get("states", []).filter(func(s: Dictionary) -> bool: return main.hp <= main.most * float(s.below)).size()
	if now == stage or main.hp <= 0.0:
		return
	var before := stage
	stage = now
	main.condition = now
	_bob_speed += 1.6
	BngStorm.on(get_parent()).burst("metal", at, 24.0 * sheet.scale)
	BngBlast.at(get_parent(), position + _joint(main) * (_wound(0) * sheet.scale) * Vector2(facing, 1), {"kind": "small", "size": 24 * sheet.scale})
	for s: Dictionary in data.states.slice(before, now):          # a mighty blow may go through two at once
		_light("plume", s.get("smoke", 0))
		_light("burn", s.get("fire", 0))
	state_changed.emit(now)


## So many smokes or flames come out of its wounds.
func _light(kind: String, many: int) -> void:
	for i in many:
		var b := BngBlast.at(_rig, Vector2.ZERO, {"kind": kind, "size": BngKinds.ALL[kind].size * sheet.scale, "quiet": true, "back": kind == "plume"})
		b.z_index = 1 if kind == "burn" else -1
		_burn.append(b)


## A part is through: it flies off, falls down or hangs on its last bolt. One that hangs already flies now, and nobody is told a second time.
func _break(p: Part, dir: int) -> void:
	if p.gone and not p.hangs:
		return
	var news := not p.gone
	var how: String = p.data.get("breaks", "flies")
	var l := sheet.look(p.id, "burnt" if dead >= 0 else str(p.condition), 0 if dead >= 0 else p.number)
	var place: Vector2 = position + (_joint(p).origin + l.box.get_center()) * Vector2(facing, 1)
	p.gone = true
	p.box.on = false
	p.hangs = how == "hangs" and news and dead < 0 and not parts[p.data.on].gone
	if p.hangs:
		p.swing = -0.9
	else:
		var legs: bool = p.data.shape[0][0] == "leg" and p.data.shape.size() > 1
		for half: int in ([-1, 1] if legs else [0]):          # two legs are two pieces
			var speed := Vector2(dir * randf_range(1.4, 2.6), randf_range(-4.6, -3.4)) if how != "falls" else Vector2(dir * 0.5, -1.2)
			var one := l.duplicate()
			if half != 0:
				speed = Vector2(half * facing * randf_range(0.8, 2.2), randf_range(-3.6, -2.0))
				one.from = Rect2(l.from.position + Vector2(l.from.size.x * 0.5 * float(half > 0), 0), l.from.size * Vector2(0.5, 1.0))
				one.box = one.from
			MchPiece.throw(get_parent(), sheet, one, place + Vector2(half * facing * l.from.size.x * 0.25, 0), speed * sheet.scale, {"rolls": p.data.shape[0][0] == "wheel", "flip": facing < 0, "lies": MchPiece.LIES if dead < 0 else maxi(_burns() + 120, MchPiece.LIES)})
	BngBlast.at(get_parent(), place, {"kind": "small", "size": 24 * sheet.scale})
	if dead < DIES:                                # the big blast throws its own
		BngStorm.on(get_parent()).burst("metal", place, 18.0 * sheet.scale)
	if news:
		part_broke.emit(p.id)
	for other: Part in parts.values():             # and what sits on it goes along
		if other.data.get("on", "") == p.id:
			_break(other, dir)


func _die() -> void:
	if rider != null:
		get_out(true)
	gone = true
	dead = 0
	vel.x = 0.0
	tell("die", {"at": middle(), "push": Vector2.UP})
	wrecked.emit()
	var u := sheet.scale
	var w: Dictionary = data.get("wreck", {})
	BngBlast.chain(get_parent(), Rect2(position + Vector2(-size.x * 0.5, -size.y), size), 0, DIES, {"kind": w.get("blast", "fuel"), "size": 64 * u}.merged(w.get("hurts", {})))


## The end, step by step: its parts go one after the other, then the big blast, and behind it stands the wreck and burns.
func _die_on() -> void:
	dead += 1
	var left: Array = parts.values().filter(func(p: Part) -> bool: return p != main and (not p.gone or p.hangs) and not MchSheet.stays(data, p.data))
	if dead < DIES:
		_bob = float(dead % 6 < 3) * 1.5 * sheet.scale
		if dead % 9 == 5 and not left.is_empty() and not MchSheet.moves(left[-1].data):
			_break(left[-1], [-1, 1][randi() % 2])
	elif dead == DIES:
		for p: Part in left:
			_break(p, [-1, 1][randi() % 2])
	elif dead == DIES + 1:
		stage = data.get("states", []).size()
		_sink = sheet.sinks(data)
		for b in _burn:
			b.queue_free()
		_burn.clear()
		_light("plume", clampi(roundi(size.x / (110.0 * sheet.scale)), 1, 3))         # what is wide burns in more places
		_light("burn", clampi(roundi(size.x / (36.0 * sheet.scale)), 3, 8))
		for b in _burn:
			b.z_index = 2
	var burns := _burns()
	for b in _burn:
		if is_instance_valid(b) and dead == DIES + burns + (120 if b.kind == "plume" else 0):
			b.stop(30)


func _burns() -> int:
	return data.get("wreck", {}).get("burns", 240)


# --- riding -----------------------------------------------------------------------------------------------------------------------

## False: it has no seat, it is taken or it is beaten.
func get_in(who: ActBody) -> bool:
	if gone or rider != null or not data.has("ride"):
		return false
	rider = who
	_enter = data.ride.get("enter", 14)
	_from = who.position
	_hold(who, true)
	for p: Part in parts.values():
		p.box.team = ActBox.HERO
	return true


func seat() -> Vector2:
	return position + _joint(main) * (Vector2(data.ride.seat[0], data.ride.seat[1]) * sheet.scale) * Vector2(facing, 1)


## Up and out, and down beside it: at its back, or before it when a wall is behind. `thrown`: it blows up under him. The machine stops.
func get_out(thrown: bool = false) -> void:
	var who := rider
	if not is_instance_valid(who):
		return
	vel.x = 0.0
	_let_go(seat())
	var side := -facing if _room(who, -facing) or not _room(who, facing) else facing
	var far := maxf(size.x * 0.5, 64.0 * sheet.scale if thrown else 0.0) + who.size.x
	_leap(who, who.height() * (2.4 if thrown else 1.6), position.x + side * far - who.position.x, thrown)
	for b in ActBox.all:
		if b.body == who:
			b.safe = DIES + 40 if thrown else 40           # until the big blasts are over
	left.emit(who, thrown)


## Is there no wall where he would come down?
func _room(who: ActBody, side: int) -> bool:
	var far := int(size.x * 0.5) + who.size.x * 2
	return not ActWorld.solid(Rect2i(int(position.x) + (0 if side > 0 else -far), int(position.y) - who.size.y, far, who.size.y - 1))


## In an arc so many px up and so many to the side. A hero of the kit jumps or is knocked back in his own way, or his next step would undo it;
## `lock` lets nobody steer until he is down.
func _leap(who: ActBody, high: float, far: float, thrown: bool) -> void:
	if not who is ActHeroMove:
		who.vel = Vector2(far / 50.0, -sqrt(2.0 * high * FALL * sheet.scale))
		return
	var hero := who as ActHeroMove
	var feel := hero.feel
	var up := feel.speed_for(high)
	var drop := high + position.y - who.position.y
	var steps := up / feel.gravity() + sqrt(2.0 * drop / (feel.gravity() * feel.fall_ratio))
	hero.go("air")
	if thrown and hero is ActHero:
		(hero as ActHero).take({"damage": 0, "dir": signf(far), "pierces_guard": true})
	else:
		var cut := feel.jump_cut
		feel.jump_cut = 1.0                        # nobody holds the button, and he still goes all the way up
		hero.jump(high, "air")
		feel.jump_cut = cut
	hero.vel = Vector2(far / steps, -up)
	hero.lock = int(steps)


## He is himself again, at this place, or at the feet of the machine if there is no room for him.
func _let_go(at: Vector2) -> void:
	var who := rider
	rider = null
	if is_instance_valid(who):
		who.place(at)
		if ActWorld.solid(who.box()):
			who.place(position)
		who.visible = true
		_hold(who, false)


func _exit_tree() -> void:
	super()
	_let_go(position)


## He does nothing by himself while he sits, and nobody can hit him.
func _hold(who: ActBody, sits: bool) -> void:
	who.process_mode = Node.PROCESS_MODE_DISABLED if sits else Node.PROCESS_MODE_INHERIT
	for b in ActBox.all:
		if b.body == who:
			b.on = not sits


func _carry() -> void:
	if not is_instance_valid(rider):
		rider = null
		return
	_enter -= 1
	var k := 1.0 - maxf(_enter, 0.0) / float(data.ride.get("enter", 14))
	rider.position = (_from.lerp(seat(), k) - Vector2(0, sin(k * PI) * 22.0 * sheet.scale)).round()
	if _enter == 0:
		rider.visible = false
		_bob_speed += 1.2                          # it feels him sit down
		entered.emit(rider)
