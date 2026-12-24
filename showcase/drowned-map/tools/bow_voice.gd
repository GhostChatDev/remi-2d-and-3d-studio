class_name MapBow
extends RefCounted
## The fiddle of the tunes, without the false tones. A saw drawn straight from its phase has overtones without end; those above half the
## sample rate come back folded, as tones that belong to no note and slide against the vibrato: heard as a burble under the fiddle.
## Here the saw is a sum of the overtones that fit. Phase, vibrato, filter and envelope are those of SndChip.voice, sample by sample: same notes, same fiddle.
##   MapBow.voice(out, rate, {"wave": "saw", "f0": 440.0, "len": 1.0, ...}, true)      any other wave goes on to SndTone

const SIZE: int = 2048                      # samples of one turn
const ROOM: float = 0.94                    # overtones end here, as a part of half the rate; the vibrato needs the rest
const CLEAN: Array[String] = ["duty1", "f1", "drive", "hp", "lp1"]          # fields a fiddle has no use for: with them the kit's own voice sounds

static var _turns: Dictionary = {}          # number of overtones -> one turn


static func voice(out: PackedFloat32Array, rate: int, given: Dictionary, wrap: bool = false) -> void:
	if given.get("wave", "") != "saw" or CLEAN.any(func(field: String) -> bool: return given.has(field)):
		SndTone.voice(out, rate, given, wrap)
		return
	var v := SndChip.VOICE.merged(given, true)
	var first := int(v.at * rate)
	var count := int(v.len * rate) if wrap else mini(int(v.len * rate), out.size() - first)
	var turn := _turn(clampi(int(ROOM * 0.5 * rate / v.f0), 1, SIZE / 4))
	var size := out.size()
	var dt := 1.0 / rate
	var attack := maxf(v.attack, dt)
	var release := maxf(v.release, dt)
	var sustain: float = v.sustain if v.decay > 0.0 else 1.0
	var body := 1.0 - sustain
	var fall := exp(-float(v.decay) * dt)
	var soft := 1.0 - exp(-TAU * float(v.lp) * dt) if v.lp > 0.0 else 1.0
	var phase := 0.0
	var step := 0.0
	var low := 0.0
	var low2 := 0.0
	for i in count:
		var t := i * dt
		if i % SndChip.CONTROL == 0:
			var f: float = v.f0
			if v.vib > 0.0 and t > v.vib_wait:
				f *= pow(2.0, sin(TAU * v.vib_hz * (t - v.vib_wait)) * v.vib * minf(1.0, (t - v.vib_wait) * 6.0) / 12.0)
			step = minf(f * dt, 0.45)
		var at := phase * SIZE
		var k := int(at)
		var s := lerpf(turn[k], turn[k + 1], at - k)
		phase = fmod(phase + step, 1.0)
		low += (s - low) * soft
		low2 += (low - low2) * soft
		var e: float = (sustain + body) * v.vol * minf(t / attack, 1.0) * minf((count - i) * dt / release, 1.0)
		body *= fall
		out[(first + i) % size if wrap else first + i] += low2 * e


## One turn of a saw that climbs from -1 to 1, made of its first `overtones`; one sample more than SIZE, so that the end meets the start.
static func _turn(overtones: int) -> PackedFloat32Array:
	if not _turns.has(overtones):
		var one: PackedFloat32Array = []
		one.resize(SIZE + 1)
		for n in range(1, overtones + 1):
			for i in SIZE + 1:
				one[i] -= sin(TAU * n * i / SIZE) / n * 2.0 / PI
		_turns[overtones] = one
	return _turns[overtones]
