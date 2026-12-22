extends TestKit
## Effects, tunes and the box that plays them. The files in wav/ and songs/ are measured, not only the code.

const FX: Array[String] = ["jump", "dash", "shot", "blast", "hit_light", "hit_mid", "hit_heavy", "block", "throw", "coin", "menu",
	"select", "step", "hurt", "ko", "whoosh", "slash", "heal", "level_up", "catch", "warn", "door"]


func run() -> void:
	_effects()
	_text_form()
	for id in SndSong.NAMES:
		_song(id)
	_box()


func _effects() -> void:
	check(SndFx.names().size() == 22 and FX.all(func(id: String) -> bool: return SndFx.ALL.has(id)), "all 22 effects of the contract are there")
	var levels: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SndFx.FOLDER + "levels.json"))
	var sound := {}
	var loud := {}
	var bytes := 0
	for id in FX:
		var w := AudioStreamWAV.load_from_file(SndFx.path(id))
		var s := SndChip.samples(w)
		sound[id] = s
		bytes += s.size() * 2
		var top := SndChip.peak(s)
		check(top >= 0.5 and top <= 0.98, "%s: peak %.2f" % [id, top])
		check(absf(s[0]) < 0.01 and absf(s[-1]) < 0.01 and _jump(s.slice(0, 20)) < 0.35, "%s starts and ends without a click" % id)
		near(w.get_length(), SndFx.ALL[id].len, 0.002, "%s: length in s" % id)
		loud[id] = SndChip.loudness(s, w.mix_rate) * db_to_linear(levels[id])
		near(linear_to_db(loud[id] / SndFx.ALL[id].loud), 0.0, 2.0, "%s: heard as loud as planned, in dB" % id)
	check(bytes < 3000000, "all effects together: %d bytes" % bytes)
	check(loud.hit_light < loud.hit_mid and loud.hit_mid < loud.hit_heavy and loud.hit_heavy < loud.ko, "a stronger blow is louder")
	check(linear_to_db(loud.values().max() / loud.values().min()) < 16.0, "from the softest to the loudest: %.1f dB" % linear_to_db(loud.values().max() / loud.values().min()))
	var low := {}
	for id: String in ["hit_light", "hit_mid", "hit_heavy", "block"]:
		low[id] = SndChip.band_share(sound[id], SndFx.RATE, 20.0, 150.0)
	print("share of energy under 150 Hz: ", low)
	check(low.hit_heavy > 0.5 and low.hit_heavy > low.hit_mid and low.hit_mid > low.hit_light * 1.5, "the heavier the blow, the more weight below 150 Hz")
	check(low.block < 0.1, "a block has no thump, so it is told from a blow")
	check(SndFx.render("hit_mid") == SndFx.render("hit_mid"), "the same name gives the same samples")
	var written := SndChip.stream(SndFx.render("hit_mid"), SndFx.RATE)
	check(SndChip.samples(written) == sound.hit_mid, "the file on disk is what the code makes")


func _text_form() -> void:
	var song := SndSong.parse("title T\nbpm 120\nA p1 @lead o4 l8 | a4. b-8 >c+ <{ace}4 r8 | [a16 r16]4 a2^8 r4. |\nA d | k4 s4 [h8]4 | r1 |\nplay A A")
	check(song.problems.size() == 2 and song.problems[0].begins_with("A p1: bar 2 is not full or too long"), "a bar that is too long is named: %s" % [song.problems])
	song = SndSong.parse("title T\nbpm 120\nA p1 @lead o4 l8 | a4. b-8 >c+ <{ace}4 r8 | [a16 r16]4 a4^8 r8 |\nA d | k4 s4 [h8]4 | r1 |\nplay A A")
	check(song.problems.is_empty(), "a right text has no problems: %s" % [song.problems])
	near(song.seconds(), 8.0, 0.001, "four bars of four beats at 120 last 8 s")
	var n := song.notes("p1")
	check(n.slice(0, 4).map(func(x: Dictionary) -> int: return x.midi) == [69, 70, 73, 69], "a b- c+ and the chord have the right pitch")
	check(n[3].chord == [0, -9, -5], "a chord keeps its steps: %s" % [n[3].chord])
	near(n[0].s, 0.75, 0.001, "a dotted quarter lasts 0.75 s")
	near(n[8].s, 0.75, 0.001, "^ adds an eighth to a quarter")
	check(song.notes("d").size() == 12, "a repeat in brackets is written out (6 drums a time, played twice)")
	for wrong: String in ["title T\nbpm 120\nA p1 | z1 |\nplay A", "title T\nbpm 120\nA p1 | a1 |\nplay B", "title T\nA x1 | a1 |\nplay A", "title T\nA p1 | [a4 |\nplay A", "A p1 | @nobody a1 |\nplay A"]:
		check(not SndSong.parse(wrong).problems.is_empty(), "told in words: %s" % [SndSong.parse(wrong).problems])


func _song(id: String) -> void:
	var song := SndSong.from_file(SndSong.FOLDER + id + ".txt")
	check(song.problems.is_empty(), "%s (%s) can be read: %s" % [id, song.title, song.problems])
	check(song.seconds() >= 20.0 and song.seconds() <= 60.0, "%s lasts %.1f s" % [id, song.seconds()])
	var used := {}
	for n in song.notes():
		used[n.channel] = true
	check(used.size() == 5, "%s uses all five channels" % id)
	var w := AudioStreamWAV.load_from_file(SndSong.path(id))
	near(w.get_length(), song.seconds(), 0.001, "%s: the file is as long as its text" % id)
	var s := SndChip.samples(w)
	var top := SndChip.peak(s)
	check(top >= 0.5 and top <= 0.98, "%s: peak %.2f" % [id, top])
	var level := 0.0
	for x in s:
		level += x * x
	near(sqrt(level / s.size()), SndSong.LOUD, 0.02, "%s: average level" % id)
	# The seam: the step from the last sample to the first is no bigger than the steps inside the tune, and the
	# loudness does not fall into a hole there.
	var seam := absf(s[0] - s[-1])
	check(seam < 0.12 and seam <= _jump(s), "%s: the seam jumps %.3f, inside it jumps up to %.3f" % [id, seam, _jump(s)])
	check(_rms(s.slice(-1100)) > 0.004, "%s: the last 50 ms still ring" % id)
	var loaded: AudioStreamWAV = load(SndSong.path(id))
	check(loaded.loop_mode == AudioStreamWAV.LOOP_FORWARD and absi(loaded.loop_end - s.size()) <= 1, "%s: the import knows that it is a loop (end %d of %d)" % [id, loaded.loop_end, s.size()])


func _box() -> void:
	SndBox.forget_counts()
	for id in FX:
		SndBox.play(id)
		check(SndBox.has(id), "the box knows %s" % id)
	SndBox.play("jump", Vector2(3, 4))
	SndBox.play("jump", Vector3(3, 4, 5), 0.0)
	check(SndBox.count("jump") == 3 and SndBox.count("dash") == 1 and SndBox.count("nothing") == 0, "the box counts without a screen")
	SndBox.music("boss")
	SndBox.music("boss")
	check(SndBox.tune == "boss" and SndBox.count("boss") == 1, "asking for the same tune again does not start it again")
	SndBox.stop_music()
	check(SndBox.tune == "", "the music can stop")
	SndBox.set_volume("Music", 0.5)
	near(SndBox.volume("Music"), 0.5, 0.01, "the music volume")
	SndBox.set_volume("Sfx", 0.0)
	check(AudioServer.get_bus_index("Sfx") > 0 and AudioServer.is_bus_mute(AudioServer.get_bus_index("Sfx")), "the Sfx bus is made and can be silent")
	SndBox.set_volume("Sfx", 1.0)
	SndBox.add("mine", SndChip.stream(SndChip.silence(0.1, 8000), 8000))
	check(SndBox.has("mine") and not SndBox.has("not there"), "a game can add its own sound")


func _jump(s: PackedFloat32Array) -> float:
	var top := 0.0
	for i in range(1, s.size()):
		top = maxf(top, absf(s[i] - s[i - 1]))
	return top


func _rms(s: PackedFloat32Array) -> float:
	var sum := 0.0
	for x in s:
		sum += x * x
	return sqrt(sum / s.size())
