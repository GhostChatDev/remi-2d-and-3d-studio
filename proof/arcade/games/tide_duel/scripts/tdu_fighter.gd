class_name TduFighter
extends ActBody
## One of the two as the picture sees him. The rules (TduFight) know where he stands and what he does; this says it in the words of a painted figure (PntSkin, PntGuard), and tells light and sound.
## None of it can change the fight.

const S := FightBody.State
const SWAYS: Array[String] = ["", "crouch", "jump", "backdash"]
const SIDES: Array[String] = ["high", "middle", "low", "high", "middle"]       # of the blow that he meets, by FightMove.Level

var id: String
var one: Dictionary
var body: FightBody
var other: FightBody
var sim: TduFight
var skin_: PntSkin
var pattern: Dictionary = {}           # PntSkin asks how long the parts of a blow are
var stage_x: float = 0.0                # x of the middle of the stage, px
var floor_y: float = 0.0
var repels: int = 0                    # blows he has repelled, for the step of the dance
const ROW: int = 120                   ## steps between two deflects that still count as a row
var _row_at: int = -999
var row: int = 0                       # and how many of them in a row: a hit or a while of quiet ends it
var met: bool = false                  # what he holds now was a repel, no plain guard
var met_side: String = "middle"
var met_at: Vector2 = Vector2.ZERO
var ends_row: bool = false
var clock: int = 0
var flash: int = 0
var doll: TduDoll = null               ## he is beaten and falls as a rag doll
var comes: TduComes = null             ## he is on his way to the first round
var win: TduWins = null                ## he has won, and shows it
var _met_t: int = 0
var _was: int = S.STAND
var _move: int = -1
var _swung: bool = false
var _foot: int = 0


static func enter(who: String, of: TduFight, number: int) -> TduFighter:
	var f := TduFighter.new()
	f.id = who
	f.one = TduBook.PEOPLE[who]
	f.sim = of
	f.body = of.fighters[number]
	f.other = of.fighters[1 - number]
	f.size = Vector2i(roundi(TduBook.REMI * 0.4), roundi(TduBook.REMI * float(f.one.tall)))
	f.ghost = true
	return f


func dress(sharp: float) -> void:
	skin_ = PntSkin.wear(self, "res://games/tide_duel/art/" + str(one.art), TduBook.REMI * float(one.tall))
	skin_.watches = false
	skin_.bars = false
	skin_.body.sharp = sharp
	skin_.body.fit()
	SndLayers.listen(self, {"material": "cloth", "size": 1.0 / float(one.voice), "ground": "wood"})


func height() -> float:
	return float(size.y)


func at(x: int, y: int) -> Vector2:
	return Vector2(stage_x + x * TduBook.PX, floor_y - y * TduBook.PX)


func _physics_process(_delta: float) -> void:
	clock += 1
	flash = maxi(flash - 1, 0)
	show_picture()
	_give()


# --- soft body: what a blow does to the whole of him, over the drawn poses ---------------------------------------------------------------------------

const STIFF: float = 0.30              ## how fast he springs back, and how much of the swing is left each step
const SOFT: float = 0.66
var _wide: float = 0.0                 # so much broader than drawn; as much flatter he is
var _wide_v: float = 0.0
var _bent: float = 0.0                 # radians round his feet
var _bent_v: float = 0.0
var _shakes: int = 0
var _hard: int = 1                     # weight of the last blow


## A blow meets him: flat for one step, thrown back round his feet, then he swings back. weight 1 to 4.
func struck_by(weight: int, way: float) -> void:
	is_in_it()
	_wide = 0.07 + 0.045 * weight
	_wide_v = 0.0
	_bent_v = way * (0.035 + 0.022 * weight)
	_shakes = 3 + weight * 3
	_hard = weight


## The step in which a blow meets him: all of the pose at once, before the world stands still. Otherwise he would stand there as if nothing had happened, and only be hurt afterwards.
## Call it before ActStep.freeze().
func is_in_it() -> void:
	if skin_ == null:
		return
	var lit := flash
	flash = 0                                         # the white of it is for the steps that are seen
	for i in 4 if body.state != S.ATTACK else 1:
		show_picture()
	flash = lit


## His own blow lands: long into it, then the pop of the held pose.
func strikes_with(weight: int) -> void:
	_wide = 0.05 + 0.03 * weight
	_wide_v = 0.012 * weight


func _give() -> void:
	if skin_ == null:
		return
	if doll != null:                                    # flat where he touches the ground, whichever way he is turned
		var flat := clampf(doll.flat, -0.16, 0.36)
		var low := doll.at.y + doll._below() - position.y
		var by := Vector2(1.0 + flat * 0.8, 1.0 - flat)
		skin_.transform = Transform2D(0.0, by, 0.0, Vector2(0.0, low * (1.0 - by.y)))
		return
	var runs := ActStep.running()
	if runs or absf(_bent_v) > 0.03:                   # into the blow he goes even while the world stands still
		_wide_v = (_wide_v - _wide * STIFF) * SOFT
		_wide += _wide_v
		_bent_v = (_bent_v - _bent * STIFF * 0.8) * (SOFT + 0.06)
		_bent += _bent_v
	var trembles := 0.0
	if _shakes > 0:
		_shakes -= 1
		if not runs and not ActJuice.calm:
			trembles = (5.0 + 3.0 * _hard) * (1 if _shakes % 2 == 0 else -1) * minf(_shakes / 6.0, 1.0)
	var draws_up := 0.0                                 # the last steps of a long wind-up: he gathers himself
	if body.state == S.ATTACK and body.move().startup >= 9 and body.t < body.move().startup:
		draws_up = 0.05 * smoothstep(0.35, 0.9, body.t / float(body.move().startup))
	var rises := clampf(absf(body.vy) / 150.0, 0.0, 1.0) * 0.07 if body.state in [S.AIR, S.LAUNCHED] else 0.0       # long in flight
	if body.state == S.LAND:
		rises = -0.10 * (1.0 - _part())
	if in_finish():
		draws_up = 0.0
	var wide := clampf(_wide + draws_up - rises, -0.2, 0.28)
	var k := Vector2(1.0 + wide, 1.0 - wide * 0.8)
	var turn := clampf(_bent - draws_up * 0.9 * facing, -0.32, 0.32) if on_floor else 0.0
	skin_.transform = Transform2D(turn, k, 0.0, Vector2(trembles, 0.0))


## After every step of the rules.
## The floor shook under him.
func jolted() -> void:
	_wide_v -= 0.035


func follow() -> void:
	if comes != null:
		vel = comes.place() - position
		position = comes.place()
		facing = 1 if body.looks_right else -1
		on_floor = comes.at(comes.clock).y <= 0.0
		return
	if doll != null:
		if sim.phase_id != FightSim.INTRO and (sim.finish_by >= 0 or body.hp <= 0):
			doll.step()
			skin_.mood = doll.mood()
			on_floor = doll.low
			pattern = {}
			return
		doll.ends()
		doll = null
	if win != null and sim.phase_id not in [FightSim.KO, FightSim.OVER]:
		win.ends()
		win = null
	var here := at(body.x, body.y)
	if in_finish():
		here = _staged()
	elif body.state == S.HELD:
		here = _carried()
	elif body.state == S.HIT and sim.sway[body.who] > 0:               # on the spot, but the picture gives way
		var out := sin(PI * clampf(body.t / float(maxi(body.dur, 1)), 0.0, 1.0))
		var way := sim.sway[body.who]
		here += Vector2(-signf(body.face_x) * (74.0 if way == 3 else 26.0) * out, -(84.0 * out if way == 2 else 0.0))
	vel = here - position
	position = here
	facing = 1 if body.looks_right else -1
	if in_finish():
		facing = sim.finish_way * TduEnds.looks_to(id, body.t) if sim.finish_by == body.who else -sim.finish_way
	on_floor = in_finish() or body.state == S.HELD or not sim.flies(body)
	if body.state != S.BLOCK:
		met = false
	_met_t = _met_t + 1 if met else 0
	if body.state == S.ATTACK:
		var m := body.move()
		pattern = {"warn": m.startup, "active": m.active, "recover": m.recovery}
	else:
		pattern = {}
	_tell()
	_was = body.state
	_move = body.move_id if body.state == S.ATTACK else -1


func in_finish() -> bool:
	return sim.finish_by >= 0 and body.state in [S.HOLD, S.HELD]


func _staged() -> Vector2:
	var t := float((body if body.state == S.HOLD else other).t)
	if body.state == S.HELD:
		var his := TduEnds.his(other.data.id, t)
		return at(sim.finish_at + sim.finish_way * roundi(his.x), sim.floor_[body.who] + roundi(his.y))
	var place := TduEnds.way(id, t, float((sim.finish_from - sim.finish_at) * sim.finish_way), sim.finish_ends)
	return at(sim.finish_at + sim.finish_way * roundi(place.x), sim.floor_[body.who] + roundi(place.y))


## Thrown: over his head to the other side of him who holds.
func _carried() -> Vector2:
	var way := clampf((body.t / float(maxi(body.dur, 1)) - 0.30) / 0.70, 0.0, 1.0)
	var side := signf(body.x - other.x)
	return at(roundi(lerpf(body.x, other.x + side * 1100.0, smoothstep(0.0, 1.0, way))), sim.floor_[body.who] + roundi(sin(way * PI) * 1300.0))


func _tell() -> void:
	var now := body.state
	if now == S.ATTACK:
		var m := body.move()
		if _move != body.move_id or body.t == 1:
			tell("wind", {"move": m.id, "weight": m.weight, "startup": m.startup})
			_swung = false
		if body.t >= m.startup and not _swung:
			_swung = true
			tell("swing", {"move": m.id, "weight": m.weight})
	if now == _was:
		if now in [S.WALK_F, S.WALK_B] and body.t % 18 == 9:
			_foot = 1 - _foot
			tell("step", {"foot": _foot, "speed": 0.0})
		return
	match now:
		S.DASH, S.BACKDASH: tell("dash", {"kind": "ground"})
		S.AIR when _was == S.PREJUMP: tell("jump", {"kind": "ground"})
		S.LAND: tell("land", {"weight": 2, "speed": 6.0})
		S.DOWN: tell("land", {"weight": 3, "speed": 8.0})


# --- the picture ----------------------------------------------------------------------------------------------------------------------------------

## The place in the part of a state, 0 to 1.
func _part() -> float:
	return clampf(body.t / float(maxi(body.dur, 1)), 0.0, 1.0)


func state() -> Dictionary:
	var out := _seen() if body != null else {"clip": "idle", "phase": "loop", "t": 0.0}
	out.merge({"state": "play", "facing": facing, "flash": flash > 0, "attack": "", "step": body.t if body != null else 0})
	return out


func _seen() -> Dictionary:
	if comes != null:
		return comes.seen()
	if doll != null:
		return {"clip": "launched", "phase": "stun", "t": 0.5}
	var i := body.who
	if in_finish():
		return _finish_seen()
	if sim.broken[i] > 0 and body.state == S.HIT:
		return {"clip": "guard_break", "phase": "active", "t": _part(), "side": "middle", "chain": 0, "last": false, "at": middle_at()}
	if body.state == S.HIT and sim.sway[i] > 0:
		return {"clip": SWAYS[sim.sway[i]], "phase": "active", "t": _part()}
	if body.state == S.HIT and sim.bounced[i] > 0:                      # his weapon springs off and takes him with it
		return {"clip": "guard" if fig_is_person() else "guard_hit", "phase": "active", "t": _part(), "side": "middle", "chain": 0, "last": false, "at": middle_at(), "springs": 1.0 - 0.9 * _part(), "push": Vector2(-facing, 0), "weight": 2}
	match body.state:
		S.STAND, S.WALK_F, S.WALK_B, S.RISE when sim.guards[i] == 1:
			return {"clip": "guard", "phase": "loop", "t": 0.0, "side": "middle", "chain": 0, "last": false, "at": middle_at()}
		S.STAND, S.RISE:
			if body.cheers:
				return {"clip": "idle", "phase": "loop", "t": 0.0}
			return {"clip": "idle", "phase": "loop", "t": 0.0}
		S.WALK_F, S.WALK_B:
			return {"clip": "guard", "phase": "loop", "t": 0.0, "side": "middle", "chain": 0, "last": false, "at": middle_at()}
		S.CROUCH: return {"clip": "crouch", "phase": "loop", "t": 0.0}
		S.RUN: return {"clip": "run", "phase": "loop", "t": fposmod(body.t / 30.0, 1.0)}
		S.DASH: return {"clip": "dash", "phase": "active", "t": _part()}
		S.BACKDASH: return {"clip": "backdash", "phase": "active", "t": _part()}
		S.PREJUMP: return {"clip": "crouch", "phase": "loop", "t": 1.0}
		S.AIR: return {"clip": "jump" if body.vy > 25 else "apex" if body.vy > -30 else "fall", "phase": "active", "t": clampf(0.5 - body.vy / 220.0, 0.0, 1.0)}
		S.LAND: return {"clip": "land", "phase": "recovery", "t": _part()}
		S.ATTACK: return _blow()
		S.HOLD: return {"clip": "attack", "attack": body.move().clip, "phase": "active" if _part() < 0.35 else "recovery", "t": _part()}
		S.BLOCK:
			return {"clip": "repel" if met else "guard_hit", "phase": "active", "t": _part(), "side": met_side, "chain": repels, "last": ends_row, "at": met_at, "push": Vector2(-facing, 0), "weight": 2, "step": _met_t if met else body.t}
		S.HIT, S.TECH: return {"clip": "hurt" if body.dur < 26 else "hit_mid", "phase": "stun", "t": _part()}
		S.LAUNCHED, S.HELD, S.SPLAT: return {"clip": "launched", "phase": "stun", "t": clampf(0.5 - body.vy / 220.0, 0.0, 1.0)}
		S.CRUMPLE when not fig_is_person():                                # a frog has no crutch to lean on
			return {"clip": "guard_break", "phase": "active", "t": _part(), "side": "middle", "chain": 0, "last": false, "at": middle_at()}
		S.CRUMPLE: return {"clip": "dizzy", "phase": "stun", "t": _part()}
		S.DOWN: return {"clip": "knockdown" if fig_is_person() and body.hp > 0 else "ko", "phase": "stun", "t": clampf(0.5 + body.t / 30.0, 0.0, 1.0) if body.hp > 0 else clampf(body.t / 26.0, 0.0, 1.0) if sim.last[body.who] == 3 else 1.0}
		S.GETUP, S.ROLL: return {"clip": "land", "phase": "recovery", "t": _part()}
	return {"clip": "idle", "phase": "loop", "t": 0.0}


## One more deflect: how many in a row now.
func counts_row() -> void:
	row = row + 1 if row > 0 and sim.step_no - _row_at < ROW else 1
	_row_at = sim.step_no


func fig_is_person() -> bool:
	return skin_ != null and skin_.fig.kind != "frog"


func middle_at() -> Vector2:
	return position + Vector2(facing * size.y * 0.42, -size.y * 0.55)


func _blow() -> Dictionary:
	var m := body.move()
	var v := body.view()
	return {"clip": "attack", "attack": m.clip, "phase": v.phase, "t": v.t / 1000.0}


func _finish_seen() -> Dictionary:
	var t := (body if body.state == S.HOLD else other).t
	if body.state == S.HELD:
		var how: Array = TduEnds.looks(other.data.id, t)          # [what, how far in it]
		match how[0]:
			"hurt": return {"clip": "hit_mid", "phase": "stun", "t": clampf(how[1] / 40.0, 0.0, 0.5)}
			"up": return {"clip": "launched", "phase": "stun", "t": clampf(how[1] / 50.0, 0.0, 1.0)}
			"down": return {"clip": "ko", "phase": "stun", "t": clampf(how[1] / 22.0, 0.0, 1.0)}
		return {"clip": "guard_break", "phase": "active", "t": 0.3, "side": "middle", "chain": 0, "last": false, "at": middle_at(), "step": mini(t, 12) if how[0] == "open" else 12}
	var blow := TduEnds.blow(id, t)                        # [clip, phase, part, steps of its wind-up]
	pattern = {"warn": blow[3], "active": 5, "recover": 26}
	return {"clip": "attack", "attack": blow[0], "phase": blow[1], "t": blow[2]}


## The hand of whoever fights without a weapon, and where it points: px of the world. For the water and the ice that Nerin holds.
func hand() -> Array[Vector2]:
	var s := skin_.body.solve
	var k := Vector2(skin_.tall * skin_.body.facing, skin_.tall)
	var wrist: Vector3 = s.spot[skin_.fig.id.hand_r]
	var elbow: Vector3 = s.spot[skin_.fig.id.lower_r]
	var a := PntSolve.seen(wrist) * k
	var b := PntSolve.seen(elbow) * k
	return [position + a, (a - b).normalized()]


## The way that her hand took in this blow until now: [place of the hand, angle, length] for each moment, reckoned from the drawn poses with a second skeleton that nobody sees.
func hand_way(from: float, to: float, many: int) -> Array:
	if _ghost == null:
		_ghost = PntSolve.new(skin_.fig)
	var k := Vector2(skin_.tall * skin_.body.facing, skin_.tall)
	var out := []
	for i in many:
		_ghost.pose(skin_.moves.way(skin_.moves.blow, lerpf(from, to, i / float(many - 1))))
		var a := PntSolve.seen(_ghost.spot[skin_.fig.id.hand_r]) * k
		var b := PntSolve.seen(_ghost.spot[skin_.fig.id.lower_r]) * k
		out.append([position + a, (a - b).angle(), size.y * 0.46])
	return out


var _ghost: PntSolve


## The point of a weapon.
func tip() -> Vector2:
	var blade: Variant = skin_.fig.marks.get("blade")
	if blade == null or not skin_.fig.id.has("weapon"):
		var h := hand()
		return h[0] + h[1] * size.y * 0.42
	return position + (skin_._blade_of(skin_.body.solve)[1] as Vector2)


## The kit would draw a doll for a body without a picture.
func _draw() -> void:
	pass
