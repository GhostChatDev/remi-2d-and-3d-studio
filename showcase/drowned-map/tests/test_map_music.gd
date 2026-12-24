extends TestKit
## No glitch in the tunes, heard as the engine plays them: 1. no hole and no step where a loop ends and begins again, 2. a tune is as long as its bars,
## 3. the fiddle has no false tones beside its overtones, 4. after a fight the quiet tune goes on where it was, and comes in softly.
## What is not proven here: whether they please an ear.

const FOLDER: String = "res://game/sounds/"         # another one: -- in=/some/folder/
const NEAR: float = 0.012                # seconds before and after the seam in which a hole is looked for
const PIECE: float = 0.003               # seconds of one look
const HOLE: float = 0.30                 # so much of the loudness just before must be left in the quietest look
const FALSE_DB: float = -60.0            # all tones between the overtones together, against the note

var folder: String = FOLDER
var rate: float = AudioServer.get_mix_rate()


func run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("in="):
			folder = a.substr(3)
	var book: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MapSounds.BOOK))
	for kind: String in ["tunes", "loops"]:
		for word: String in book[kind]:
			_seam(word)
	for word: String in book.tunes:
		var song := SndSong.from_file("res://game/tools/songs/%s.txt" % word)
		check(song.problems.is_empty(), "%s: every bar is full" % word)
		near(_tune(word).get_length(), song.seconds(), 0.0001, "%s is as long as its bars, in seconds" % word)
	for midi: int in [69, 77, 81, 86]:
		var db := _false_tones(midi)
		check(db < FALSE_DB, "the fiddle at note %d: false tones at %.1f dB, at most %.0f" % [midi, db, FALSE_DB])
	await _goes_on()


func _tune(word: String) -> AudioStreamOggVorbis:
	var s: AudioStreamOggVorbis = (load(folder + word + ".ogg") as AudioStreamOggVorbis).duplicate() if folder == FOLDER else AudioStreamOggVorbis.load_from_file(folder + word + ".ogg")
	s.loop = true
	return s


## The engine's own player mixes over the end; what comes out around it is looked at in small pieces.
func _seam(word: String) -> void:
	var s := _tune(word)
	var from := maxf(s.get_length() - 0.2, 0.0)
	var p := s.instantiate_playback()
	p.start(from)
	var out := p.mix_audio(1.0, int(rate * 0.4))
	p.stop()
	var seam := int((s.get_length() - from) * rate)
	var wide := int(NEAR * rate)
	var before := _loud(out, seam - wide * 4, seam - wide)             # the end that rings on; the beginning may be a loud stroke
	var least := INF
	for i in range(seam - wide, seam + wide, 16):
		least = minf(least, _loud(out, i, i + int(PIECE * rate)))
	check(least > before * HOLE, "%s: no hole where it begins again, the quietest moment has %.0f %% of the loudness before" % [word, 100.0 * least / before])
	var step := 0.0
	var usual := 0.0
	for i in range(100, out.size() - 100):
		var d := (out[i] - out[i - 1]).length()
		if absi(i - seam) < 40:
			step = maxf(step, d)
		else:
			usual = maxf(usual, d)
	check(step <= usual, "%s: no step at the seam, %.3f, elsewhere up to %.3f" % [word, step, usual])


func _loud(s: PackedVector2Array, from: int, to: int) -> float:
	var sum := 0.0
	for i in range(from, to):
		sum += s[i].length_squared()
	return sqrt(sum / (to - from))


## The energy that lies on none of the overtones, in the part of a note before its vibrato, in dB.
func _false_tones(midi: int) -> float:
	const RATE: int = 32000
	const ORDER: int = 11
	var v: Dictionary = SndSong.from_file("res://game/tools/songs/fight.txt").voices.fiddle.duplicate()
	var hz := 440.0 * pow(2.0, (midi - 69) / 12.0)
	v.merge({"at": 0.0, "len": 0.5, "vol": 0.5, "f0": hz, "vib": 0.0}, true)
	var s := SndChip.silence(0.5, RATE)
	MapBow.voice(s, RATE, v)
	var n := 1 << ORDER
	var part: PackedFloat32Array = s.slice(3200, 3200 + n)
	for i in n:
		var u := TAU * i / n                 # a window with quiet sides
		part[i] *= 0.35875 - 0.48829 * cos(u) + 0.14128 * cos(2.0 * u) - 0.01168 * cos(3.0 * u)
	var power := SndChip.spectrum(part, ORDER)
	var all := 0.0
	var beside := 0.0
	for i in range(5, power.size()):
		var f := float(i) * RATE / n
		all += power[i]
		if absf(f - roundf(f / hz) * hz) > 5.0 * RATE / n:
			beside += power[i]
	return 10.0 * log(beside / all) / log(10.0)


## Meadow, fight, meadow: the way of every wave in the marsh.
func _goes_on() -> void:
	SndBox.always = true
	MapSounds.ready_all()
	MapSounds.tune("meadow")
	await frames(3)
	MapSounds._playing().seek(20.0)
	await frames(3)
	MapSounds.tune("fight")
	await frames(3)
	check(MapSounds._playing().get_playback_position() < 5.0, "a fight begins with its first bar")
	MapSounds.tune("meadow")
	await frames(2)
	var now := MapSounds._playing()
	check(now.volume_db < SndBox.MUSIC_DB - 12.0, "the meadow comes back softly: %.0f dB after 2 steps" % now.volume_db)
	await frames(60)
	near(now.volume_db, SndBox.MUSIC_DB, 0.01, "a second later it is as loud as before, in dB")
	check(now.get_playback_position() >= 20.0, "the meadow goes on where it was: second %.1f" % now.get_playback_position())
	MapSounds.tune("none", 0.0)
	await frames(5)
	check(MapSounds._playing() == null, "silence is silence")
	SndBox.always = false
	SndBox._box.queue_free()
	await frames(2)
	OS.delay_msec(150)                       # the thread that mixes lets go of the tunes
	await frames(2)
