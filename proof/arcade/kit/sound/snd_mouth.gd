class_name SndMouth
extends RefCounted
## A throat and a mouth by maths: a buzz and some breath go through four hollows, and where the hollows ring decides which vowel it is.
## The choir of a tune, the speech of SndTalk and the beasts of SndCry are all made of this one voice.
##   SndMouth.sing(out, 32000, {"f0": 220.0, "len": 1.0, "vowel": "a", "vowel1": "o", "size": 1.17})      adds one voice; fields: MOUTH
##   SndMouth.choir("a")          a choir as an instrument for SndReal; in a tune: voice choir sample=mouth:a attack=0.3 release=0.7

const VOWELS: Dictionary = {                 # Hz where a grown man's mouth rings
	"a": [710.0, 1130.0, 2480.0, 3350.0], "e": [470.0, 1780.0, 2450.0, 3400.0], "i": [290.0, 2150.0, 2850.0, 3500.0],
	"o": [440.0, 860.0, 2380.0, 3250.0], "u": [320.0, 760.0, 2200.0, 3200.0], "m": [240.0, 1000.0, 2100.0, 3000.0], "r": [420.0, 1250.0, 1650.0, 3100.0],
}
const RING: Array[float] = [75.0, 95.0, 150.0, 230.0]       # Hz how wide each hollow rings
const SHARE: Array[float] = [1.0, 0.8, 0.95, 0.65]          # the upper ones make words out of a hum
const MOUTH: Dictionary = {
	"at": 0.0, "len": 0.3, "vol": 1.0, "attack": 0.02, "release": 0.05,
	"f0": 120.0, "f1": 0.0, "bend": 6.0,         # pitch from f0 to f1 (0 = stays); a bigger bend is faster
	"arch": 0.0,                                 # half notes the pitch rises until the middle and falls again
	"vowel": "a", "vowel1": "", "size": 1.0,     # size of the hollows: 1.17 a woman, 1.35 a child, 0.6 a giant (their ring, not their pitch)
	"push": 0.5,                                 # 0 a sigh, 1 a shout: how sharp the buzz is
	"breath": 0.08, "rough": 0.0,                # air between the tones; 1 = a throat that rattles
	"vib": 0.0, "vib_hz": 5.3, "seed": 1,
	"again": 0.0,                                # s after which all of it comes back to the sample, for a loop; 0 = never
}
const CONTROL: int = 64
const SINGERS: int = 4
const TURN: float = 2.5          # s a sung note goes round in
const BEGIN: float = 0.4         # s before that, until every hollow rings

static var _choirs: Dictionary = {}


static func sing(out: PackedFloat32Array, rate: int, given: Dictionary) -> void:
	var v := MOUTH.merged(given, true)
	var first := int(v.at * rate)
	var count := mini(int(v.len * rate), out.size() - first)
	var dt := 1.0 / rate
	var rng := RandomNumberGenerator.new()
	rng.seed = v.seed
	var from: Array = VOWELS[v.vowel]
	var to: Array = VOWELS[v.vowel1] if v.vowel1 != "" else from
	var f1: float = v.f1 if v.f1 > 0.0 else v.f0
	var tilt := 1.0 - exp(-TAU * lerpf(350.0, 3200.0, v.push) * dt)
	var a := PackedFloat32Array([0, 0, 0, 0])        # each hollow is a pendulum that the buzz pushes
	var b := PackedFloat32Array([0, 0, 0, 0])
	var turn := PackedFloat32Array([0, 0, 0, 0])
	var back := PackedFloat32Array([0, 0, 0, 0])
	var put := PackedFloat32Array([0, 0, 0, 0])
	var phase := rng.randf()
	var step := 0.0
	var soft := 0.0
	var wobble := 0.0
	var odd := 1.0
	var breath: float = v.breath
	var rough: float = v.rough
	var again := int(float(v.again) * rate)
	var begin := phase
	for i in maxi(count, 0):
		var t := i * dt
		if i % CONTROL == 0:
			var k: float = t / v.len
			var hz: float = f1 + (v.f0 - f1) * exp(-v.bend * t)
			if again > 0:                                    # as much too high as too low, so that the turns come out even
				hz *= 1.0 + (v.vib * sin(TAU * (v.vib_hz * t + begin)) + 0.06 * sin(TAU * (2.0 / v.again * t + begin * 3.0))) * 0.0578
			else:
				wobble = lerpf(wobble, rng.randf_range(-1.0, 1.0), 0.3)
				hz *= pow(2.0, (v.arch * sin(PI * k) + v.vib * sin(TAU * v.vib_hz * t) + wobble * (0.12 + rough * 1.4)) / 12.0)
			step = minf(hz * dt, 0.4)
			for h in 4:
				var ring: float = minf(lerpf(from[h], to[h], smoothstep(0.15, 0.85, k)) * v.size, rate * 0.45)
				var shrink := exp(-PI * RING[h] * (1.0 + rough) * dt)
				turn[h] = 2.0 * shrink * cos(TAU * ring * dt)
				back[h] = shrink * shrink
				put[h] = SHARE[h] * (1.0 - shrink) * 2.2
		if again > 0 and i % again == 0:
			rng.seed = v.seed
		phase += step
		if phase >= 1.0:
			phase -= 1.0
			odd = 1.0 - rough * rng.randf() * 0.9            # a rattling throat never closes twice in the same way
		var s := 2.0 * phase - 1.0
		if phase < step:
			var q := phase / step
			s -= q + q - q * q - 1.0
		elif phase > 1.0 - step:
			var q := (phase - 1.0) / step
			s -= q * q + q + q + 1.0
		soft += (s * odd - soft) * tilt
		var x := soft + (rng.randf() - 0.5) * breath * (1.4 - phase)
		var y := 0.0
		for h in 4:
			var ring := turn[h] * a[h] - back[h] * b[h] + x * put[h]
			b[h] = a[h]
			a[h] = ring
			y += ring if h & 1 == 0 else -ring
		var e: float = v.vol * minf(t / v.attack, 1.0) * minf((v.len - t) / v.release, 1.0)
		out[first + i] += y * e


## Four singers on every fifth key, each a little beside the others. Everything they do comes back after TURN seconds to the sample,
## so the loop has no seam at all.
static func choir(vowel: String) -> SndReal:
	if _choirs.has(vowel):
		return _choirs[vowel]
	var made := SndReal.new()
	made.kind = "held"
	var turn := int(TURN * made.rate)
	for midi in range(40, 85, 5):
		var hz := 440.0 * pow(2.0, (midi - 69) / 12.0)
		var size := 1.0 if midi < 58 else 1.17               # men below, women above
		var note := SndChip.silence(TURN + BEGIN, made.rate)
		for n in SINGERS:
			var own := roundf(hz * pow(2.0, [0.05, -0.06, 0.12, -0.11][n] / 12.0) * TURN) / TURN
			sing(note, made.rate, {"len": TURN + BEGIN + 0.1, "f0": own, "vowel": vowel, "size": size * [1.0, 1.04, 0.97, 0.94][n], "push": 0.3, "breath": 0.12, "attack": 0.12, "release": 0.001,
				"vib": 0.22, "vib_hz": [13, 14, 12, 15][n] / TURN, "again": TURN, "seed": midi * 10 + n})
		var at := made.sound.size() + 64
		var s := note.slice(0, note.size() - 64)
		var loud := 0.0
		for i in range(s.size() - turn, s.size()):
			loud += s[i] * s[i]
		loud = 0.2 / sqrt(loud / turn)
		for i in s.size():
			s[i] *= loud
		var gap := SndChip.silence(0.002, made.rate)
		made.sound += gap + s
		made.notes.append({"midi": float(midi), "layer": 0, "take": 0, "at": at, "len": s.size() - 32, "loop": s.size() - 32 - turn, "lead": 3000, "gain": 1.0})
	_choirs[vowel] = made
	return made
