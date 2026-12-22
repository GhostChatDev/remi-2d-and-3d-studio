extends Node2D
## The warden of the candles and a footman in a plain room, for the motion viewer:  kit/look/film.sh blade stage=games/castle
## Every move is played with the buttons; the word before the "_" says what he holds.

const ROOM: Array[String] = [
	"####################################",
	"#..................................#",
	"#..................................#",
	"#..................................#",
	"#..................................#",
	"#..................................#",
	"#..................................#",
	"#..................................#",
	"#..................................#",
	"#..................................#",
	"#..............P...................#",
	"####################################",
	"####################################"]
const A := ActInput.ATTACK
const R := ActInput.RIGHT
const FOE: int = 34                    # px ahead of him
const AWAY: Array[String] = ["run", "turn", "jump", "dash"]        # moves with the foe out of the way
const LONG: Dictionary = {"sword": 1.03, "knife": 0.59, "chime": 1.29, "spear": 1.53, "maul": 1.0}      # metres from the fist to the end, as CasBody makes them


var ahead: int = FOE


## The trace of the weapon alone.
class Blow extends ActBody:
	var hero: CasHero

	func _process(_delta: float) -> void:
		position = hero.position
		facing = hero.facing
		z_index = hero.z_index
		queue_redraw()

	func draw_shape() -> void:
		if hero.attack != null:
			hero.view.call("blow", self, hero.attack, hero.t)


class Hands extends LookPlayer:
	var hero: CasHero
	var trace: Blow
	var bones: LookBones

	func _init() -> void:
		super()
		var baked: Dictionary = (load("res://games/castle/tools/bake_cast.gd") as GDScript).get_script_constant_map()
		var names := {}
		for c: String in baked.HERO:
			names[c] = baked.HERO_CLIPS.get(c, [c, ""])
		names.merge(baked.MOVES)
		RigClips.add(baked.get("OWN", {}))                   # poses that only this house has
		var body := CasBody.build("hero", names)
		var last := ["", ""]                                 # clip and phase
		bones = LookBones.make(body, func(clip: String, phase: String, t: float) -> void:
			last.assign([clip, phase])
			body.snap(clip, phase, t), Vector2(baked.TURN, baked.DOWN), 44 / 1.82)
		bones.tip = func() -> Vector3:                      # the arms of the house are not those of the kit
			var long: float = 0.0 if body._held.is_empty() else LONG.get(body._now.get_slice(" ", 0), 0.0)
			if long == 0.0:
				return body.rig.joint("hand_r")
			var at := body.rig.solved()
			var grip := (body._held[0].get_child(0) as Node3D).transform
			var spec: Array = names[last[0]]
			if spec.size() > 3:                              # a way of its own, as CasBody.snap() turns it
				var way: Vector3 = spec[3][mini({"startup": 0, "active": 1}.get(last[1], 2), spec[3].size() - 1)]
				return at.place[RigBones.HAND_R] + at.turn[RigBones.HAND_R] * grip.origin + way.normalized() * long
			return at.place[RigBones.HAND_R] + at.turn[RigBones.HAND_R] * (grip * Vector3(0, 0, -long))
		bones.places = func(clip: String, phase: String, _n: int) -> PackedFloat32Array:
			var spec: Variant = (baked.HERO[clip] if baked.HERO.has(clip) else baked.MOVE)[phase]
			return body.call("key_places", clip, phase, int(spec)) if body.has_method("key_places") and not spec is Array else SprBake.places(phase, spec)

	func look_play(move: String) -> void:
		var thing := move.get_slice("_", 0)
		if CasArms.ALL.has(thing):
			hero.arms[0] = thing
			hero.take_hand(0)
		super(move)

	func look_body() -> CanvasItem:
		return hero

	func look_smear() -> CanvasItem:
		return trace

	func look_phase() -> String:
		return hero.state().phase if hero.st == "attack" else "loop"

	func look_busy() -> bool:
		return super() or hero.st != "stand" or hero.land_t > 0

	func look_frame() -> String:
		var s := hero.state()
		return str(hero.view.art.numbers(s.clip, s.phase, s.t), hero.facing)

	func look_points() -> Dictionary:
		var s := hero.state()
		var out := bones.points(hero.view.art, s.clip, s.phase, s.t, hero.facing < 0)
		for id: String in out:
			out[id] += hero.position
		out.merge({"feet": hero.position, "loose_braid": hero.view.hair[-1], "loose_tail": hero.view.tails[0][-1], "loose_tail_2": hero.view.tails[1][-1]})
		return out


func look_for(move: String) -> void:
	ahead = 240 if move in AWAY else FOE


func _ready() -> void:
	var view := ActPixelView.new()
	add_child(view)
	var hands := Hands.new()
	hands.moves = {"blade": [[A, 0, 3]], "blade_combo": [[A, 0, 3], [A, 14, 3]], "blade_air": [[ActInput.JUMP, 0, 8], [A, 8, 3]], "knife_combo": [[A, 0, 3], [A, 11, 3], [A, 22, 3]], "maul": [[A, 0, 3]],
		"lance": [[A, 0, 3]], "rope": [[A, 0, 3]], "chime_combo": [[A, 0, 3], [A, 16, 3], [A, 32, 3]], "run": [[R, 0, 44]], "turn": [[R, 0, 24], [ActInput.LEFT, 24, 20]], "jump": [[ActInput.JUMP, 0, 14]], "dash": [[ActInput.DASH, 0, 3]]}
	var hero := CasHero.new()
	hero.learn("hunter")
	hero.view = (load("res://games/castle/tools/look_bare.gd") as GDScript).new()
	hero.painter = hero.view.draw
	hero.control = hands.bits
	hands.hero = hero
	hands.trace = Blow.new()
	hands.trace.hero = hero
	add_child(hands)
	var map := ActMap.make(ROOM, 16, [])
	var camera := ActCamera.new()
	var foe := CasFoes.make("footman")
	foe.hurt.taker = func(hit: Dictionary) -> String:       # as CasStage ties it
		var answer := foe.take(hit)
		if answer == "hit":
			SndBox.play("hit_heavy" if hit.damage >= 14 else ("hit_mid" if hit.damage >= 6 else "hit_light"), foe.position)
		return answer
	for n: Node in [map, ActShots.new(), ActJuice.new(), foe, hero, hands.trace, camera]:
		view.world.add_child(n)
	ActWorld.actors.erase(hands.trace)
	hero.place(map.spawn("P"))
	foe.place(hero.position + Vector2(ahead, 0))
	foe.facing = -1
	foe.set_physics_process(false)                          # it stands there; a blow wakes it
	hero.connected_hit.connect(func(_a: String, _r: String) -> void: foe.set_physics_process(true))
	camera.follow(hero)
	hero.jumped.connect(func(_k: String) -> void: SndBox.play("jump", hero.position, 0.1))
	hero.landed.connect(func(v: float) -> void:
		if v > 3.0:
			SndBox.play("step", hero.position))
	hero.dashed.connect(func(_k: String) -> void: SndBox.play("dash", hero.position))
	hero.attacked.connect(func(n: String) -> void: SndBox.play("slash" if CasArms.of_attack(n) != "maul" else "whoosh", hero.position, 0.12))
