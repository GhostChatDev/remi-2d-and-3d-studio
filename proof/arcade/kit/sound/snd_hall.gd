class_name SndHall
extends RefCounted
## The air of a room, worked out: 8 echoes that feed each other until nobody can count them. Only the tools use it, for finished tunes; in a
## game the engine makes the air of the effects (SndAir).
##   var wet: Array = SndHall.of(left, right, rate, 2.2)          both sides again, only the answer of the room; after 2.2 s it is 60 dB down
## It runs at half the rate, because a room swallows what lies above 7,000 Hz anyway, and leaves out the lows, or the tune turns to mud.

const LINES: Array[float] = [0.0297, 0.0371, 0.0411, 0.0437, 0.0533, 0.0597, 0.0671, 0.0731]      # s, none a multiple of another
const FIRST: Array = [[0.0113, 0.62, 0.21], [0.0171, 0.25, 0.55], [0.0229, 0.46, 0.33], [0.0307, 0.2, 0.42], [0.0389, 0.3, 0.18]]      # the first walls: s, left, right
const SMEAR: Array[float] = [0.0047, 0.0036, 0.0127, 0.0093]
const WAIT: float = 0.016        # s until the room begins to answer
const LEAVE_OUT: float = 190.0   # Hz: below it the room is silent
const DRIFT: float = 7.0         # samples the walls of every second echo move to and fro, or single tones ring like a bucket


## seconds: time to 60 dB less. size: 1 = a hall, 0.4 = a chamber. dull: Hz above which the tail dies about three times as fast. wrap: for loops.
static func of(left: PackedFloat32Array, right: PackedFloat32Array, rate: int, seconds: float, size: float = 1.0, dull: float = 4200.0, wrap: bool = false) -> Array:
	var half := rate / 2
	var n := left.size() / 2
	var mem: PackedFloat32Array = []
	var from := PackedInt32Array()
	var len_ := PackedInt32Array()
	var at := PackedInt32Array()
	var keep: PackedFloat32Array = []
	for s: float in LINES:
		from.append(mem.size())
		len_.append(int(s * size * half) | 1)
		at.append(0)
		keep.append(pow(10.0, -3.0 * len_[-1] / (seconds * half)))
		mem.resize(mem.size() + len_[-1])
	var turns: Array[float] = []                          # each its own slow time, and a whole number of them in a loop
	for hz: float in [0.31, 0.47, 0.71, 0.89]:
		turns.append(TAU * maxf(1.0, roundf(hz * n / half)) / n)
	var soft := PackedFloat32Array()
	soft.resize(8)
	var smear: Array[PackedFloat32Array] = []
	var smear_at := PackedInt32Array([0, 0, 0, 0])
	for s: float in SMEAR:
		var line: PackedFloat32Array = []
		line.resize(int(s * half) | 1)
		smear.append(line)
	var wait: PackedFloat32Array = []
	wait.resize(1024)
	var out_l: PackedFloat32Array = []
	var out_r: PackedFloat32Array = []
	out_l.resize(n)
	out_r.resize(n)
	var cut := 1.0 - exp(-TAU * LEAVE_OUT / half)
	var damp := 1.0 - exp(-TAU * dull / half)
	var low := 0.0
	var low2 := 0.0
	var delay := int(WAIT * half)
	var taps := PackedInt32Array()
	for f: Array in FIRST:
		taps.append(int(f[0] * lerpf(size, 1.0, 0.4) * half))
	var fresh := 0.34                                     # so that the room at 100 % is about as loud as what goes in
	var drift := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	var before := int(minf(seconds, n / float(half)) * half) if wrap else 0       # a loop hears its own end first
	for step in range(-before, n):
		var i := step if step >= 0 else step + n
		var x := (left[2 * i] + left[2 * i + 1] + right[2 * i] + right[2 * i + 1]) * 0.25
		var side := (left[2 * i] + left[2 * i + 1] - right[2 * i] - right[2 * i + 1]) * 0.25
		low += (x - low) * cut
		x -= low
		low2 += (x - low2) * cut
		x -= low2
		var w := step & 1023
		wait[w] = x
		var y := wait[(w - delay) & 1023]
		for k in 4:                                       # one clap becomes a cloud
			var p := smear_at[k]
			var old := smear[k][p]
			var into := y + old * 0.62
			smear[k][p] = into
			y = old - into * 0.62
			smear_at[k] = p + 1 if p + 1 < smear[k].size() else 0
		var sum := 0.0
		if step & 15 == 0:
			for k in 4:
				drift[k] = DRIFT * (1.0 + sin(turns[k] * step + k))
		for k in 8:
			var got := 0.0
			if k & 1 == 0:
				got = mem[from[k] + at[k]]
			else:                                         # read a little later than the end: a wall that moves
				var late := drift[k >> 1]
				var whole := int(late)
				var p := at[k] + whole
				var q := p + 1
				var size_ := len_[k]
				got = lerpf(mem[from[k] + (p if p < size_ else p - size_)], mem[from[k] + (q if q < size_ else q - size_)], late - whole)
			soft[k] += (got * keep[k] - soft[k]) * damp
			sum += soft[k]
		sum *= 0.25
		for k in 8:
			var p := at[k]
			mem[from[k] + p] = soft[k] - sum + (y if k & 1 == 0 else -y) + (side if k & 2 == 0 else -side) * 0.5
			at[k] = p + 1 if p + 1 < len_[k] else 0
		if step >= 0:
			var l := soft[0] - soft[1] + soft[2] - soft[3] + (soft[4] + soft[5]) * 0.6
			var r := soft[4] - soft[5] + soft[6] - soft[7] + (soft[0] + soft[1]) * 0.6
			for k in 5:
				var e := wait[(w - taps[k]) & 1023]
				l += e * FIRST[k][1]
				r += e * FIRST[k][2]
			out_l[i] = l * fresh
			out_r[i] = r * fresh
	return [_up(out_l, left.size(), wrap), _up(out_r, left.size(), wrap)]


## Back to the full rate, between two samples a straight line.
static func _up(s: PackedFloat32Array, size: int, wrap: bool) -> PackedFloat32Array:
	var out: PackedFloat32Array = []
	out.resize(size)
	var n := s.size()
	for i in n:
		var next := s[i + 1] if i + 1 < n else (s[0] if wrap else 0.0)
		out[2 * i] = s[i]
		out[2 * i + 1] = (s[i] + next) * 0.5
	return out
