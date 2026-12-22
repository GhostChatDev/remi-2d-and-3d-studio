class_name ArnFight
extends Node3D
## One match on the screen: the rules (FightSim), two bodies, a stage, sparks, the camera. tick() once per 1/60 s with the buttons of both.
## The rules know nothing of this. All it does is read their events and slow the clock down when a moment deserves it.

signal over(winner: int)
signal said(event: Dictionary)

const FIRST_INTRO: int = 170          ## steps before the first round, with a look at both
const NEXT_INTRO: int = 80
const LAST_KO: int = 260              ## steps after the last blow of a match: fall, winner, words
const NEXT_KO: int = 150
const FLASH: int = 36                 ## steps the rules stand still for a super
const KO_CRAWL: int = 46              ## real steps of slow motion after a round is won

var sim: FightSim
var bout: NetMatch                    ## set for a match over a line: it owns the rules, may go back in time, and nothing can slow it down
var stage: ArnStage
var room := ArnRoom.new()
var actors: Array[ArnActor] = []
var fx: ArnFx
var camera: ArnCamera
var pace: float = 1.0                 ## rule steps per step of the screen
var real: int = 0                     ## steps of the screen
var frozen: bool = false              ## practice: stands still, one step at a time
var show_boxes: bool = false
var wide: float = 0.0                 ## metres of air more around the two, for words over them
var short: bool = false               ## no entrance: practice, and the fight behind the title
var demo: bool = false                ## behind the title: no sounds, no slow motion
var ghost: Array[float] = [0.0, 0.0]  ## health the late part of the bar still shows
var last: Dictionary = {}             ## the last blow, for words on the screen
var most_hits: PackedInt32Array = [0, 0]
var perfect: bool = false
var close_calls: int = 0

var _part: float = 1.0
var _slow_left: int = 0
var _held: PackedInt32Array = [0, 0]
var _ghost_wait: PackedInt32Array = [0, 0]
var _dim: float = 0.0
var _boxes: ImmediateMesh
var _boxes_node: MeshInstance3D
var _calm: bool = false
var _was_phase: int = -1
var _round: int = 1


static func make(ids: Array[String], variants: PackedInt32Array, place: ArnStage, rng_seed: int, rounds: int = 3, seconds: int = 60, calm: bool = false) -> ArnFight:
	var f := ArnFight.new()
	var rules := FightRules.arena_3d()
	rules.rounds_to_win = rounds
	rules.round_steps = seconds * 60
	rules.intro_steps = FIRST_INTRO
	f.sim = FightSim.new(rules, ArnCast.data(ids[0]), ArnCast.data(ids[1]), rng_seed)
	f.stage = place
	f._calm = calm
	f.add_child(place)
	for i in 2:
		var tone: Color = ArnCast.color("shadow") if variants[i] == 2 else ArnCast.color(ids[i])
		var a := ArnActor.make(ArnCast.look(ids[i], variants[i]), tone, i, place)
		f.actors.append(a)
		f.add_child(a)
	f.fx = ArnFx.new()
	f.fx.dust_color = place.dust
	f.fx.wet = place.wet
	f.fx.calm = calm
	f.add_child(f.fx)
	f.camera = ArnCamera.new()
	f.camera.calm = calm
	f.add_child(f.camera)
	f._boxes = ImmediateMesh.new()
	f._boxes_node = MeshInstance3D.new()
	f._boxes_node.mesh = f._boxes
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.no_depth_test = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	f._boxes_node.material_override = m
	f.add_child(f._boxes_node)
	return f


func _ready() -> void:
	camera.make_current()
	if not demo:
		add_child(ArnAir.make(stage.id))
	_begin_round()
	display()


func _begin_round() -> void:
	for i in 2:
		actors[i].reset(sim.fighters[i])
		ghost[i] = sim.fighters[i].hp
	room.gap = 0.0
	camera.reset(sim)
	fx.clear()
	pace = 1.0
	_slow_left = 0
	if not short and sim.phase_id == FightSim.INTRO:
		if sim.round == 1:
			_look_at(0, ArnCamera.Shot.INTRO)
		else:
			camera.cut(ArnCamera.Shot.FIGHT)
	_was_phase = sim.phase_id
	_round = sim.round


func _place(i: int) -> Vector3:
	return Vector3(sim.fighters[i].x, sim.fighters[i].y, sim.fighters[i].z) / 1000.0


func _facing(i: int) -> Vector3:
	return Vector3(sim.fighters[i].face_x, 0, sim.fighters[i].face_z) / 1000.0


func _look_at(i: int, shot: ArnCamera.Shot, steps: float = 0.0) -> void:
	camera.cut(shot, _place(i), _facing(i), 1.0 if sim.fighters[i].looks_right else -1.0, steps)


## Back to a kept state of the rules (practice).
func jump_to(state: PackedInt64Array) -> void:
	sim.load_state(state)
	last = {}
	_begin_round()


func set_calm(on: bool) -> void:
	_calm = on
	fx.calm = on
	camera.calm = on


## Will the next tick() ask the rules for a step? A computer player must be asked once for each step of the rules, not of the screen.
func will_step() -> bool:
	return not frozen and _part + pace >= 1.0


## Slower for so many steps of the screen.
func slow(to: float, steps: int) -> void:
	if bout != null:
		return
	pace = to
	_slow_left = steps


func tick(in_a: int, in_b: int) -> void:
	real += 1
	if bout != null:
		bout.tick(in_a)                                # the buttons of the one who sits here, whichever side is his
		_follow(bout.events)
		_go_on(1.0)
		return
	_held[0] |= in_a
	_held[1] |= in_b
	if _slow_left > 0:
		_slow_left -= 1
		if _slow_left == 0:
			pace = 1.0
	if frozen:
		return
	_part += pace
	if _part >= 1.0:
		_part = minf(_part - 1.0, 0.999) if pace < 1.0 else 1.0
		_one(_held[0], _held[1])
		_held[0] = 0
		_held[1] = 0
	_go_on(pace)


## One step of the rules, also used by practice to go step by step.
func _one(in_a: int, in_b: int) -> void:
	sim.rules.intro_steps = FIRST_INTRO if sim.round == 1 else NEXT_INTRO
	if short:
		sim.rules.intro_steps = 1
	sim.step(in_a, in_b)
	_follow(sim.events)


## The rules stand at a new step: bodies, sparks, words.
func _follow(events: Array[Dictionary]) -> void:
	if sim.round != _round:
		_round = sim.round
		_begin_round()
		said.emit({"id": "new_round", "who": 0})
		return
	for i in 2:
		actors[i].read(sim.fighters[i])
	for e in events:
		_event(e)
		said.emit(e)
	_phases()
	_close_call()
	for i in 2:
		var hp: float = sim.fighters[i].hp
		if sim.fighters[i].taken > 0:
			_ghost_wait[i] = 26
		elif _ghost_wait[i] > 0:
			_ghost_wait[i] -= 1
		elif ghost[i] > hp:
			ghost[i] = maxf(hp, ghost[i] - 0.9)
		ghost[i] = maxf(ghost[i], hp)
	var steps_now: bool = sim.flash == 0
	for i in 2:
		var b: FightBody = sim.fighters[i]
		if not steps_now or b.pause > 0:
			continue
		if b.state in [FightBody.State.RUN, FightBody.State.DASH, FightBody.State.BACKDASH, FightBody.State.SIDE, FightBody.State.ROLL] and real % 5 == 0 and b.t < 24:
			fx.puff(_place(i), 3, 0.018)
		if b.glow > 0 and real % 3 == 0:
			var from: Vector3 = actors[i].body.joint(["hand_l", "hand_r", "chest", "hips"][real / 3 % 4])
			fx.ember(from, Vector3(sin(real * 1.7) * 0.004, 0.013, cos(real * 2.3) * 0.004))


## What runs on the clock of the screen: sparks, stage, camera, light.
func _go_on(amount: float) -> void:
	var held_still: bool = sim.fighters[0].pause > 0 and sim.fighters[1].pause > 0
	fx.step(amount * (ArnFx.PAUSE_PACE if held_still else 1.0), maxf(amount, 0.4))
	stage.step(amount * (0.15 if sim.flash > 0 else 1.0) / 60.0)
	_dim = move_toward(_dim, 1.0 if sim.flash > 0 else 0.0, 0.14 if sim.flash > 0 else 0.07)
	stage.set_dim(_dim)
	camera.update(sim, amount if sim.flash == 0 or camera.shot == ArnCamera.Shot.SUPER else 0.0)


## Puts the newest state on the screen. Once per step of the screen, after tick().
func display() -> void:
	var part: float = _part if pace < 1.0 else 1.0
	fx.shades.clear()
	camera.points.clear()
	var moving: bool = sim.flash == 0 and not frozen
	_grips(part)
	for i in 2:
		var a: ArnActor = actors[i]
		a.gathering = clampf(1.0 - sim.flash / float(FLASH), 0.02, 0.98) if sim.flash > 0 and _super_of() == i else 0.0
		a.display(part, moving and sim.fighters[i].pause == 0)
		fx.shades.append_array(a.shades())
		camera.points.append_array(a.outline())
		if moving:
			var foot: Vector3 = a.footfall()
			var state: int = sim.fighters[i].state
			if foot != Vector3.INF and state <= FightBody.State.SIDEWALK:
				if state == FightBody.State.RUN:
					fx.puff(foot, 4, 0.022)
					_sound("step", foot)
				elif stage.wet:
					fx.puff(foot, 2, 0.008)
		a.visible = not _in_the_way(i)
		a.show_aura(camera, stage.clock, 1.0 if sim.flash > 0 and _super_of() == i else -1.0, a.color if sim.flash > 0 else Color("#ffa53a"))
	room.hold(sim, actors, pace)
	camera.apart = room.gap + wide
	stage.look_from(camera)
	fx.show_from(camera.global_basis)
	if show_boxes:
		_draw_boxes()
	elif _boxes_node.visible:
		_boxes_node.visible = false


## A throw is one motion of two bodies; the rules only know that one holds the other.
func _grips(part: float) -> void:
	camera.raised = 0.0
	for a in actors:
		a.grip = {}
	for i in 2:
		var b: FightBody = sim.fighters[i]
		var o: FightBody = sim.fighters[1 - i]
		if b.state != FightBody.State.HOLD or o.state != FightBody.State.HELD:
			continue
		var m: FightMove = b.move()
		var big: bool = m.damage >= 50
		var t: float = clampf((b.t - 1.0 + part) / b.dur, 0.0, 1.0)
		var way: Dictionary = RigThrow.at(t, 1.0 - 18.0 / b.dur, (3 if m.damage >= 33 else 1) if m.swap else (2 if big else 0), not m.swap)
		camera.raised = way.y
		var yaw: float = atan2(-b.face_x, -b.face_z) + way.turn
		var root_at: Vector3 = _place(i)
		actors[i].grip = {"at": root_at, "yaw": yaw, "clip": way.own, "phase": "stun", "t": way.own_t}
		actors[1 - i].grip = {"at": root_at + Vector3(0, way.y, way.z).rotated(Vector3.UP, yaw), "yaw": yaw + PI, "clip": way.clip, "phase": way.phase, "t": way.t}


## In a shot of one fighter the other one must not stand before the glass.
func _in_the_way(i: int) -> bool:
	match camera.shot:
		ArnCamera.Shot.SUPER:
			return _super_of() == 1 - i
		ArnCamera.Shot.INTRO:
			return i == (1 if sim.phase_t < 60 else 0)
		ArnCamera.Shot.WIN:
			var flat: Vector3 = _place(i) - camera.global_position
			return i != sim.round_winner and Vector2(flat.x, flat.z).length() < 1.7
	return false


func _super_of() -> int:
	for i in 2:
		var m: FightMove = sim.fighters[i].move()
		if m != null and m.kind == FightMove.Kind.SUPER:
			return i
	return -1


func _sound(id: String, at: Variant = null) -> void:
	if not demo:
		SndBox.play(id, at)


func _event(e: Dictionary) -> void:
	var who: int = e.who
	var at := Vector3(e.x, e.y, e.z) / 1000.0
	var level: int = e.level
	var a: FightBody = sim.fighters[who]
	var way: Vector3 = _facing(who)
	match e.id:
		"hit", "counter":
			var m: FightMove = a.data.get_move(e.move)
			var counter: bool = e.id == "counter"
			var spot: Vector3 = _spot(who, m, at)
			fx.hit(spot, _blow_way(who, m), level, actors[who].color, counter, a.glow > 0)
			actors[1 - who].strike(Color("#ffc9b0") if not counter else Color("#ff5a78"), 0.06 + 0.025 * level + (0.03 if counter else 0.0))
			actors[1 - who].jolt(minf(1.0, 0.45 + 0.17 * level))
			camera.bump(mini(4, level + (1 if counter and level < 3 else 0)))
			_sound(["hit_light", "hit_light", "hit_mid", "hit_heavy", "blast"][level], spot)
			if counter:
				_sound("slash", spot)
			if level >= 3 and not demo:
				SndBox.duck(-6.0, 0.25)
			last = e
			most_hits[who] = maxi(most_hits[who], e.combo)
			if m.kind == FightMove.Kind.SUPER:
				fx.ring_on_floor(at, 3.2, actors[who].color, 26.0)
				fx.puff(at, 14, 0.07)
			if m.kind == FightMove.Kind.SNUFF:
				fx.gather(spot, Color("#ffb648"), 14, 0.9)
		"block":
			fx.block(_guard_spot(who, a.data.get_move(e.move), at, way), way, level, a.glow > 0)
			actors[1 - who].strike(Color("#a8dcff"), 0.08)
			camera.bump(1 if level < 3 else 2)
			_sound("block", at)
		"armor":
			fx.block(at, -way, level + 1, true)
			actors[who].strike(Color("#ffcf6a"), 0.45)
			camera.bump(2)
			_sound("block", at)
			_sound("hit_mid", at)
		"whiff":
			_sound("whoosh", at)
		"launch":
			camera.bump(3, true)
			fx.ring_on_floor(at, 1.1, Color(stage.dust, 0.5))
			fx.puff(at, 9, 0.045)
		"wall":
			var out: Vector3 = _wall_normal(at)
			stage.crack(at + Vector3(0, stage.crack_height, 0), minf(2.1, stage.crack_height * 3.2))
			fx.splinters(at + Vector3(0, 1.0, 0) + out * 0.3, -out, 18, stage.dust.darkened(0.15))
			fx.put(ArnFx.RING, at + Vector3(0, 1.0, 0) - out * 0.1 + camera.global_basis.z * 0.3, Vector3.ZERO, 16.0, 0.3, 1.5, Color(1, 0.92, 0.8, 0.75))
			for i in 7:
				fx.put(ArnFx.DUST, at + Vector3(0, 0.4 + 0.2 * i, 0) + out * 0.2, -out * 0.02 + out.cross(Vector3.UP) * 0.02 * (i % 3 - 1), 34.0, 0.18, 0.55, Color(stage.dust, 0.4))
			camera.bump(4)
			_sound("hit_heavy", at)
			_sound("blast", at)
		"bound":
			stage.crack(at, 1.7, true)
			fx.ring_on_floor(at, 1.7, Color(1, 0.95, 0.85))
			fx.puff(at, 12, 0.055)
			fx.splinters(at + Vector3(0, 0.1, 0), Vector3(0, 0.6, 0), 12, stage.dust.darkened(0.2))
			camera.bump(3)
			_sound("hit_heavy", at)
		"land":
			fx.puff(at, 5 + level * 3, 0.018 + 0.012 * level)
			if level >= 2:
				camera.bump(1)
			_sound("land" if SndBox.has("land") else "step", at)
		"throw":
			_sound("throw", at)
			camera.push = maxf(camera.push, 0.55)
		"tech":
			fx.block(at, way, 3, true)
			camera.bump(2)
			_sound("block", at)
		"step":
			_sound("dash", at)
		"glow":
			fx.gather(at, Color("#ffb648"), 30, 1.5)
			fx.ring_on_floor(at, 2.6, Color("#ffb648"), 24.0)
			fx.flash_light(at, Color("#ffb648"), 2.4, 26.0)
			camera.bump(2)
			_sound("level_up", at)
		"glow_end":
			for i in 10:
				var s := fx.put(ArnFx.DUST, at + Vector3(0, 0.5 + 0.12 * i, 0), Vector3(sin(i * 1.9) * 0.008, 0.015, cos(i * 1.9) * 0.008), 40.0, 0.12, 0.35, Color(0.35, 0.32, 0.36, 0.35))
				s.spin = 0.02
		"mark":
			_sound("select", at)
		"super":
			_look_at(who, ArnCamera.Shot.SUPER)
			fx.gather(actors[who].body.joint("chest"), actors[who].color, 34, 1.7)
			_sound("warn")
			if not demo:
				SndBox.duck(-10.0, 0.9)
		"quick":
			fx.ring_on_floor(at, 0.9, Color("#a8dcff"))
			_sound("jump", at)
		"ko":
			_sound("ko")
		"combo":
			most_hits[1 - who] = maxi(most_hits[1 - who], 0)


## Which way a blow goes through the other one: forward, up and to the side that the limb swings to, by clip.
const SWINGS: Dictionary = {"uppercut": [0.35, 1.0, 0.0], "crouch_upper": [0.35, 1.0, 0.0], "front_kick": [1.0, 0.45, 0.0], "knee": [0.8, 0.7, 0.0], "overhead": [0.6, -0.8, 0.0], "axe_kick": [0.5, -0.9, 0.0],
	"hook": [0.7, 0.0, 0.7], "mid_kick": [0.7, 0.2, -0.7], "high_kick": [0.7, 0.25, -0.7], "spin_kick": [0.7, 0.1, 0.7], "backfist": [0.7, 0.0, -0.7], "low_kick": [0.7, -0.1, -0.7], "sweep": [0.5, 0.2, -0.8]}


func _blow_way(who: int, m: FightMove) -> Vector3:
	var way: Vector3 = _facing(who)
	var s: Array = SWINGS.get(m.clip, [1.0, 0.0, 0.0])
	if m.level == FightMove.Level.THROW:
		s = [0.3, 1.0, 0.0]
	return (way * s[0] + Vector3.UP * s[1] + way.cross(Vector3.UP) * s[2] * (-1.0 if actors[who].body.mirrored else 1.0)).normalized()


## Where the hand or foot really is: sparks belong there, not in the middle of a box.
func _spot(who: int, m: FightMove, fallback: Vector3) -> Vector3:
	if m == null:
		return fallback
	if m.level == FightMove.Level.THROW:               # the floor hits, not the hand: dust and splinters where the body is
		var down: Vector3 = actors[1 - who].body.joint("hips")
		fx.puff(down, 12, 0.055)
		fx.ring_on_floor(down, 1.8, Color(1, 0.95, 0.85))
		stage.crack(Vector3(down.x, 0, down.z), 1.4, true)
		return down + camera.global_basis.z * 0.3
	var a: ArnActor = actors[who]
	a.display(1.0, false)
	var limb: String = RigClips.striker(m.clip)
	if limb == "":
		return fallback
	if a.body.mirrored:
		limb = limb.replace("_l", "_x").replace("_r", "_l").replace("_x", "_r")
	if a.lead > 0.5:                                   # it is led to the skin, so that is the place
		return a.goal + camera.global_basis.z * 0.12
	var at: Vector3 = a.body.joint(limb)
	var other: Vector3 = _place(1 - who)
	var way: Vector3 = _facing(who)
	var flat := Vector3(at.x - other.x, 0, at.z - other.z)
	var before: float = clampf(-flat.dot(way), 0.12, 0.32)       # always on the near side of the body that is hit
	var beside: float = clampf(flat.dot(way.cross(Vector3.UP)), -0.18, 0.18)
	at.y = clampf(at.y, 0.12, maxf(0.3, actors[1 - who].body.joint("head").y - 0.06))   # an uppercut ends above the head but lands on the jaw
	at = Vector3(other.x, at.y, other.z) - way * before + way.cross(Vector3.UP) * beside
	return at + camera.global_basis.z * 0.22


## A guarded blow lands on the arms, or on the shin when it is low.
func _guard_spot(who: int, m: FightMove, at: Vector3, way: Vector3) -> Vector3:
	var chest: Vector3 = actors[1 - who].body.joint("chest")
	var high: float = clampf(_spot(who, m, at).y, 0.2, chest.y + 0.06)
	var head: Vector3 = actors[who].body.joint("head")
	if high > 0.8 and (chest - head).dot(way) < 0.55:  # whoever leans into the blow has his face there
		high = clampf(high, 0.8, maxf(0.8, head.y - 0.24))
	return Vector3(chest.x, high, chest.z) - way * 0.22 + camera.global_basis.z * 0.18


static func _wall_normal(at: Vector3) -> Vector3:
	return Vector3(signf(at.x), 0, 0) if absf(at.x) > absf(at.z) else Vector3(0, 0, signf(at.z))


## Entrance, last blow, winner: the shots between the fighting.
func _phases() -> void:
	var t: int = sim.phase_t
	if camera.shot == ArnCamera.Shot.SUPER and sim.flash <= 1:
		camera.cut(ArnCamera.Shot.FIGHT, Vector3.ZERO, Vector3.RIGHT, 1.0, 10.0)
	if sim.phase_id == FightSim.INTRO and sim.round == 1 and not short:
		if t == 60:
			_look_at(1, ArnCamera.Shot.INTRO)
		elif t == 120:
			camera.cut(ArnCamera.Shot.FIGHT, Vector3.ZERO, Vector3.RIGHT, 1.0, 34.0)
	if sim.phase_id != _was_phase:
		_was_phase = sim.phase_id
		if sim.phase_id == FightSim.KO:
			var decided: bool = is_decided()
			if bout == null:
				sim.rules.ko_steps = LAST_KO if decided and not demo else NEXT_KO
			var by_blow: bool = sim.fighters[0].hp <= 0 or sim.fighters[1].hp <= 0
			perfect = sim.round_winner >= 0 and sim.fighters[sim.round_winner].hp == sim.fighters[sim.round_winner].data.hp
			if by_blow and not demo:
				slow(0.20 if decided else 0.32, KO_CRAWL if not _calm else KO_CRAWL / 2)
				camera.cut(ArnCamera.Shot.LAST, Vector3.ZERO, Vector3.RIGHT, 1.0 if real % 2 == 0 else -1.0, 8.0)
				camera.trauma = 0.0 if _calm else 1.0
				var loser: int = 0 if sim.fighters[0].hp <= 0 else 1
				fx.flash_light(_place(loser) + Vector3(0, 1.2, 0), Color.WHITE, 2.6, 16.0)
		elif sim.phase_id == FightSim.OVER:
			over.emit(sim.winner)
	if sim.phase_id == FightSim.KO and not demo and t == 78 and sim.round_winner >= 0:
		_look_at(sim.round_winner, ArnCamera.Shot.WIN, 26.0)


## Has this round given someone the match?
func is_decided() -> bool:
	return sim.wins[0] >= sim.rules.rounds_to_win or sim.wins[1] >= sim.rules.rounds_to_win


## Both strike at the same time, near each other, and the blow would end it for one of them: time crawls until it is known who was first.
func _close_call() -> void:
	if demo or bout != null or sim.phase_id != FightSim.FIGHT or sim.flash > 0:
		return
	var a: FightBody = sim.fighters[0]
	var b: FightBody = sim.fighters[1]
	var both: bool = a.state == FightBody.State.ATTACK and b.state == FightBody.State.ATTACK and a.contact == 0 and b.contact == 0 and a.pause == 0 and b.pause == 0
	if both:
		var ma: FightMove = a.move()
		var mb: FightMove = b.move()
		both = a.t < ma.startup + ma.active and b.t < mb.startup + mb.active and mini(ma.startup - a.t, mb.startup - b.t) <= 7
		both = both and (b.hp <= ma.damage and sim.gap < ma.reach(260) + 120 or a.hp <= mb.damage and sim.gap < mb.reach(260) + 120)
	if both and camera.shot == ArnCamera.Shot.FIGHT:
		close_calls += 1
		slow(0.24, 90)
		camera.cut(ArnCamera.Shot.CLOSE)
		_sound("warn")
	elif not both and camera.shot == ArnCamera.Shot.CLOSE:
		slow(1.0, 1)
		camera.cut(ArnCamera.Shot.FIGHT, Vector3.ZERO, Vector3.RIGHT, 1.0, 16.0)


## Practice: green what can be hit, red what hits, yellow what is about to.
func _draw_boxes() -> void:
	_boxes_node.visible = true
	_boxes.clear_surfaces()
	_boxes.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in sim.fighters:
		var r: float = sim.rules.hurt_radius / 1000.0
		_box(b, -r, r, r, b.hurt_low() / 1000.0, b.hurt_high() / 1000.0, Color(0.2, 1.0, 0.45, 0.22))
		var m: FightMove = b.move()
		if b.state == FightBody.State.ATTACK and m != null and b.t < m.startup + m.active:
			var c := Color(1.0, 0.12, 0.12, 0.55) if b.t >= m.startup else Color(1.0, 0.85, 0.2, 0.14)
			_box(b, m.near / 1000.0, m.far / 1000.0, m.wide / 1000.0, (b.y + m.low_y) / 1000.0, (b.y + m.high_y) / 1000.0, c)
	_boxes.surface_end()


func _box(b: FightBody, from: float, to: float, wide: float, low: float, top: float, c: Color) -> void:
	var f := Vector3(b.face_x, 0, b.face_z) / 1000.0
	var s := f.cross(Vector3.UP)
	var at := Vector3(b.x, 0, b.z) / 1000.0
	var p: Array[Vector3] = []
	for i in 8:
		p.append(at + f * (from if i & 1 == 0 else to) + s * (-wide if i & 2 == 0 else wide) + Vector3(0, low if i & 4 == 0 else top, 0))
	for q: Array in [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]]:
		for i: int in [0, 1, 2, 0, 2, 3]:
			_boxes.surface_set_color(c)
			_boxes.surface_add_vertex(p[q[i]])
