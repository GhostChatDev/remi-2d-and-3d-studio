extends TestKit
## Speech by code, and the announcer.


const LINE: String = "Who rings at night? Come in!"


func run() -> void:
	_talk()
	_calls()


func _talk() -> void:
	var line := SndTalk.plan(LINE, {"voice": "old_man"})
	check(line.syllables.size() == 7, "a syllable for each vowel that is heard: %d in '%s'" % [line.syllables.size(), LINE])
	var asks: Array = line.syllables.filter(func(s: Dictionary) -> bool: return s.letter < 19)
	check(asks[-1].pitch > asks[-2].pitch * 1.03, "a question goes up at its end")
	check(line.syllables[-1].pitch < line.syllables[4].pitch * 1.1, "the rest goes down")
	check(SndTalk.letters(line, 0.0) <= 5 and SndTalk.letters(line, line.seconds) == LINE.length(), "the letters come with the voice")
	var last := 0
	for i in 40:
		check(SndTalk.letters(line, i * line.seconds / 40.0) >= last, "and never go back") if SndTalk.letters(line, i * line.seconds / 40.0) < last else null
		last = SndTalk.letters(line, i * line.seconds / 40.0)
	check(SndTalk.plan(LINE, {"voice": "old_man"}).syllables == line.syllables, "the same words sound the same")
	var pitch := {}
	for v: String in SndTalk.VOICES:
		pitch[v] = SndEar.facts(SndTalk.syllable(SndTalk.voice({"voice": v}), "m", "a"), SndTalk.RATE)
	check(pitch.giant.centre < pitch.man.centre and pitch.man.centre < pitch.child.centre, "a giant is darker than a man, a man than a child: %.0f, %.0f, %.0f Hz" % [pitch.giant.centre, pitch.man.centre, pitch.child.centre])
	check(pitch.values().all(func(f: Dictionary) -> bool: return absf(linear_to_db(f.loud / 0.16)) < 3.0), "nobody shouts: all voices are equally loud to 3 dB %s" % [pitch.values().map(func(f: Dictionary) -> float: return snappedf(f.loud, 0.01))])
	var dull: Array = pitch.keys().filter(func(v: String) -> bool: return pitch[v].phone < 0.5)
	check(dull.is_empty(), "and a phone gives at least half of each %s" % [dull.map(func(v: String) -> String: return "%s %.2f" % [v, pitch[v].phone])])
	var words := {}
	for v: String in ["man", "old_man", "woman", "child"]:
		words[v] = snappedf(SndChip.band_share(SndTalk.syllable(SndTalk.voice({"voice": v}), "m", "a"), SndTalk.RATE, 1800.0, 5000.0), 0.001)
	check(words.values().min() > 0.004, "nobody talks through a wall: so much lies between 1,800 and 5,000 Hz: %s" % words)


func _calls() -> void:
	SndBox.play("call_round_1")
	check(SndBox._stream("call_round_1") != null and SndBox.count("call_round_1") == 1, "the announcer calls")
	check(SndBox._stream("call_nothing_like_this") != null, "and a word nobody has recorded is called by a mouth by maths")
