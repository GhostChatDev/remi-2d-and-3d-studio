class_name PntSkin
extends Node2D
## Dresses a hero, a foe, the companion or a villager in a painted figure, in one line, and it moves live:
##   var skin := PntSkin.wear(hero, "res://art/kesra")                          as tall as the actor; or PntSkin.wear(hero, "...", 260.0)
##   skin.light(Color("#ffe9d0"), Color("#7fd0ff"), Vector2(0.8, -0.6))         colour of the room, colour of the rim, where the rim comes from
##   PntSkin.air(Vector2(0.6, 0))          wind for everybody, body heights a second and second; PntSkin.weak(true): half-size pictures for slow machines, before wear()
##   skin.mood = "glad"; skin.talk(true); skin.gone("ash")                       faces: PntBody.FACES
## Hit flash, blinking, cloth, hair, smears, plates that fly off when a guard breaks, all by itself. ActJuice.calm or skin.calm: no flash, less wind, no trembling.
## An own picture for a blow: a folder  blows/<name>/  in the figure's folder, see PntPictures.
## null: the figure can't be shown, and one line in the log says why; the actor keeps the picture he has.

const SEES: float = 5.0                    # body heights ahead he looks for a foe
const MOTH: float = 0.30                   # the companion beside the hero
const ASH_STEPS: int = 46
const BLINK: float = 0.62                  # as thin he gets at least while he can't be hurt
const FLASH: Color = Color(1.0, 0.97, 0.90, 0.86)

static var wind: Vector2 = Vector2(-0.0006, 0.0)      # body heights a step and step

var body: PntBody
var moves: PntMoves
var beast: PntBeast = null
var pictures: PntPictures = null
var under: PntSmear
var over: PntSmear
var fig: PntFigure
var tall: float = 240.0
var mood: String = ""                      # "": as the moves say
var clip: String = ""                      # only for people who are no actors: idle, talk, walk, run ...
var facing: float = 1.0                    # only for them too
var watches: bool = true                   # looks at the nearest one before him
var calm: bool = false
var strides: Dictionary = {}               # ActBody.wears() reads these two
var steps: Dictionary = {"idle": {"loop": PntMoves.BREATH}}
var bars: bool = true                      # a foe's health over his head, as his drawn picture has it
var _who: Node2D
var _state: Dictionary = {}
var _ash: int = -1
var _leaves: PntLeaves = null
var _talks: bool = false
var _feet_hold: PntFeet = PntFeet.new()


static func wear(who: Node2D, folder: String, how_tall: float = 0.0) -> PntSkin:
	var f := PntFigure.open(folder)
	if not f.is_whole():
		push_error("PntSkin: this figure can't be shown: " + f.problems[0])
		return null
	var s := PntSkin.new()
	s.name = "skin"
	s._who = who
	s.fig = f
	var h := how_tall
	if h <= 0.0:
		h = float(who.call("height")) if who.has_method("height") else (float(who.get("hero").feel.size.y) * MOTH if who.get("hero") != null else 240.0)
	s.tall = h
	s._dress()
	if who.has_method("set_skin"):
		who.call("set_skin", s)
		s.show_state(who.call("state"))
	else:
		if "painter" in who:                     # the companion draws herself unless somebody else says he does
			who.set("painter", func(_m: Node2D) -> void: pass)
		who.add_child(s)
		s.process_physics_priority = who.process_physics_priority + 1
	if who.has_signal("guard_broke"):
		who.connect("guard_broke", func(_f: Node) -> void: s.body.plates_off())
	return s


static func air(accel: Vector2) -> void:
	wind = accel / 3600.0


static func weak(yes: bool) -> void:
	PntBody.weak = yes
	PntFigure.smaller = 1 if yes else 0


func _dress() -> void:
	under = PntSmear.new()
	add_child(under)
	body = PntBody.new()
	body.fine = not "plates" in _who
	body.dress(fig, tall)
	add_child(body)
	over = PntSmear.new()
	add_child(over)
	moves = PntMoves.new(fig)
	if fig.kind == "moth":                       # she is a lamp
		var glow := Sprite2D.new()
		var g := GradientTexture2D.new()
		g.gradient = Gradient.new()
		g.gradient.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
		g.gradient.colors = PackedColorArray([Color(1.0, 0.86, 0.50, 0.55), Color(1.0, 0.76, 0.38, 0.22), Color(1.0, 0.66, 0.30, 0.06), Color(1.0, 0.6, 0.3, 0.0)])
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.5)
		g.fill_to = Vector2(1.0, 0.5)
		g.width = 96
		g.height = 96
		glow.texture = g
		glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		glow.scale = Vector2.ONE * tall * 3.2 / 96.0
		glow.position = Vector2(-0.05, -0.34) * tall
		glow.material = CanvasItemMaterial.new()
		(glow.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		add_child(glow)
		move_child(glow, 0)
		body.lift(0.30)
	if fig.kind != "person":
		beast = PntBeast.new(fig, body.solve)
	pictures = PntPictures.of(fig.folder, tall)
	if pictures != null:
		add_child(pictures)
	strides = {"run": PntMoves.STRIDE * tall, "walk": PntMoves.WALK_STRIDE * tall, "walk_f": PntMoves.WALK_STRIDE * tall}
	if fig.marks.has("blade"):
		var c: Array = fig.marks.blade.colours
		for s: PntSmear in [under, over]:
			s.colours = [Color(c[0]), Color(c[1]), Color(c[2])]


## What the actor asks (ActBody.wears).
func has_clip(which: String) -> bool:
	if beast != null:
		return beast.knows(which)
	return PntMoves.CLIPS.has(which) or which in ["idle", "run", "walk", "walk_f", "walk_b", "jump", "apex", "fall", "land", "roll", "dash", "backdash", "hurt", "hit_mid", "launched", "knockdown", "ko", "dizzy", "crouch", "block_high", "talk", "spin", "sweep"]


func light(key: Color, rim: Color, way: Vector2 = Vector2(-0.8, -0.45), shade: Color = Color(0, 0, 0, 0)) -> void:
	body.light(key, rim, way, shade)
	under.light = key
	over.light = key


func tone(c: Color) -> void:
	body.tone(c)


func talk(yes: bool) -> void:
	_talks = yes
	body.talks = yes


## He goes to ash and leaves from the feet up. "" brings him back.
func gone(how: String = "ash") -> void:
	_ash = 0 if how != "" else -1
	if how == "":
		body.ash(0.0)
		if is_instance_valid(_leaves):
			_leaves.free()


## They belong to the room, not to him: a beaten foe is taken away long before the last leaf is down.
func _fall(over_steps: int) -> void:
	_leaves = PntLeaves.new()
	_leaves.calm = calm or ActJuice.calm
	_leaves.position = _who.position + position
	_leaves.z_index = _who.z_index + 1
	_who.get_parent().add_child(_leaves)
	_leaves.begin(tall, over_steps, fig.id.size())


func _physics_process(_delta: float) -> void:
	if _who == null or _who.has_method("set_skin"):
		return
	var s := {"clip": clip if clip != "" else ("talk" if _talks else "idle"), "phase": "loop", "t": 0.0, "facing": facing, "state": "stand", "attack": ""}
	if _who.get("hero") != null and is_instance_valid(_who.get("hero")):
		s.facing = float(_who.get("hero").facing)
		s["flash_soft"] = int(_who.get("flash")) if "flash" in _who else 0
		s["vel"] = _who.get("vel")
	if clip in ["walk", "run"]:
		s.t = fmod(absf(_who.global_position.x) / float(strides[clip]), 1.0) if s.facing > 0 else fposmod(-_who.global_position.x / float(strides[clip]), 1.0)
	show_state(s)


func show_state(state: Dictionary) -> void:
	_state = state
	var running := ActStep.running()
	var still := calm or ActJuice.calm
	moves.calm = still
	body.cloth.power = 0.35 if still else 1.0
	var at: Vector2 = _who.call("drawn_at") if _who.has_method("drawn_at") else _who.position
	position = at - _who.position
	var how := _how(state)
	var turned: float = how.facing
	if turned != body.facing:
		body.turn_to(turned)
	var p: PackedFloat32Array
	if beast != null:
		beast.step(state, how, running)
	else:
		p = moves.step(state, how, running)
		if watches and moves.blow == "" and moves.clip in ["idle", "run", "walk", "walk_f"]:
			_watch(p)
		body.solve.ground = _on_floor()
		var here := (_who.position + position) / tall
		if body.solve.ground and moves.blow == "" and moves.clip in ["run", "walk", "walk_f"]:
			_feet_hold.start(p, here, turned, running)
		else:
			_feet_hold.hold(p, here, turned, body.solve.ground and moves.stands(), running)
		body.solve.pose(p)
	if running:
		body.cloth.on_floor(_on_floor())
		body.live(_who.position + position, wind)
		if beast == null:
			_smears(how)
	under.step()                                  # paint dries also while a hit stops the time
	over.step()
	if _ash >= 0:
		if _ash == 0:
			_fall(ASH_STEPS)
		body.ash(clampf(_ash / float(ASH_STEPS), 0.0, 1.0))
		_ash += 1 if running else 0
	elif state.get("state", "") == "dead" and "data" in _who and float(state.t) > 0.45:
		if not is_instance_valid(_leaves):
			_fall(20)
		body.ash((float(state.t) - 0.45) / 0.55)
	body.mood = mood if mood != "" else (moves.face if beast == null else beast.face)
	body.redraw(0.5 if running else 0.0)
	var f: bool = state.get("flash", false)
	body.flash((Color(FLASH, 0.35) if still else FLASH) if f else Color(FLASH, 0.0))
	if not body.plates_gone.is_empty() and "plates" in _who and float(_who.get("plates")) >= float(_who.get("data").get("armour", 1)) and state.get("state", "") != "dizzy":
		body.plates_on()                        # the guard is whole again
	_beside()
	if pictures != null:
		body.visible = not pictures.show_blow(moves.blow, state, turned)
	if bars:
		queue_redraw()


## What others would draw over a painted figure: a second light of the blade, and a blinking that makes him vanish.
func _beside() -> void:
	if fig.marks.has("blade") and "facing" in _who:
		for n in _who.get_children():
			if n.get("trail") is CanvasItem:
				(n.get("trail") as CanvasItem).modulate.a = 0.0
	var dim := _who.modulate.a
	modulate.a = BLINK / dim if _who is ActHero and (_who as ActHero).hurt.safe > 0 and dim > 0.0 and dim < BLINK else 1.0


func _on_floor() -> bool:
	return bool(_who.get("on_floor")) if "on_floor" in _who else true


## Steps of this phase, the spin, and which way he truly looks.
func _how(state: Dictionary) -> Dictionary:
	var how := {"facing": float(state.get("facing", 1)), "steps": 8, "spin": -1, "over": false, "air": not _on_floor()}
	var a: Variant = _who.get("attack")
	var pat: Variant = _who.get("pattern")
	if a is ActAttack:
		how.steps = int(a.get(state.phase)) if state.phase in ["startup", "active", "recovery"] else 8
	elif pat is Dictionary and not (pat as Dictionary).is_empty():
		how.steps = int((pat as Dictionary).get({"startup": "warn", "active": "active", "recovery": "recover"}.get(state.phase, "warn"), 24))
	if state.get("state", "") == "spin":
		how.spin = int(_who.get("spin").t)
		how.facing = float(_who.get("facing"))          # the hero turns her picture round every few steps; here the body itself turns
	elif state.get("state", "") == "stand" and state.clip in ["sword_final", "spin"] and state.phase == "recovery":
		how.over = true
	return how


## Head and eyes go to the nearest one of another side before him.
func _watch(p: PackedFloat32Array) -> void:
	if not _who is ActBody:
		return
	var me := _who as ActBody
	var team := -1
	for b in ActBox.all:
		if b.body == me:
			team = b.team
	var found := Vector2.INF
	for b in ActBox.all:
		if b.team == team or b.team == ActBox.NEUTRAL or not is_instance_valid(b.body):
			continue
		var head := b.body.position - Vector2(0, b.body.size.y * 0.85)
		var ahead := (head.x - me.position.x) * me.facing
		if ahead > 0.0 and ahead < tall * SEES and head.distance_squared_to(me.position) < found.distance_squared_to(me.position):
			found = head
	var up := 0.0
	if found != Vector2.INF:
		var d := found - (me.position - Vector2(0, tall * 0.9))
		up = clampf(rad_to_deg(atan2(-d.y, absf(d.x) + tall * 0.3)), -35.0, 40.0)
	_up = lerpf(_up, up, 0.12)
	p[PntPose.NOD] -= _up * 0.6
	body.gaze.y = clampf(_up / 60.0, -0.6, 0.6)


var _up: float = 0.0


# --- smears --------------------------------------------------------------------------------------------------------------------------

## The blade now: [inner end, point] in px of this node, and how near it is.
func _blade_of(s: PntSolve) -> Array:
	var m: Dictionary = fig.marks.blade
	var w: int = fig.id.weapon
	var base := s.spot[w] + s.turn[w] * Vector3(0, float(m.from) * s.size[w], 0)
	var tip := s.spot[w] + s.turn[w] * Vector3(0, float(m.to) * s.size[w], 0)
	var k := Vector2(tall * body.facing, tall)
	return [PntSolve.seen(base) * k, PntSolve.seen(tip) * k, (base.z + tip.z) * 0.5]


func _smears(how: Dictionary) -> void:
	if not fig.marks.has("blade") or moves.smear <= 0.0:
		return
	var round_ := moves.blow == "spin" or PntMoves.ROUNDS.has(moves.blow) and moves.smear > 1.0
	var weight := 3
	if _who.get("attack") is ActAttack:
		weight = maxi((_who.get("attack") as ActAttack).weight, 1)
	var floor_y := -1.0 if body.solve.ground else INF
	if round_:
		if moves.blow != "spin" or moves._in % 3 == 0:
			var turn := -115.0 if moves.blow == "spin" else minf(360.0 / maxf(float(how.steps) - 1.0, 4.0) * 1.7, 150.0)
			_band(_ring(turn), maxi(weight, 3), floor_y, false)
		return
	var from := maxf(moves.smear - 0.72, 0.0) if moves.smear <= 1.0 else 1.0
	if moves.sweeps(moves.blow, moves.smear > 1.0):
		_band(_path(from, 13, true), weight, floor_y, true)
		return
	var way := []
	var near := 0.0
	for one: Array in _path(from, 11):
		way.append([one[0], one[1]])
		near += one[2] / 11.0
	var on := over if near > -0.02 else under
	var other := under if on == over else over
	other.take_back()                             # it went from before her to behind her: one stroke, not two
	on.stroke(way, float(fig.marks.blade.wide) * tall, clampf(-near * 3.0, 0.0, 0.7), 1 if calm or weight < 2 else 2, true, weight, floor_y)


## Where the blade was on its way to here: [inner end, point, how near] for each moment.
func _path(from: float, n: int, flat: bool = false) -> Array:
	var out := []
	if _second == null:                         # a second skeleton, only reckoned, never seen
		_second = PntSolve.new(fig)
	_second.ground = body.solve.ground
	for i in n:
		_second.pose(moves.way(moves.blow, lerpf(from, moves.smear, i / float(n - 1))))
		var b := _blade_of(_second)
		out.append([b[0], b[1], (_second.spot[fig.id.weapon] + _second.weapon_way).z if flat else b[2]])
	return out


## She turns round with it: the point draws a flat ring in the air, `turn` degrees of it until here.
func _ring(turn: float) -> Array:
	var s := body.solve
	var w: int = fig.id.weapon
	var mid := Vector3(s.spot[0].x, 0, s.spot[0].z)
	var tip := s.spot[w] + s.turn[w] * Vector3(0, float(fig.marks.blade.to) * s.size[w], 0) - mid
	var k := Vector2(tall * body.facing, tall)
	var out := []
	for i in 17:
		var a := mid + Basis(Vector3.UP, deg_to_rad(turn * (1.0 - i / 16.0))) * tip
		if s.ground:
			a.y = maxf(a.y, 0.03 + PntSolve.floor_at(a.z))
		out.append([Vector2.ZERO, PntSolve.seen(a) * k, a.z])
	return out


## A blow that goes round her is seen from its edge: a flat band of paint. The half behind her lies under her, the half before her over her.
func _band(ring: Array, weight: int, floor_y: float, goes_on: bool) -> void:
	var halves := {over: [], under: []}
	var high := (0.030 + 0.016 * weight) * tall
	for one: Array in ring:
		var breadth := high * (1.0 + 0.45 * clampf(one[2], -0.8, 1.0))       # what is nearer is larger
		var there := [one[1] - Vector2(0, breadth), one[1] + Vector2(0, breadth * 0.15)]
		if one[2] >= -0.06:
			halves[over].append(there)
		if one[2] <= 0.06:
			halves[under].append(there)
	for on: PntSmear in halves:
		on.stroke(halves[on], high, 0.45 if on == under else 0.0, 0, goes_on, weight, floor_y)


var _second: PntSolve = null


# --- what others ask -------------------------------------------------------------------------------------------------------------------

func _feet() -> Vector2:
	return _who.call("drawn_at") if _who.has_method("drawn_at") else _who.global_position


## Where hand, tip, neck, foot_l ... are in this picture, in world px, and "feet", where he stands.
func look_points() -> Dictionary:
	var out := {"feet": _feet()}
	var there := {"hip": "hips", "neck": "neck", "head": "head"}
	if fig.kind == "person":
		there.merge({"hand": "hand_r", "hand_far": "hand_l", "foot_l": "toes_l", "foot_r": "toes_r", "knee_l": "shin_l", "knee_r": "shin_r"})
	for word: String in there:
		if fig.id.has(there[word]):
			out[word] = out.feet + PntSolve.seen(body.solve.place(there[word])) * tall * Vector2(body.facing, 1)
	if out.has("head") and fig.marks.has("crown"):
		out.head = out.feet + PntSolve.seen(body.solve.carried("head", Vector3(0, float(fig.marks.crown) - 0.06, 0))) * tall * Vector2(body.facing, 1)
	if fig.marks.has("blade"):
		var b := _blade_of(body.solve)
		out["base"] = out.feet + b[0]
		out["tip"] = out.feet + b[1]
	for c in body.cloth.chains:
		out["loose_" + fig.names[c.bones[0]]] = out.feet + PntSolve.seen(body.solve.spot[c.bones[-1]]) * tall * Vector2(body.facing, 1)
	return out


func look_body() -> CanvasItem:
	return body


func look_over() -> CanvasItem:
	return over


## The light of the blade, if something that hangs on him draws one (FxFeel).
func look_smear() -> CanvasItem:
	if fig.marks.has("blade"):
		return over
	for n in _who.get_children():
		if n.get("trail") is CanvasItem:
			return n.get("trail")
	return over


# --- health of a foe ---------------------------------------------------------------------------------------------------------------------

func _draw() -> void:
	if not bars or not "plates" in _who or not "data" in _who or not "hero_px" in _who:
		return
	var d: Dictionary = _who.get("data")
	var hp := float(_who.get("hp"))
	var armour := int(d.get("armour", 0))
	var left := float(_who.get("plates"))
	if _state.get("state", "") == "dead" or d.get("brain", "") == "stand" or hp >= float(d.hp) and left >= armour:
		return
	var u := float(_who.get("hero_px")) / 100.0
	var wide := 40.0 * u
	var at := Vector2(-wide * 0.5, -tall * 1.06 - 13.0 * u)
	draw_rect(Rect2(at - Vector2.ONE * u, Vector2(wide, 3.0 * u) + Vector2.ONE * 2.0 * u), Color(0.05, 0.05, 0.09, 0.8))
	draw_rect(Rect2(at, Vector2(wide * clampf(hp / float(d.hp), 0.0, 1.0), 3.0 * u)), Color("#e8b45a"))
	for i in armour:
		draw_rect(Rect2(at + Vector2(i * 6.0 * u, -8.0 * u), Vector2.ONE * 4.6 * u), Color("#cfe4ff") if i < ceili(left) else Color(0.1, 0.1, 0.16, 0.7))
