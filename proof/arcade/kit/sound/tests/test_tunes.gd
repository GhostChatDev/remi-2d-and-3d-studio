extends TestKit
## The two tunes of real instruments: small, in step to the sample, without a click where they begin again, a theme one can hold on to, and
## SndBand plays them as any other tune.

const TUNES: Array[String] = ["stone_remembers", "loose_rivets"]


func run() -> void:
	for id in TUNES:
		var bank: SndBank = load(SndBank.BANDS + id + ".res")
		var song := SndSong.parse(FileAccess.get_file_as_string(SndBank.BANDS + id + ".txt"))
		check(song.problems.is_empty() and bank.made_from == hash(FileAccess.get_file_as_string(SndBank.BANDS + id + ".txt")), "%s was made from its text as it is now (else: make_sounds.gd -- %s) %s" % [id, id, song.problems])
		check(bank.about.missing.is_empty(), "with real instruments: %s" % [bank.about.missing])
		check(FileAccess.get_file_as_bytes(SndBank.BANDS + id + ".res").size() < 2200000, "%s: %.2f MB" % [id, FileAccess.get_file_as_bytes(SndBank.BANDS + id + ".res").size() / 1000000.0])
		_steps(id, bank)
		_theme(id, song)
	await _plays()


## All layers are equally long, and together they come round without a click, and neither loud nor silent there.
func _steps(id: String, bank: SndBank) -> void:
	var rate := 32000
	var long: float = bank.about.length / 60.0
	var sum := SndChip.silence(2.0, rate)                # a second before the end, and the first second after it
	var short: Array[String] = []
	for l: Dictionary in bank.about.layers:
		var stream: AudioStream = bank.sounds[l.name][0]
		if absf(stream.get_length() - long) > 0.0005:
			short.append("%s %.4f" % [l.name, stream.get_length()])
		var play := stream.instantiate_playback()
		play.start(long - 1.0)
		var mixed := play.mix_audio(AudioServer.get_mix_rate() / rate, sum.size())
		for i in sum.size():
			sum[i] += mixed[i].x
	check(short.is_empty(), "%s: every layer is %.1f s long, to the sample %s" % [id, long, short])
	var usual := 0.0
	var seam := 0.0
	for i in range(1, sum.size() - 1):
		var bend := absf(sum[i - 1] - 2.0 * sum[i] + sum[i + 1])
		if absi(i - rate) < 8:
			seam = maxf(seam, bend)
		elif absi(i - rate) > 400:
			usual = maxf(usual, bend)
	check(seam < usual * 0.8, "%s: no click where it begins again: %.4f, elsewhere up to %.4f" % [id, seam, usual])
	check(SndChip.loudness(sum.slice(rate - 3000, rate), rate) > 0.004, "%s: and no hole before it" % id)


## A tune that stays in the ear: the beginning of the theme comes back, but not all of it is the same, and it rises to one highest note late.
func _theme(id: String, song: SndSong) -> void:
	var notes: Array = song.notes("vn" if id == "stone_remembers" else "gl").filter(func(n: Dictionary) -> bool: return n.t >= song.seconds() * 0.25 - 0.01)
	var steps := func(from: float) -> Array:                  # the first six notes from there, as distances
		var some: Array = notes.filter(func(n: Dictionary) -> bool: return n.t >= from - 0.01).slice(0, 6)
		return range(1, some.size()).map(func(i: int) -> Array: return [some[i].midi - some[i - 1].midi, snappedf(some[i].t - some[i - 1].t, 0.01)])
	var first: Array = steps.call(song.seconds() * 0.25)
	var back: Array = steps.call(song.seconds() * 0.75)
	var same := range(first.size()).filter(func(i: int) -> bool: return absf(first[i][1] - back[i][1]) < 0.02 and absi(first[i][0] - back[i][0]) <= 2).size()
	check(same >= 4, "%s: the theme comes back at the end: %d of its first 5 steps" % [id, same])
	var top := 0
	var when := 0.0
	for n: Dictionary in notes:
		if n.midi > top:
			top = n.midi
			when = n.t
	check(when > song.seconds() * 0.7, "%s: its highest note comes late, at %.0f of %.0f s" % [id, when, song.seconds()])
	var held := notes.filter(func(n: Dictionary) -> bool: return n.s >= 60.0 / song.bpm * 1.9).size()
	check(held >= 8 and held < notes.size() * 0.6, "%s: long notes to sing and short ones that lead to them: %d of %d are held" % [id, held, notes.size()])


func _plays() -> void:
	SndBand.start("loose_rivets")
	SndBand.heat(1.0)
	await frames(90)
	check(is_instance_valid(SndBand._me) and SndBand._me.tune.title == "Loose Rivets", "SndBand plays it")
	SndBand.finale()
	await frames(30)
	SndBand.stop()
	await frames(5)
