extends TestKit
## The hall in which a tune is baked: it dies when it says, it grows out of nothing, and it does not whistle.

const RATE: int = 32000


func run() -> void:
	_dies()
	_whistles()


## 60 dB less after the seconds that were asked for, measured from 5 to 35 dB down as in a real hall.
func _dies() -> void:
	for want: float in [0.8, 2.2]:
		var clap := SndChip.silence(want * 1.6, RATE)
		SndChip.voice(clap, RATE, {"wave": "noise", "f0": 20000.0, "len": 0.02, "attack": 0.001, "decay": 200.0, "lp": 1400.0, "hp": 350.0})
		var wet: PackedFloat32Array = SndHall.of(clap, clap, RATE, want, clampf(want / 2.0, 0.5, 1.6))[0]
		var left := 0.0
		var sums: PackedFloat32Array = []
		sums.resize(wet.size() / 320)
		for i in range(sums.size() - 1, -1, -1):
			for k in 320:
				left += wet[i * 320 + k] * wet[i * 320 + k]
			sums[i] = left
		var at := [0, 0]
		for i in sums.size():
			var db := 5.0 * log(sums[i] / sums[0]) / log(10.0) * 2.0
			at = [i if db > -5.0 else at[0], i if db > -35.0 else at[1]]
		near((at[1] - at[0]) * 0.01 * 2.0, want, want * 0.2, "a hall of %.1f s is silent after that time" % want)


## A hall made of too few echoes rings like a pipe: no tone may stand far above its neighbours.
func _whistles() -> void:
	var clap := SndChip.silence(2.5, RATE)
	clap[50] = 1.0
	var both := SndHall.of(clap, clap, RATE, 2.0)
	var energy := SndChip.spectrum((both[0] as PackedFloat32Array).slice(6000), 15)
	var worst := 0.0
	for i in range(300, 4000, 40):
		var sum := 0.0
		var top := 0.0
		for k in 40:
			sum += energy[i + k]
			top = maxf(top, energy[i + k])
		worst = maxf(worst, top * 40.0 / sum)
	check(worst < 14.0, "no tone of the hall stands out: at most %.1f times its neighbours" % worst)
	var apart := 0.0
	var all := 0.0
	for i in range(6000, both[0].size()):
		apart += absf(both[0][i] - both[1][i])
		all += absf(both[0][i])
	check(apart > all * 0.8, "left and right hear another hall: it is wide")
