class_name GameFigure
extends RefCounted
## How one of the two looks and what he tells: the rules (kit/fight) know where he stands and what he does, this makes a picture and events of it.
## So light, dust and sounds of the kits hear the duel like any other fight, and none of them can change it.

const S := FightBody.State
## What he does, in the words that the rest of the game knows (hints, music, tests).
const WORDS: Dictionary = {S.CROUCH: "crouch", S.DASH: "dash", S.BACKDASH: "dash", S.PREJUMP: "air", S.AIR: "air", S.ATTACK: "attack", S.HIT: "hurt", S.BLOCK: "block",
	S.LAUNCHED: "hurt", S.DOWN: "down", S.GETUP: "down", S.HOLD: "throw", S.HELD: "hurt", S.TECH: "break"}

var who: ActBody
var body: FightBody
var middle: float                      # x of the middle of the stage, px
var floor_y: float
var other: FightBody                   # who holds him when he is thrown
var st: String = "stand"
var _was: int = S.STAND
var _move: int = -1
var _foot: int = 0


func _init(actor: ActBody, of: FightBody, against: FightBody, a_middle: float, a_floor: float) -> void:
	who = actor
	body = of
	other = against
	middle = a_middle
	floor_y = a_floor


func at(x: int, y: int) -> Vector2:
	return Vector2(middle + x * GameBout.PX, floor_y - y * GameBout.PX).round()


## After every step of the rules.
func follow() -> void:
	var here := at(body.x, body.y) if body.state != S.HELD else _carried()
	who.vel = here - who.position
	who.position = here
	who.facing = 1 if body.looks_right else -1
	who.on_floor = body.y == 0
	st = WORDS.get(body.state, "stand")
	_tell()
	_was = body.state
	_move = body.move_id if body.state == S.ATTACK and body.t > 0 else -1


## The rules put whoever is thrown on the other side at the end of the hold. Here he flies there, over the shoulder.
func _carried() -> Vector2:
	var way := clampf((body.t / float(maxi(body.dur, 1)) - 0.30) / 0.70, 0.0, 1.0)
	var side := signf(body.x - other.x)
	return at(roundi(lerpf(body.x, other.x - side * 900.0, smoothstep(0.0, 1.0, way))), roundi(sin(way * PI) * 1100.0))


func _tell() -> void:
	var now := body.state
	if now == S.ATTACK:
		var m := body.move()
		if _move != body.move_id or body.t == 1:
			who.tell("wind", {"move": m.id, "weight": m.weight, "startup": m.startup})
		if body.t == m.startup and body.pause == 0:
			who.tell("swing", {"move": m.id, "weight": m.weight})
	if now == _was:
		if now in [S.WALK_F, S.WALK_B] and body.t % 16 == 8:
			_foot = 1 - _foot
			who.tell("step", {"foot": _foot, "speed": 0.0})
		return
	match now:
		S.DASH, S.BACKDASH: who.tell("dash", {"kind": "ground"})
		S.AIR when _was == S.PREJUMP: who.tell("jump", {"kind": "ground"})
		S.LAND: who.tell("land", {"weight": 1, "speed": 4.0})
		S.DOWN: who.tell("land", {"weight": 3, "speed": 6.0})
	if _was in [S.DASH, S.BACKDASH]:
		who.tell("dash_end")


## For the picture: a clip of the sheet, its phase and the place in it.
func state(clock: int) -> Dictionary:
	var v := body.view()
	var clip: String = v.clip
	if body.state == S.ATTACK and body.move().kind == FightMove.Kind.THROW:
		clip = "throw"
	clip = GameBout.CLIPS.get(clip, clip)
	var t: float = v.t / 1000.0
	if v.clip == "walk_b":                  # the same steps, backwards
		t = 1.0 - t
	if clip in ["idle", "win"]:
		t = who.round_at(clip, clock, 96.0)
	if body.state in [S.CROUCH, S.DOWN]:     # breathes
		t = who.round_at(clip, clock, 96.0) if v.phase == "loop" else t
	return {"clip": who.picture_of(clip), "phase": v.phase, "t": t, "facing": who.facing, "aim": Vector2(who.facing, 0), "shooting": false, "flash": false, "state": st,
		"attack": body.move().id if body.state == S.ATTACK else "", "charge": 0.0}
