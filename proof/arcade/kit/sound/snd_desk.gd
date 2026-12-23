class_name SndDesk
extends RefCounted
## The mixing desk of the tools: takes a tune whose voices name real instruments (SndSong) and gives each voice its place between the two
## loudspeakers, its share of the hall, its amplifier. Stereo, RATE samples a second. SndScore uses it; nobody else has to.
##   var both: Array = SndDesk.mix(song, ["o1", "p1"])          left and right of some channels, the end runs into the start
## Fields of a voice line for it, beside sample=, attack=, release= and what SndReal.play knows:
##   pan=-0.4      left -1 .. 1 right             db=-3        louder or softer                     hall=1.5     times the hall of the tune; 0 = dry
##   double=0.8    played twice by two people, so far apart     hp=120 lp=5000   nothing below, nothing above     tone=3    dB more around 3,000 Hz, air=3 above 6,500
##   drive=6       an amplifier that is asked for too much, and its loudspeaker    squash=0.5   presses loud and soft together
##   beater=1      drums: the stick itself, which recordings from further back have lost; a big drum without it is not heard on a phone
##   gate=0.5      the part of a note that sounds   slur=1    notes that touch are one breath     human=0.5    how loosely people play; 0 = a machine

const RATE: int = 32000
const FIELDS: Array[String] = ["pan", "db", "hall", "double", "hp", "lp", "tone", "air", "drive", "squash", "gate", "slur", "human", "sample", "beater"]
const HITS: Dictionary = {       # letter -> dB in the kit, place, share of the hall
	"k": [-1.0, 0.0, 0.25], "s": [2.0, 0.05, 1.0], "c": [-1.5, 0.05, 1.0], "t": [1.0, 0.35, 0.8], "m": [1.0, -0.3, 0.8], "h": [-11.5, 0.3, 0.3], "o": [-10.0, 0.3, 0.4],
	"y": [-6.0, -0.4, 0.9], "d": [-13.0, 0.45, 0.4], "x": [-6.0, -0.2, 0.8], "g": [-3.0, 0.2, 1.0],
}
const BEATER: Dictionary = {     # what beater=1 adds to a blow: the click of the stick, and the wires under a snare
	"k": [{"wave": "noise", "f0": 24000.0, "len": 0.02, "attack": 0.0003, "decay": 190.0, "lp": 6000.0, "hp": 1500.0, "vol": 0.6},
		{"wave": "sine", "f0": 3400.0, "f1": 180.0, "bend": 190.0, "len": 0.04, "attack": 0.0003, "decay": 75.0, "vol": 0.5},
		{"wave": "sine", "f0": 120.0, "f1": 50.0, "bend": 26.0, "len": 0.2, "attack": 0.002, "decay": 14.0, "vol": 0.65}],
	"s": [{"wave": "noise", "f0": 24000.0, "len": 0.2, "attack": 0.0005, "decay": 21.0, "lp": 9500.0, "hp": 2300.0, "vol": 0.6},
		{"wave": "sine", "f0": 1900.0, "f1": 330.0, "bend": 120.0, "len": 0.06, "attack": 0.0004, "decay": 50.0, "vol": 0.6}],
	"t": [{"wave": "noise", "f0": 22000.0, "len": 0.03, "attack": 0.0004, "decay": 130.0, "lp": 4500.0, "hp": 900.0, "vol": 0.45},
		{"wave": "sine", "f0": 1500.0, "f1": 150.0, "bend": 110.0, "len": 0.05, "attack": 0.0004, "decay": 55.0, "vol": 0.4}],
	"m": [{"wave": "noise", "f0": 22000.0, "len": 0.03, "attack": 0.0004, "decay": 140.0, "lp": 5200.0, "hp": 1100.0, "vol": 0.42},
		{"wave": "sine", "f0": 1900.0, "f1": 220.0, "bend": 120.0, "len": 0.05, "attack": 0.0004, "decay": 60.0, "vol": 0.38}],
}
const EARLY: float = 0.012       # s people are beside the beat, at most
const UNEVEN: float = 1.3        # dB they are beside the loudness that is written
const LEAN: Array[float] = [0.9, -0.5, 0.4, -0.5]       # dB the beats of a bar lean on; what lies between them gets one less


static func mix(song: SndSong, channels: Array, only: String = "") -> Array:
	var left := SndChip.silence(song.seconds(only), RATE)
	var right := left.duplicate()
	var hall_l := left.duplicate()
	var hall_r := left.duplicate()
	for id: String in _voices(song, channels, only):
		var v: Dictionary = song.voices[id]
		var twice: float = v.get("double", 0.0)
		for take in 2 if twice > 0.0 else 1:
			var place := clampf(v.get("pan", 0.0) + (0.0 if twice <= 0.0 else -twice if take == 0 else twice), -1.0, 1.0)
			for strip: Array in _play(song, channels, id, take, only):
				var s: PackedFloat32Array = _shape(strip[0], v, only == "")
				var pan := clampf(place + strip[1], -1.0, 1.0)
				var gain := db_to_linear(v.get("db", 0.0)) * (0.72 if twice > 0.0 else 1.0)
				var l := gain * cos((pan + 1.0) * PI * 0.25)
				var r := gain * sin((pan + 1.0) * PI * 0.25)
				var wet: float = v.get("hall", 1.0) * strip[2] * song.hall_gain
				for i in s.size():
					var x := s[i]
					left[i] += x * l
					right[i] += x * r
					hall_l[i] += x * l * wet
					hall_r[i] += x * r * wet
	if song.hall_gain > 0.0:
		var air := SndHall.of(hall_l, hall_r, RATE, song.hall_seconds, clampf(song.hall_seconds / 2.0, 0.5, 1.6), 4200.0, only == "")
		for i in left.size():
			left[i] += air[0][i]
			right[i] += air[1][i]
	if song.wide != 1.0:
		_widen(left, right, song.wide)
	return [left, right]


## What the two sides have not in common gets more; the lows stay in the middle. Added up, both sides are what they were.
static func _widen(left: PackedFloat32Array, right: PackedFloat32Array, wide: float) -> void:
	var side := left.duplicate()
	for i in side.size():
		side[i] = (left[i] - right[i]) * 0.5
	filter(side, "low cut", 160.0)
	for i in side.size():
		left[i] += side[i] * (wide - 1.0)
		right[i] -= side[i] * (wide - 1.0)


## One note of a voice, one channel, with the hall it stands in: for what the blows of a fighter play.
static func one(song: SndSong, id: String, midi: int, seconds: float) -> PackedFloat32Array:
	var v: Dictionary = song.voices[id]
	var s := SndChip.silence(seconds, RATE)
	SndReal.open(v.sample).play(s, 0.004, midi, seconds * 0.4, 0.9, 0.7, v.merged({"attack": 0.003, "gain": 1.0}, true))
	s = _shape(s, v, false)
	var air := SndHall.of(s, s, RATE, minf(song.hall_seconds, seconds * 1.2))
	for i in s.size():
		s[i] = (s[i] + air[0][i] * song.hall_gain * v.get("hall", 1.0)) * minf((s.size() - i) / (0.4 * RATE), 1.0)
	return s


static func _voices(song: SndSong, channels: Array, only: String) -> Array:
	var used := {}
	for n in song.notes("", only):
		if n.channel in channels:
			used[n.voice] = true
	return used.keys()


## All notes of one voice -> [[samples, place, share of the hall], ...]; a drum kit gives one for each place.
static func _play(song: SndSong, channels: Array, id: String, take: int, only: String) -> Array:
	var v: Dictionary = song.voices[id]
	var real := SndReal.open(v.get("sample", ""))
	var size := int(song.seconds(only) * RATE)
	var strips := {}
	var turns := {}
	var ends := {}
	var human: float = v.get("human", 1.0)
	var beat := 60.0 / song.bpm
	for n in song.notes("", only):
		if n.voice != id or not n.channel in channels:
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([n.channel, roundi(n.t * 1000.0), take])
		var on: float = n.t / beat
		var lean: float = LEAN[int(on + 0.01) % 4] if absf(on - roundf(on)) < 0.02 else -1.0
		var loud: float = db_to_linear((lean + rng.randf_range(-UNEVEN, UNEVEN) * 0.5) * human)
		var at: float = n.t + rng.randf_range(-EARLY, EARLY) * human * (0.35 if n.drum != "" else 1.0) + take * 0.009
		if n.drum != "":
			var hit: Array = HITS.get(n.drum, [-3.0, 0.0, 0.6])
			var key: String = "%.2f %.2f" % [hit[1], hit[2]]
			if not strips.has(key):
				strips[key] = [SndChip.silence(float(size) / RATE, RATE), hit[1], hit[2]]
			turns[n.drum] = turns.get(n.drum, take) + 1
			_drum(strips[key][0], real, n, maxf(at, 0.0), loud * db_to_linear(hit[0]), turns[n.drum], only == "", rng, v.get("beater", 0.0))
			continue
		if not strips.has("one"):
			strips["one"] = [SndChip.silence(float(size) / RATE, RATE), 0.0, 1.0]
		var how := v.duplicate()
		how.wrap = only == ""
		how.slur = v.get("slur", 0.0) if absf(ends.get(n.channel, -9.0) - n.t) < 0.01 else 0.0
		ends[n.channel] = n.t + n.s
		var sung: float = n.s * v.get("gate", SndSong.GATE if v.get("slur", 0.0) == 0.0 else 1.0)
		var tones: Array = [0] if n.chord.is_empty() else n.chord
		for k: int in tones.size():
			turns[n.midi + tones[k]] = turns.get(n.midi + tones[k], take) + 1
			how.turn = turns[n.midi + tones[k]]
			var share: float = 0.32 * loud / sqrt(tones.size()) * v.get("vol", 1.0)
			if real != null:
				var midi: float = n.midi + tones[k] + rng.randf_range(-0.04, 0.04) * human
				real.play(strips.one[0], at + k * 0.006 * human, midi, sung, n.vol, n.vol1, how.merged({"gain": share * 5.0}, true))
			else:
				var code := v.merged({"at": fposmod(at, float(size) / RATE), "len": sung + v.get("ring", 0.0), "vol": share * n.vol, "f0": 440.0 * pow(2.0, (n.midi + tones[k] - 69) / 12.0), "arp": []}, true)
				SndTone.voice(strips.one[0], RATE, code, only == "")
	return strips.values()


static func _drum(out: PackedFloat32Array, real: SndReal, n: Dictionary, at: float, loud: float, turn: int, wrap: bool, rng: RandomNumberGenerator, beater: float = 0.0) -> void:
	if real != null and not real.takes(0.0, 0, n.drum).is_empty():
		var early: float = real.takes(0.0, 0, n.drum)[turn % real.takes(0.0, 0, n.drum).size()].lead / float(real.rate)
		if early > 0.0:
			at += n.s - early                             # a cymbal that swells: it is there at the end of its note
		real.play(out, at, 0.0, 9.0, n.vol, n.vol, {"hit": n.drum, "turn": turn, "gain": loud * 1.6, "pitch": rng.randf_range(-0.12, 0.12), "wrap": wrap})
		for stick: Dictionary in BEATER.get(n.drum, []) if beater > 0.0 else []:
			SndTone.voice(out, RATE, stick.merged({"at": at, "vol": stick.vol * beater * loud * n.vol * lerpf(0.6, 1.1, n.vol), "seed": rng.randi_range(1, 32767)}, true), wrap)
		return
	for v: Dictionary in SndSong.DRUMS.get(n.drum, []):
		SndTone.voice(out, RATE, v.merged({"at": at + v.get("at", 0.0), "vol": v.get("vol", 1.0) * n.vol * loud * 0.5}, true), wrap)


## What the desk does to one voice: filters, amplifier, press.
static func _shape(s: PackedFloat32Array, v: Dictionary, wrap: bool) -> PackedFloat32Array:
	if v.get("hp", 0.0) > 0.0:
		filter(s, "low cut", v.hp)
	if v.get("drive", 0.0) > 0.0:
		_amplifier(s, v.drive)
	if v.get("tone", 0.0) != 0.0:
		filter(s, "bell", 3000.0, 0.8, v.tone)
	if v.get("air", 0.0) != 0.0:
		filter(s, "high shelf", 6500.0, 0.7, v.air)
	if v.get("lp", 0.0) > 0.0:
		filter(s, "high cut", v.lp)
	if v.get("squash", 0.0) > 0.0:
		_press(s, v.squash, wrap)
	return s


## Two poles, in place. kinds: "low cut", "high cut", "bell" (db more or less around hz), "low shelf", "high shelf".
static func filter(s: PackedFloat32Array, kind: String, hz: float, q: float = 0.707, db: float = 0.0, rate: int = RATE) -> void:
	var w := TAU * hz / rate
	var c := cos(w)
	var alpha := sin(w) / (2.0 * q)
	var a := pow(10.0, db / 40.0)
	var root := 2.0 * sqrt(a) * alpha
	var f: Array[float]
	match kind:
		"low cut": f = [(1 + c) / 2, -(1 + c), (1 + c) / 2, 1 + alpha, -2 * c, 1 - alpha]
		"high cut": f = [(1 - c) / 2, 1 - c, (1 - c) / 2, 1 + alpha, -2 * c, 1 - alpha]
		"bell": f = [1 + alpha * a, -2 * c, 1 - alpha * a, 1 + alpha / a, -2 * c, 1 - alpha / a]
		"low shelf": f = [a * ((a + 1) - (a - 1) * c + root), 2 * a * ((a - 1) - (a + 1) * c), a * ((a + 1) - (a - 1) * c - root), (a + 1) + (a - 1) * c + root, -2 * ((a - 1) + (a + 1) * c), (a + 1) + (a - 1) * c - root]
		_: f = [a * ((a + 1) + (a - 1) * c + root), -2 * a * ((a - 1) + (a + 1) * c), a * ((a + 1) + (a - 1) * c - root), (a + 1) - (a - 1) * c + root, 2 * ((a - 1) - (a + 1) * c), (a + 1) - (a - 1) * c - root]
	var b0 := f[0] / f[3]
	var b1 := f[1] / f[3]
	var b2 := f[2] / f[3]
	var a1 := f[4] / f[3]
	var a2 := f[5] / f[3]
	var z1 := 0.0
	var z2 := 0.0
	for i in s.size():
		var x := s[i]
		var y := b0 * x + z1
		z1 = b1 * x - a1 * y + z2
		z2 = b2 * x - a2 * y
		s[i] = y


## A tube that is asked for too much, twice, and the paper of a loudspeaker behind it. Between two samples the curve is worked out as a whole
## (its area), or the new high tones fold down into a whistle.
static func _amplifier(s: PackedFloat32Array, drive: float) -> void:
	filter(s, "low cut", 130.0)
	filter(s, "bell", 850.0, 0.7, 5.0)
	for stage in 2:
		var gain := drive * 4.0 if stage == 0 else 1.0 + drive * 0.25
		var lean := 0.18 if stage == 0 else 0.0                       # not the same above and below: warmer
		var before := lean
		var area := log(cosh(before))
		var base := tanh(lean)
		for i in s.size():
			var x := s[i] * gain + lean
			var own := absf(x) - 0.693147 + log(1.0 + exp(-2.0 * absf(x)))
			var d := x - before
			s[i] = ((own - area) / d if absf(d) > 0.0001 else tanh((x + before) * 0.5)) - base
			before = x
			area = own
		filter(s, "low cut", 70.0 if stage == 0 else 85.0)
	filter(s, "bell", 120.0, 1.1, 3.0)
	filter(s, "bell", 420.0, 0.9, -3.5)
	filter(s, "bell", 2600.0, 1.2, 4.0)
	filter(s, "high cut", 4600.0, 0.9)
	filter(s, "high cut", 5600.0, 0.6)
	for i in s.size():
		s[i] *= 0.3


## Turns down what is loud, slowly enough that a blow still comes through, and gives the loudness back.
static func _press(s: PackedFloat32Array, much: float, wrap: bool) -> void:
	var sum := 0.0
	for x in s:
		sum += x * x
	var usual := maxf(sqrt(sum / s.size()), 0.0001)
	var level := usual
	var up := 1.0 - exp(-1.0 / (0.012 * RATE))
	var down := 1.0 - exp(-1.0 / (0.14 * RATE))
	for i in range(-RATE if wrap else 0, s.size()):
		var x := s[i]
		var a := absf(x) * 1.25
		level += (a - level) * (up if a > level else down)
		if i >= 0 and level > usual:
			s[i] = x * pow(usual / level, much)
