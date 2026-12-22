extends SceneTree
## Makes every sound of the game from maths, so there is nothing to license.
## Run from proof/relay-yard:  godot --headless -s sound/make_sounds.gd

const RATE: int = 22050
const PEAK: float = 0.7      # loudest sample, leaves room for mixing

var noise_state: float = 0.0


func _initialize() -> void:
	seed(11)
	_save("step", 0.09, func(t: float) -> float: return _low_noise(0.25) * exp(-t * 55.0))
	_save("jump", 0.22, func(t: float) -> float: return sin(TAU * (190.0 * t + 420.0 * t * t)) * exp(-t * 11.0) * 0.7 + _low_noise(0.5) * exp(-t * 30.0) * 0.4)
	_save("land", 0.16, func(t: float) -> float: return sin(TAU * 85.0 * t) * exp(-t * 28.0) + _low_noise(0.2) * exp(-t * 40.0))
	_save("key", 1.1, func(t: float) -> float: return _bell(t, 659.3) + (_bell(t - 0.11, 987.8) if t > 0.11 else 0.0) + (_bell(t - 0.22, 1318.5) if t > 0.22 else 0.0))
	_save("hit", 0.5, func(t: float) -> float: return signf(sin(TAU * (150.0 * t - 110.0 * t * t))) * exp(-t * 9.0) * 0.5 + _low_noise(0.6) * exp(-t * 14.0))
	_save("blip", 0.05, func(t: float) -> float: return sin(TAU * 230.0 * t) * sin(PI * t / 0.05))
	_save("lamp", 2.4, func(t: float) -> float: return (sin(TAU * 196.0 * t) + sin(TAU * 293.7 * t) * 0.7 + sin(TAU * 392.0 * t) * 0.6 + sin(TAU * 493.9 * t) * 0.4) * sin(PI * minf(t / 2.4, 1.0)))
	# Loops: a whole number of turns, so the end meets the start.
	_save("sweeper", 1.0, func(t: float) -> float: return sin(TAU * 62.0 * t) * 0.6 + sin(TAU * 124.0 * t) * 0.2 * (1.0 + sin(TAU * 9.0 * t)))
	_save("sea", 8.0, func(t: float) -> float: return _low_noise(0.06) * (0.55 + 0.45 * sin(TAU * t / 8.0)) * minf(1.0, minf(t, 8.0 - t) * 4.0))
	_save("music", 24.0, _music)
	quit()


func _low_noise(open: float) -> float:
	noise_state = lerpf(noise_state, randf_range(-1.0, 1.0), open)
	return noise_state


func _bell(t: float, f: float) -> float:
	return (sin(TAU * f * t) + 0.35 * sin(TAU * f * 2.76 * t) * exp(-t * 6.0)) * exp(-t * 4.5) * 0.5


## Four slow chords, six seconds each, with a thin music-box line above: 24 s, then again.
func _music(t: float) -> float:
	var chords: Array = [[110.0, 164.8, 261.6], [87.3, 174.6, 220.0], [130.8, 196.0, 329.6], [98.0, 146.8, 246.9]]
	var tune: Array = [659.3, 523.3, 440.0, 0.0, 523.3, 440.0, 349.2, 0.0, 783.99, 659.3, 523.3, 0.0, 587.3, 493.9, 392.0, 0.0]
	var c := int(t / 6.0) % 4
	var in_chord := fmod(t, 6.0)
	var out := 0.0
	for f: float in chords[c]:
		out += (sin(TAU * f * in_chord) + 0.3 * sin(TAU * f * 2.005 * in_chord)) * 0.22
	out *= sin(PI * in_chord / 6.0)
	var n := int(t / 1.5) % 16
	if tune[n] > 0.0:
		out += _bell(fmod(t, 1.5), tune[n]) * 0.34 * minf(1.0, (1.5 - fmod(t, 1.5)) * 20.0)
	return out


func _save(id: String, seconds: float, wave: Callable) -> void:
	var count := int(seconds * RATE)
	var samples: PackedFloat32Array = []
	samples.resize(count)
	var top := 0.0001
	for i in count:
		samples[i] = wave.call(float(i) / RATE)
		top = maxf(top, absf(samples[i]))
	var bytes: PackedByteArray = []
	bytes.resize(count * 2)
	for i in count:
		bytes.encode_s16(i * 2, int(samples[i] / top * PEAK * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = bytes
	w.save_to_wav("res://sound/%s.wav" % id)
	print("%s: %.2f s" % [id, seconds])
