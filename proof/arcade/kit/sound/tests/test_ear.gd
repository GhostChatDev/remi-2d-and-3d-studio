extends TestKit
## The ear for whoever cannot hear: known sounds give known numbers, and layers lie where their steps say.


func run() -> void:
	_thin()
	var s := SndChip.silence(1.0, SndParts.RATE)
	SndChip.voice(s, SndParts.RATE, {"wave": "sine", "f0": 100.0, "at": 0.2, "len": 0.5, "attack": 0.05, "decay": 10.0, "release": 0.1})
	var f := SndEar.facts(s)
	check(f.low > 0.95 and f.high < 0.01, "a tone of 100 Hz is all low: %.2f" % f.low)
	near(f.centre, 100.0, 8.0, "and its centre in Hz")
	check(f.phone < 0.05, "a phone gives nothing of it: %.2f" % f.phone)
	near(f.length, 50.0 + 345.0, 20.0, "50 ms to its top and 345 ms until it is 30 dB down")
	s = SndChip.silence(1.0, SndParts.RATE)
	SndChip.voice(s, SndParts.RATE, {"wave": "noise", "f0": 30000.0, "at": 0.3, "len": 0.05, "attack": 0.0005, "decay": 80.0, "hp": 2000.0})
	f = SndEar.facts(s)
	check(f.high > 0.8 and f.attack < 3.0 and f.crest > 6.0, "a crack is high, quick and sharp: %s" % f)
	near(f.top, 0.3, 0.01, "and where it is loudest, in s")
	s = SndChip.silence(2.2, 32000)
	SndChip.voice(s, 32000, {"wave": "saw", "f0": 440.0 * pow(2.0, 0.23 / 12.0), "len": 2.2, "vib": 0.3, "vib_hz": 5.0, "attack": 0.01})
	near(SndEar.pitch(s, 32000, 69.0), 69.23, 0.03, "it hears that a trembling note is 23 cents too high")
	var small := SndBank.pack_ogg([s, s], 32000, true)
	near(small.get_length(), 2.2, 0.0005, "packed as Ogg a loop is as long as it was, to the sample")
	check((small as AudioStreamOggVorbis).loop if small is AudioStreamOggVorbis else (small as AudioStreamWAV).stereo, "and goes round, on both sides")
	var part := {"part": "crack_1", "brother": 0, "db": 0.0, "pitch": 1.0, "start": 103.0}
	var one := SndEar.mix({"touch": 100, "parts": [part]})
	near(SndEar.facts(one).top, SndEar.LEAD + 3.0 / 60.0, 0.006, "a layer that starts 3 steps after the touch lies there")
	var two := SndEar.mix({"touch": 100, "parts": [part, part.merged({"start": 115.0, "db": -12.0}, true)]})
	near(linear_to_db(SndChip.peak(two.slice(int(0.62 * SndParts.RATE))) / SndChip.peak(two)), -12.0, 0.5, "a second one 12 dB softer")
	var low := SndEar.facts(SndEar.mix({"touch": 100, "parts": [part.merged({"part": "body_2", "pitch": 0.5}, true)]}))
	check(low.centre < 0.7 * SndEar.facts(SndEar.mix({"touch": 100, "parts": [part.merged({"part": "body_2"}, true)]})).centre, "half the pitch sounds lower")
	var im := SndEar.picture(one)
	check(im.get_size() == Vector2i(400, 180), "a picture, 5 ms a column")
	var bright := func(x: int) -> float: return range(70, 100).reduce(func(sum: float, y: int) -> float: return sum + im.get_pixel(x, y).r, 0.0)
	check(bright.call(91) > 3.0 and bright.call(60) < 0.5, "with the crack where it sounds and nothing before it")


## Fewer samples in the file, and still no click where it begins again.
func _thin() -> void:
	var s := SndChip.silence(1.0, 32000)
	for i in s.size():
		s[i] = 0.5 * sin(TAU * 441.0 * i / 32000.0) + 0.2 * sin(TAU * 3000.0 * i / 32000.0)
	var ogg := SndBank.pack_ogg([s, s], 32000, true, 1.0, 24000)
	if not ogg is AudioStreamOggVorbis:
		print("NOT CHECKED: a loop with fewer samples, because there is no ffmpeg here")
		return
	near(ogg.get_length(), 1.0, 0.00001, "thinned out to 24,000 samples a second it is as long as before")
	var play := ogg.instantiate_playback()
	play.start(0.5)
	var got := play.mix_audio(AudioServer.get_mix_rate() / 24000.0, 24000)
	var usual := 0.0
	var seam := 0.0
	for i in range(1, got.size() - 1):
		var bend := absf(got[i - 1].x - 2.0 * got[i].x + got[i + 1].x)
		if absi(i - 12000) < 20: seam = maxf(seam, bend)
		else: usual = maxf(usual, bend)
	check(seam < usual * 1.15, "and it goes round without a click: %.4f, elsewhere up to %.4f" % [seam, usual])
