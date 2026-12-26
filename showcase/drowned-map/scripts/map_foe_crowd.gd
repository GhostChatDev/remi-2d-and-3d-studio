class_name MapFoeCrowd
extends CmbCrowd
## The crowd of this game: waves in mixed sizes, one that leads, and room for everybody, so that no two stand in each other. Numbers: "crowd" in data/foes.json.
##   MapFoeCrowd.lead(scene)                                    after CmbScene.make; scene.crowd is this one then
##   crowd.come(5, [Vector2(900, 800), Vector2(2100, 800)])     five in mixed sizes, from both sides;  crowd.come(["old_nibbler", "nibbler"], places)

const SHOVES: float = 0.86             # nearer than this part of the room they keep, also those who can't help it are moved
const SHOVE_MOST: float = 0.05         # body heights in a step at most
const FIRST: float = 1.25              # body heights from him the first one waits
const IN_A_ROW: int = 4                # hits without a pause: then he is in a row
const IN_THE_AIR: Array[String] = ["fly", "hop", "attack", "dead"]

var scene: CmbScene = null
var leader: MapFoe = null
var usual_turns: int = 2

signal born(foe: CmbFoe, who: String)        # one that was not called: half of a great blot


static func lead(on: CmbScene) -> MapFoeCrowd:
	var numbers: Dictionary = MapFoe.book().crowd
	var c := MapFoeCrowd.new()
	c.dice.seed = on.crowd.dice.seed
	c.scene = on
	c.foes = MapFoe.file()
	c.usual_turns = int(numbers.turns)
	c.turns = c.usual_turns
	c.gap = int(numbers.gap)
	on.crowd.get_parent().remove_child(on.crowd)
	on.crowd.free()
	on.crowd = c
	on.world.add_child(c)
	return c


## who: how many, or their names. They come from these places, one behind the other.
func come(who: Variant, places: Array, over: Dictionary = {}) -> Array[CmbFoe]:
	var names: Array = who if who is Array else range(int(who)).map(func(i: int) -> String: return MapFoe.book().mix[i % (MapFoe.book().mix as Array).size()])
	var out: Array[CmbFoe] = []
	for i in names.size():
		var at: Vector2 = places[i % places.size()]
		var inward := signf(ActWorld.hero.position.x - at.x) if ActWorld.hero != null else 1.0
		if CmbDuel.knows(names[i]):
			out.append(_duels(names[i], at, inward, i, places.size()))
			continue
		if names[i] == "eel":
			out.append(_eel(i))
			continue
		var foe := MapFoe.put(scene, names[i], at, over)
		var there := at + Vector2(-inward * (i / places.size()) * foe.hero_px * 0.62, -foe.hero_px * float(foe.data.over))
		foe.place(_free_place(foe, there, inward * foe.hero_px * 0.25))
		foe.go("move")
		if names[i] == "blot":
			foe.died.connect(_splits)
		foe.rest_left = 26 + dice.randi_range(0, 46)
		out.append(foe)
	_fighting = not out.is_empty()
	return out


## A great blot falls apart into two small ones.
func _splits(f: ActFoe) -> void:
	var at := f.position
	(func() -> void:
		if is_instance_valid(scene) and ActWorld.hero != null:
			for side: float in [-1.0, 1.0]:
				var small := MapFoe.put(scene, "blot_small", at + Vector2(side * 70.0, -40.0))
				small.go("move")
				small.rest_left = 70
				born.emit(small, "blot_small")
			_fighting = true).call_deferred()


## One with a spear and a head of his own. In a crowd he waits for his turn as they do.
func _duels(who: String, at: Vector2, inward: float, i: int, many: int) -> CmbFoe:
	var p := DuelPartner.make(scene, who, MapFoe.at_home("art/" + who), at, dice.randi() % 1000)
	var f := p.foe
	f.place(_free_place(f, at + Vector2(-inward * (i / many) * f.hero_px * 0.8, 0), inward * f.hero_px * 0.25))
	f.rest_left = 30 + dice.randi_range(0, 40)
	f.data.dead_steps = 96
	f.died.connect(func(_f: ActFoe) -> void:          # he kneels, lays the spear down, and the night takes him: nobody dies
		var t := f.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		t.tween_interval(0.95)
		t.tween_property(f, "modulate:a", 0.0, 0.6))
	MapStage.plain(p.skin)
	return f


## It does not come from the side: it is there, under the boards.
func _eel(i: int) -> CmbFoe:
	var x: float = ActWorld.hero.position.x + [260.0, -300.0, 520.0, -560.0][i % 4]
	var best := Vector2(x, ActWorld.hero.position.y)
	for r in RemiAir.waters:
		if ActWorld.hero.position.x > r.position.x - 400.0 and ActWorld.hero.position.x < r.end.x + 400.0:
			best.x = clampf(x, r.position.x + 90.0, r.end.x - 90.0)
	var e := MapEel.put_eel(scene, best)
	e.rest_left = 50 + i * 26
	return e


func call_wave(names: Array, _world: Node, _tall: float, places: Array, over: Dictionary = {}) -> Array[CmbFoe]:
	var out: Array[CmbFoe] = []
	out.assign(come(names, places, over))
	return out


func _physics_process(delta: float) -> void:
	if ActStep.running():
		_led()
		_make_room()
	super(delta)


## While one stands that leads, more of them strike and rest less. When it falls, they run.
func _led() -> void:
	var numbers: Dictionary = MapFoe.book().crowd
	var now: MapFoe = null
	for f in alive():
		if f is MapFoe and (f as MapFoe).leads():
			now = f
	if now == null and leader != null:
		for f in alive():
			if f is MapFoe:
				(f as MapFoe).scare(int(numbers.flees) + dice.randi_range(0, 40))
	leader = now
	turns = usual_turns + (int(numbers.brave_turns) if leader != null else 0)
	var row := CmbCounter.current != null and CmbCounter.current.count >= IN_A_ROW
	gap = int(numbers.brave_gap if leader != null else numbers.row_gap if row else numbers.gap)
	for f in alive():
		if f is MapFoe:
			var me := f as MapFoe
			me.brave = leader != null and me != leader and me.scared <= 0
			if me.brave and me.st == "move" and me.rest_left > 1 and dice.randf() > float(numbers.brave_rest):
				me.rest_left -= 1


## As in the kit, but who still winds up without its turn counts too: never more at a time than `turns`.
func _give(foes_: Array[CmbFoe]) -> void:
	if foes_.filter(func(f: CmbFoe) -> bool: return f.turn or f.st in ["warn", "attack"]).size() < turns:
		super(foes_)


## As in the kit, with room for quills between those who stand one behind the other.
func _places(foes_: Array[CmbFoe]) -> void:
	super(foes_)
	if ActWorld.hero == null:
		return
	var to := ActWorld.hero.position.x
	var apart := float(MapFoe.book().crowd.apart)
	for side: bool in [false, true]:
		var row := foes_.filter(func(f: CmbFoe) -> bool: return not f.flies() and (f.position.x > to) == side)
		row.sort_custom(func(a: CmbFoe, b: CmbFoe) -> bool: return absf(a.position.x - to) < absf(b.position.x - to))
		var at := FIRST - apart
		for f: CmbFoe in row:
			at = maxf(at + apart * (1.35 if f is MapFoe and (f as MapFoe).leads() else 1.0), float(f.data.keeps))
			f.slot = at


## Is one of them between it and him? Then it leaps over that one.
func is_behind(foe: CmbFoe) -> bool:
	if ActWorld.hero == null or foe.flies():
		return false
	var to := ActWorld.hero.position.x
	return alive().any(func(f: CmbFoe) -> bool: return f != foe and not f.flies() and f.st != "fly" and (f.position.x - to) * (foe.position.x - f.position.x) > 0.0)


## Has it room to go on to this side, or does one stand there already?
func has_room(foe: CmbFoe, side: int) -> bool:
	return not alive().any(func(f: CmbFoe) -> bool:
		var way := (f.position.x - foe.position.x) * side
		return f != foe and not f.flies() and not f.st in IN_THE_AIR and way > 0.0 and way < _room(foe, f) * 1.05)


## Those who lie, stagger or chew in each other are moved apart, a little in each step. Whoever leaps or flies is left alone.
func _make_room() -> void:
	var all_ := alive()
	for i in all_.size():
		for k in range(i + 1, all_.size()):
			var a := all_[i]
			var b := all_[k]
			if a.flies() != b.flies() or a.st in IN_THE_AIR or b.st in IN_THE_AIR or absf(a.position.y - b.position.y) > minf(a.size.y, b.size.y) * 0.8:
				continue
			var least := _room(a, b) * SHOVES
			var way := b.position.x - a.position.x
			if absf(way) >= least:
				continue
			var side := 1 if way > 0.0 or way == 0.0 and a.get_index() < b.get_index() else -1
			var much := clampi(ceili((least - absf(way)) * 0.24), 1, ceili(a.hero_px * SHOVE_MOST))
			if _stays(b, a):
				a.pushed(Vector2i(-side * much * 2, 0))
			elif _stays(a, b):
				b.pushed(Vector2i(side * much * 2, 0))
			else:
				a.pushed(Vector2i(-side * much, 0))
				b.pushed(Vector2i(side * much, 0))


## Who leads is not moved by the small ones, and who goes in to strike not by those who wait.
func _stays(one: CmbFoe, other: CmbFoe) -> bool:
	var a := one is MapFoe and (one as MapFoe).leads()
	var b := other is MapFoe and (other as MapFoe).leads()
	return a and not b or a == b and one.turn and one.st != "recover" and not other.turn


## px two of them keep: a big one needs more.
func _room(a: CmbFoe, b: CmbFoe) -> float:
	return maxf(a.bodies(float(MapFoe.book().crowd.apart)), (a.size.x + b.size.x) * 0.5)


func room_for(foe: CmbFoe) -> float:
	var out := 0.0
	for f in CmbFoe.all:
		if f == foe or f.st in ["dead", "fly"] or f.flies() or absf(f.position.y - foe.position.y) > foe.size.y * 0.5:
			continue
		var least := _room(foe, f) * 1.1
		var way := foe.position.x - f.position.x
		if absf(way) < least:
			var side := signf(way) if way != 0.0 else (1.0 if foe.get_index() > f.get_index() else -1.0)
			out += side * (1.0 - absf(way) / least) * float(foe.data.speed) * 1.7
	return out * (0.8 if foe.turn else 1.0)


## The same for those who hang in the air, in both directions.
func air_for(foe: CmbFoe) -> Vector2:
	var out := Vector2.ZERO
	var least := foe.bodies(1.05)
	for f in CmbFoe.all:
		if f == foe or not f.flies() or f.st == "dead":
			continue
		var way := foe.position - f.position
		if way == Vector2.ZERO:
			way = Vector2(1.0 if foe.get_index() > f.get_index() else -1.0, 0.0)
		if way.length() < least:
			out += way.normalized() * (1.0 - way.length() / least) * float(foe.data.speed) * 0.34
	return out
