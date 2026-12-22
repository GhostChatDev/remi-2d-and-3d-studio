class_name ArnAir
extends AudioStreamPlayer
## The sound of a place under the music: rain on a roof, a furnace, the tide. Noise made by code once and looped.

const RATE: int = 22050
const SECONDS: float = 4.0
static var _made: Dictionary = {}


static func make(place: String) -> ArnAir:
	var a := ArnAir.new()
	if not _made.has(place):
		_made[place] = _noise(place)
	a.stream = _made[place]
	a.bus = &"Sfx"
	a.volume_db = {"garden": -21.0, "foundry": -16.0}.get(place, -19.0)
	a.autoplay = true
	return a


static func _noise(place: String) -> AudioStreamWAV:
	var count: int = int(RATE * SECONDS)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var out := PackedFloat32Array()
	out.resize(count)
	var low: float = 0.0
	var deep: float = 0.0
	var drop: float = 0.0
	for i in count:
		var n: float = rng.randf_range(-1.0, 1.0)
		var u: float = float(i) / count
		match place:
			"garden":                                  # hiss without its bottom, single drops on top
				low += (n - low) * 0.22
				if rng.randf() < 0.0011:
					drop = rng.randf_range(0.3, 0.9)
				drop *= 0.992
				out[i] = (n - low) * 0.22 + drop * sin(i * 0.42) * 0.25
			"foundry":                                 # a rumble that breathes
				low += (n - low) * 0.035
				deep += (low - deep) * 0.05
				out[i] = deep * (1.6 + 0.5 * sin(u * TAU * 3.0)) + low * 0.25
			_:                                         # two waves come in and run out
				var wave: float = pow(0.5 + 0.5 * sin(u * TAU * 2.0 - 1.0), 2.0)
				low += (n - low) * (0.06 + 0.22 * wave)
				out[i] = low * (0.10 + 0.85 * wave)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var seam: int = RATE / 8
	for i in count:
		var v: float = out[i]
		if i < seam:                                   # the end runs into the beginning
			v = v * i / seam + out[count - seam + i] * (1.0 - float(i) / seam)
		bytes.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = bytes
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = count - seam
	return w
