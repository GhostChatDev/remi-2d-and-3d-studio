class_name DuelFalls
extends PntMoves
## The half of DuelMoves in which a duelist is not the one who strikes: his stance, and how he is pinned, reels, kneels, takes the final stroke, rises as another or yields.

const REELS: Vector3 = Vector3(9, 24, 44)  # steps until he is thrown open, has caught himself, is on his knee
const UP: int = 24                         # and so many before the end he begins to stand up

var foe: CmbFoe
var meets: DuelMeets
var since: int = 999                       # steps since the last contact
var last: Dictionary = {}                  # the blow that landed last, and its contact pose
var held: PackedFloat32Array = []
var ward_side: String = "middle"
var ward_at: Vector2 = Vector2.INF
var ward_t: int = 99
var part: int = 0                          # the lamp whose stance he has
var ready_: bool = true                    # false: he stands about and leans on his stick
var _key: String = ""
var _begun: PackedFloat32Array = []        # his pose when this began
var _fix: PackedFloat32Array = []          # what lays the weapon on the contact
var _paces: float = 0.0
var _met: bool = false                     # a contact in this very step
var _what: String = ""
var up_again: float = 0.0                 # 0 kneeling, 1 he stands: beaten, and at peace with it


func low() -> String:
	return "low_" if part > 0 and has("low_stand") else ""


func stance() -> PackedFloat32Array:
	var name := low() + "stand"
	if has("ready") and ready_:                  # with a stick: lifted for the fight, else he leans on it
		name = "ready"
	var breath := 0.5 - 0.5 * cos(TAU * life / (96.0 if part > 0 else 128.0))
	var p := PntPose.mix(get_pose(name), get_pose(name + "_b"), breath)
	p[PntPose.CRUNCH] -= 3.0 * breath
	p[PntPose.AIM] += 2.0 * sin(TAU * life / 128.0 - 0.9)
	p[PntPose.HIPS] += 0.012 * sin(TAU * life / 210.0)
	p[PntPose.LOOK] += 8.0
	face = book[name].face
	return p


func _ward_pose(side: String) -> PackedFloat32Array:
	return get_pose("ward." + side)


func _pinned() -> PackedFloat32Array:
	face = "surprised"
	var a := "pinned.%s" % _what
	if not has(a):
		return _reels()
	var one := get_pose(a)
	if _what == "thrust" and foe.target() != null:
		var f := meets.fix(one, foe.target().position + Vector2(foe.target().facing * 26, -10), false, foe)
		var on := 1.0 - smoothstep(24.0, 34.0, _in)
		for i in PntPose.size:
			one[i] += f[i] * on
	var from := _begun.duplicate()
	PntPose.unwind(from, one)
	var p := PntPose.mix(from, one, 1.0 - pow(1.0 - minf((_in + 1) / 5.0, 1.0), 2.0))
	var next := get_pose(a + ".b")
	PntPose.unwind(p, next)
	p = PntPose.mix(p, next, _ease(clampf((_in - 16.0) / 16.0, 0.0, 1.0)))
	if _in > 8 and _in < 30 and not calm:         # he pulls at it, or shakes his head
		p[PntPose.HAND_R] -= 0.02 * absf(sin(_in * 0.55)) * float(_what == "thrust")
		p[PntPose.TILT] += 9.0 * sin(_in * 0.6) * float(_what == "sweep")
	return _gets_up(p, foe.stun_len - foe.t, 18)


func _gets_up(p: PackedFloat32Array, left: int, long: int) -> PackedFloat32Array:
	var k := 1.0 - clampf(left / float(long), 0.0, 1.0)
	if k <= 0.0:
		return p
	var s := stance()
	PntPose.unwind(p, s)
	return PntPose.mix(p, s, _ease(k))


## His balance is gone. The contact stands as long as the time does; then arm and weapon fly wide, one foot catches him a step behind, and he sinks on his knee.
func _reels() -> PackedFloat32Array:
	if since == 0 and not held.is_empty():
		return held
	var at := [_begun if since > _in + 1 or held.is_empty() else held, get_pose("open.1"), get_pose("open.2"), get_pose("kneel")]
	for i in 3:
		PntPose.unwind(at[i], at[i + 1])
	face = "surprised" if _in < REELS.x + 4 else "hurt"
	var p: PackedFloat32Array
	if _in <= REELS.x:
		p = PntPose.mix(at[0], at[1], 1.0 - pow(1.0 - _in / REELS.x, 2.6))
	elif _in <= REELS.y:
		p = PntPose.glide(at[0], at[1], at[2], at[3], _ease((_in - REELS.x) / (REELS.y - REELS.x)))
	else:
		var u := clampf((_in - REELS.y) / (REELS.z - REELS.y), 0.0, 1.0)
		p = PntPose.mix(at[2], at[3], u * u * (3.0 - 2.0 * u))
		p[PntPose.HIPS + 1] -= 0.022 * sin(PI * clampf((u - 0.7) / 0.6, 0.0, 1.0))        # the knee meets the planks
		face = book["kneel"].face
	var breath := sin(TAU * life / 38.0) * smoothstep(REELS.y, REELS.z, _in)
	p[PntPose.CRUNCH] -= 5.0 * breath
	p[PntPose.HAND_R + 1] += 0.004 * breath
	return _gets_up(p, foe.stun_len - foe.t, UP)


## The final stroke has met him.
func _taken(u_from: PackedFloat32Array) -> PackedFloat32Array:
	face = "surprised"
	return PntPose.mix(u_from, get_pose("struck"), minf(0.72 + _in / 9.0, 1.0))


## One lamp is out: he hangs on his weapon, then he strikes its foot on the ground, draws himself up to his whole height and sinks into the other stance.
func _rises() -> PackedFloat32Array:
	part = foe.duel.part
	var long := float(foe.rise_steps)
	var from := _taken(_begun)
	var at := [from, get_pose("dark"), get_pose("rise.1"), get_pose("rise.2"), stance()]
	var when := [0.12, 0.36, 0.58, 0.76, 1.0]
	var u := clampf(foe.t / long, 0.0, 1.0)
	if u <= when[0]:
		return from
	for i in 4:
		if u <= when[i + 1]:
			PntPose.unwind(at[i], at[i + 1])
			face = ["hurt", "angry", "angry", "angry"][i]
			var k: float = clampf((u - when[i]) / (when[i + 1] - when[i]), 0.0, 1.0)
			return PntPose.mix(at[i], at[i + 1], _ease(minf(k * (1.35 if i < 2 else 1.1), 1.0)))
	return at[4]


func _yields() -> PackedFloat32Array:
	var p := _taken(_begun)
	var a := get_pose("yield.1" if has("yield.1") else "dark")
	var b := get_pose("yield.2" if has("yield.2") else "kneel")
	PntPose.unwind(p, a)
	p = PntPose.mix(p, a, _ease(clampf((_in - 14.0) / 26.0, 0.0, 1.0)))
	PntPose.unwind(p, b)
	p = PntPose.mix(p, b, _ease(clampf((_in - 52.0) / 34.0, 0.0, 1.0)))
	if _in > 60:
		face = "sleep"
		p[PntPose.CRUNCH] -= 3.0 * sin(TAU * life / 110.0)
	if up_again > 0.0:
		var one := get_pose("rise.1" if has("rise.1") else "kneel")
		var stands_ := PntPose.mix(get_pose("stand"), get_pose("stand_b"), 0.5 - 0.5 * cos(TAU * life / 128.0))
		face = "calm"
		if up_again < 0.5:
			PntPose.unwind(p, one)
			return PntPose.mix(p, one, _ease(up_again * 2.0))
		PntPose.unwind(one, stands_)
		return PntPose.mix(one, stands_, _ease(up_again * 2.0 - 1.0))
	return p
