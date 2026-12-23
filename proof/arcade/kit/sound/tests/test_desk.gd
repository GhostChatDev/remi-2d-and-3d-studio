extends TestKit
## The desk that lays a tune of real instruments together: filters, places left and right, blows that differ,
## and a tune that still plays when the recordings are not there.


func run() -> void:
	_filter()
	_text()
	_without()
	if SndReal.find("res://art/shelf/band/violins") == "":
		print("NOT CHECKED: the recordings, because the shelf item band is not here")
		return
	_desk()


func _text() -> void:
	var song := SndSong.parse("title T\nbpm 120\nchannels vln dr*\nA vln l4 v4~12 | c d v8 e ) f! |\nA dr l4 | k s x g |\nplay A")
	var n := song.notes("vln")
	check(song.problems.is_empty(), "channels of one's own, swells, ) and !: %s" % [song.problems])
	near(n[0].vol, 4.0 / 15.0, 0.01, "v4~12 begins at 4")
	near(n[1].vol1, 12.0 / 15.0, 0.01, "and ends at 12")
	near(n[3].vol / n[2].vol, 9.0 / 8.0 * 1.35, 0.01, ") is one louder, ! leans on one note")
	check(song.notes("dr").map(func(x: Dictionary) -> String: return x.drum) == ["k", "s", "x", "g"], "a channel with a star takes drums")


func _filter() -> void:
	var s := SndChip.silence(0.5, SndDesk.RATE)
	SndChip.voice(s, SndDesk.RATE, {"wave": "sine", "f0": 100.0, "len": 0.5})
	SndChip.voice(s, SndDesk.RATE, {"wave": "sine", "f0": 2000.0, "len": 0.5})
	SndDesk.filter(s, "low cut", 600.0)
	check(SndChip.band_share(s, SndDesk.RATE, 20.0, 300.0) < 0.01, "a filter takes the lows away")


## A tune whose recordings are not there plays on with voices by code, and says so.
func _without() -> void:
	var song := SndSong.parse("title T\nbpm 120\nhall 0.2 1\nvoice strings sample=res://nowhere/violins attack=0.05\nvoice odd sample=res://nowhere/kazoo\nA p1 @strings o5 l4 | c e g > c |\nA p2 @odd o4 l4 | c e g c |\nplay A")
	check(song.problems.is_empty() and song.missing == ["res://nowhere/violins", "res://nowhere/kazoo"], "what is missing is named, and is no mistake of the tune: %s" % [song.missing])
	var both := SndDesk.mix(song, ["p1", "p2"])
	check(_rms(both[0], 0, 60000) > 0.01, "and it sounds without it: %.3f" % _rms(both[0], 0, 60000))
	near(SndEar.pitch(both[0].slice(0, 15000), SndDesk.RATE, 72.0), 72.0, 0.12, "at the same pitch")


func _desk() -> void:
	var text := "title T\nbpm 120\nhall 0.3 1.5\nchannels a b*\nvoice strings sample=res://art/shelf/band/violins pan=-0.6 double=0.2\nvoice kit sample=res://art/shelf/band/kit\nA a @strings o5 l2 | c e | g1 |\nA b @kit l4 | k s k s | k s k s |\nplay A"
	var song := SndSong.parse(text)
	check(song.problems.is_empty() and song.missing.is_empty() and song.real, "a tune may name real instruments: %s" % [song.problems])
	var both := SndDesk.mix(song, ["a"])
	check(_rms(both[0], 0, 99999) > _rms(both[1], 0, 99999) * 1.25, "pan=-0.6 stands on the left")
	check(both[0].size() == int(4.0 * SndDesk.RATE) and _rms(both[0], 0, 600) > 0.001, "the hall of the last note is still heard at the beginning: a loop without a hole")
	var hits := SndDesk.mix(song, ["b"])
	var one: PackedFloat32Array = hits[0].slice(0, 6000)
	var two: PackedFloat32Array = hits[0].slice(32000, 38000)
	var apart := 0.0
	for i in 6000:
		apart += absf(one[i] - two[i])
	check(apart / 6000.0 > 0.004, "two blows on the same drum are not the same samples")
	var soft: PackedFloat32Array = hits[0].slice(0, 12000)
	var hard: PackedFloat32Array = SndDesk.mix(SndSong.parse(text.replace("band/kit", "band/kit beater=1")), ["b"])[0].slice(0, 12000)
	var click := func(s: PackedFloat32Array) -> float: return SndChip.band_share(s, SndDesk.RATE, 1500.0, 7000.0)
	check(click.call(soft) < 0.001 and click.call(hard) > 0.006 and click.call(hard) < 0.1, "beater=1: the big drum is heard through guitars and on a phone: %.4f -> %.4f of it between 1,500 and 7,000 Hz" % [click.call(soft), click.call(hard)])
	var wide := SndDesk.mix(SndSong.parse(text.replace("bpm 120", "bpm 120\nwide 1.8")), ["a"])
	var sides := func(two: Array, sign: float) -> PackedFloat32Array:
		var s: PackedFloat32Array = two[0].duplicate()
		for i in s.size():
			s[i] += two[1][i] * sign
		return s
	near(_rms(sides.call(wide, -1.0), 0, 99999) / _rms(sides.call(both, -1.0), 0, 99999), 1.8, 0.1, "wide 1.8: that much more between the two sides")
	near(_rms(sides.call(wide, 1.0), 0, 99999) / _rms(sides.call(both, 1.0), 0, 99999), 1.0, 0.001, "and through one loudspeaker it sounds as before")


func _rms(s: PackedFloat32Array, from: int, to: int) -> float:
	var sum := 0.0
	for i in range(from, mini(to, s.size())):
		sum += s[i] * s[i]
	return sqrt(sum / maxi(mini(to, s.size()) - from, 1))
