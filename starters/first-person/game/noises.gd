class_name GameNoises
extends RefCounted
## The sounds that only this game has, made when it starts: shots, a magazine, the beep of the charge, the great noise. Each is a line of numbers.

const RATE: int = 22050
## seconds, how deep the thump is (hertz) and how loud, how sharp the crack, how long the echo of the street.
const SHOTS: Dictionary = {"wren": [0.34, 150.0, 0.7, 0.9, 0.10], "hornet": [0.24, 175.0, 0.5, 0.8, 0.07], "bramble": [0.62, 82.0, 1.0, 0.8, 0.20], "kestrel": [0.46, 112.0, 0.9, 1.0, 0.15], "heron": [0.95, 70.0, 1.0, 1.0, 0.32]}


static func make() -> void:
	for g: String in SHOTS:
		var s: Array = SHOTS[g]
		SndBox.add("shot_" + g, _wave(s[0], func(t: float, dice: Callable) -> float:
			var crack: float = dice.call() * exp(-t * 95.0) * s[3]
			var thump: float = sin(TAU * s[1] * (t + 0.004 * exp(-t * 60.0) * 6.0) * exp(-t * 3.0)) * exp(-t * 17.0) * s[2]
			var street: float = dice.call() * exp(-t / s[4]) * 0.20 * (1.0 - exp(-t * 60.0))
			return crack + thump + street))
	var click := func(at: float, high: float, t: float, dice: Callable) -> float: return 0.0 if t < at else (sin(TAU * high * (t - at)) * 0.5 + dice.call() * 0.5) * exp(-(t - at) * 90.0)
	SndBox.add("load", _wave(0.5, func(t: float, dice: Callable) -> float: return 0.5 * (click.call(0.0, 900.0, t, dice) + click.call(0.32, 620.0, t, dice))))
	SndBox.add("loaded", _wave(0.3, func(t: float, dice: Callable) -> float: return 0.6 * (click.call(0.0, 700.0, t, dice) + click.call(0.12, 1300.0, t, dice))))
	SndBox.add("empty", _wave(0.1, func(t: float, dice: Callable) -> float: return 0.5 * click.call(0.0, 1700.0, t, dice)))
	SndBox.add("equip", _wave(0.2, func(t: float, dice: Callable) -> float: return 0.4 * (click.call(0.0, 420.0, t, dice) + click.call(0.09, 980.0, t, dice))))
	SndBox.add("beep", _wave(0.12, func(t: float, _dice: Callable) -> float: return 0.35 * sin(TAU * 1960.0 * t) * smoothstep(0.0, 0.004, t) * smoothstep(0.12, 0.09, t)))
	SndBox.add("down", _wave(0.4, func(t: float, dice: Callable) -> float: return 0.6 * sin(TAU * 64.0 * t) * exp(-t * 11.0) + 0.15 * dice.call() * exp(-t * 20.0)))
	SndBox.add("mark", _wave(0.07, func(t: float, dice: Callable) -> float: return 0.4 * sin(TAU * 1250.0 * t) * exp(-t * 60.0) + 0.1 * dice.call() * exp(-t * 90.0)))
	SndBox.add("mark_head", _wave(0.20, func(t: float, _dice: Callable) -> float: return 0.45 * (sin(TAU * 2350.0 * t) + 0.5 * sin(TAU * 3700.0 * t)) * exp(-t * 26.0)))
	SndBox.add("blast", _wave(2.2, func(t: float, dice: Callable) -> float: return clampf(1.4 * sin(TAU * 46.0 * t * exp(-t * 0.5)) * exp(-t * 2.4) + dice.call() * exp(-t * 3.2) * 0.9, -1.0, 1.0)))


static func _wave(long: float, at: Callable) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var was := [0.0]
	var dice := func() -> float:                                      # noise with the highest hiss taken away
		was[0] = lerpf(was[0], rng.randf_range(-1.0, 1.0), 0.62)
		return was[0] * 1.5
	var data := PackedByteArray()
	var n := int(long * RATE)
	data.resize(n * 2)
	for i in n:
		data.encode_s16(i * 2, int(clampf(at.call(float(i) / RATE, dice) * smoothstep(n, n * 0.85, i), -1.0, 1.0) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w
