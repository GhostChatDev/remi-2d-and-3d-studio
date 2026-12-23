extends TestKit
## Real instruments: every note in tune, held notes without a click where they go round, a loud note another recording than a soft one; and
## the throat by maths that sings the choir. The shelf item "band" is looked for in the studio; a kit that stands alone tests the rest.

const HOME: String = "res://art/shelf/band/"
const RATE: int = 32000
const KEYS: Array = [["violins", 57], ["violins", 70], ["violins", 81], ["violas", 53], ["celli", 38], ["celli", 62], ["basses", 33], ["horns", 55], ["trombones", 48], ["trumpets", 72], ["oboe", 77], ["guitar", 52], ["bass", 33]]


func run() -> void:
	_mouth()
	if SndReal.find(HOME + "violins") == "":
		print("NOT CHECKED: the recordings, because the shelf item band is not here")
		return
	_tune()
	_round()
	_strength()


func _tune() -> void:
	var off: Array[String] = []
	for k: Array in KEYS:
		var s := SndChip.silence(4.0, RATE)
		SndReal.open(HOME + k[0]).play(s, 0.05, k[1], 3.9, 0.8, 0.8)
		var cents := 0.0                                  # people do not stand still: the middle of the first two seconds and the next two
		for from: int in [8000, 62000]:
			cents += 50.0 * (SndEar.pitch(s.slice(from), RATE, k[1]) - k[1])
		if absf(cents) > 5.0:
			off.append("%s %d: %.1f cents" % [k[0], k[1], cents])
	check(off.is_empty(), "%d keys of %d instruments are in tune to 5 cents %s" % [KEYS.size(), SndReal._open.size(), off])


## A note much longer than its recording: no step in the wave, no hole and no jump in loudness where it goes round.
func _round() -> void:
	for id: String in ["violins", "celli", "horns", "oboe"]:
		var real := SndReal.open(HOME + id)
		var midi: float = real.notes[4].midi
		var s := SndChip.silence(9.0, real.rate)
		real.play(s, 0.0, midi, 8.9, 1.0, 1.0)
		var one: Dictionary = real.takes(midi, real.layers - 1)[0]
		var seam: int = one.len - maxi(one.lead - int(SndReal.EARLY * real.rate), 0)
		var usual := _bend(s, 40000, 60000)
		check(_bend(s, seam - 400, seam + 400) < usual * 1.25, "%s: no click where the loop goes round (%.4f, inside the note up to %.4f)" % [id, _bend(s, seam - 400, seam + 400), usual])
		var low := 99.0
		var high := 0.0
		for i in range(20, 85):
			var loud := _rms(s, i * 3200, i * 3200 + 3200)
			low = minf(low, loud)
			high = maxf(high, loud)
		check(linear_to_db(high / low) < 6.0, "%s: held for 9 s it stays as loud as it is, within %.1f dB" % [id, linear_to_db(high / low)])


func _strength() -> void:
	var real := SndReal.open(HOME + "violins")
	var soft := SndChip.silence(2.0, real.rate)
	var loud := soft.duplicate()
	real.play(soft, 0.0, 69, 1.9, 0.25, 0.25)
	real.play(loud, 0.0, 69, 1.9, 1.0, 1.0)
	var share := [soft, loud].map(func(s: PackedFloat32Array) -> float: return SndChip.band_share(s.slice(20000), real.rate, 2000.0, 8000.0))
	check(share[1] > share[0] * 1.3, "a loud note is another recording, brighter, not a soft one turned up: %.3f and %.3f above 2,000 Hz" % share)
	var grown := SndChip.silence(3.0, real.rate)
	real.play(grown, 0.0, 69, 2.9, 0.2, 1.0)
	check(_rms(grown, 80000, 90000) > _rms(grown, 16000, 26000) * 2.0, "v3~15 swells")
	var kick := SndReal.open(HOME + "kit").takes(0.0, 1, "k")
	check(kick.size() >= 3 and kick[0].at != kick[1].at, "a drum has %d recordings of the same blow" % kick.size())


func _mouth() -> void:
	var share := {}
	for vowel: String in ["i", "a", "u"]:
		var s := SndChip.silence(0.6, 16000)
		SndMouth.sing(s, 16000, {"len": 0.6, "f0": 120.0, "vowel": vowel})
		share[vowel] = SndChip.band_share(s, 16000, 550.0, 1400.0)
	check(share.a > 0.4 and share.i < share.a * 0.4 and share.u < share.a, "the vowels ring at different places: %s" % share)
	var choir := SndMouth.choir("a")
	var n: Dictionary = choir.notes[4]
	var off := 0.0
	for i in 2000:
		off = maxf(off, absf(choir.sound[n.at + n.loop - 2000 + i] - choir.sound[n.at + n.len - 2000 + i]))
	check(off < 0.02, "the choir comes back to the sample, so its loop has no seam: %.4f" % off)


## How sharply the wave bends at most: a click is a corner.
func _bend(s: PackedFloat32Array, from: int, to: int) -> float:
	var top := 0.0
	for i in range(from, to):
		top = maxf(top, absf(s[i - 1] - 2.0 * s[i] + s[i + 1]))
	return top


func _rms(s: PackedFloat32Array, from: int, to: int) -> float:
	var sum := 0.0
	for i in range(from, mini(to, s.size())):
		sum += s[i] * s[i]
	return sqrt(sum / maxi(mini(to, s.size()) - from, 1))
