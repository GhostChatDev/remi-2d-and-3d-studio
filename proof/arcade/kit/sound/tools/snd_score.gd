class_name SndScore
extends RefCounted
## From the text of a tune (SndSong) to all that SndBand plays, in one file: each layer as a loop, single notes of its instruments,
## and the facts of the tune: beats, chords, phrase. Used by tools/make_sounds.gd. The lines it knows, beside those of SndSong:
##
##   layer bass w from=0.3 full=0.45 db=-4    these channels are one layer: silent under heat 0.3, whole from 0.45 on
##   layer bell b in=after                       only in the mood "after"; in=all: in every mood
##   mood after 17                               that mood begins in bar 17 when the music comes back
##   chords o2                                   the channel that says which chord runs (the lowest note is not its root)
##   phrase @wire o4 l4 d e f ...                what the blows of a combo play, one note each, upwards
##   sting seen @string o3 l8 d a >d4            a call, moved into the running chord
##   shot finale F                               pattern F as one sound by itself
##
## A tune with real instruments or a hall (SndSong) goes over the stereo desk instead, all layers at the same time, and is packed as Ogg
## Vorbis if there is an ffmpeg on this machine; without one it gets about four times as large, and `about.packed` says so.

const GAP: int = 3               # half notes between two samples of an instrument; the rest is done by playing them faster or slower
const NOTE: float = 1.4          # s a single note rings
const LOUD: float = 0.19         # average level of all layers of the usual mood together
const DARK: int = 11025          # sample rate of layers without anything high
const DULL: int = 24000          # and of real instruments that have nothing above 11,000 Hz
const REAL_NOTE: float = 2.0     # s a single note of a real instrument rings


static func bank(song: SndSong) -> SndBank:
	var out := SndBank.new()
	var beat := 3600.0 / song.bpm
	if beat != roundf(beat):
		song.problems.append("bpm %s: a beat has to be whole steps, like 90, 100, 120, 144 or 150" % song.bpm)
	out.about = {"title": song.title, "beat": int(beat), "bar": int(beat) * 4, "length": roundi(song.seconds() * 60.0), "layers": [], "chords": [], "phrase": {}, "stings": {}, "notes": {}, "moods": {}}
	var raw := {}
	var chosen := {}
	for w in song.band:
		match w[0]:
			"layer":
				var layer := {"name": w[1], "from": 0.0, "full": 0.0, "in": "", "db": 0.0}
				var channels: Array[String] = []
				for more in w.slice(2):
					if "=" in more:
						layer[more.get_slice("=", 0)] = more.get_slice("=", 1) if more.begins_with("in=") else float(more.get_slice("=", 1))
					elif song.channels.has(more):
						channels.append(more)
					else:
						song.problems.append("layer %s: there is no channel '%s'" % [w[1], more])
				out.about.layers.append(layer)
				chosen[w[1]] = channels
				if not song.real:
					raw[w[1]] = [_low(song, channels), song.part(channels, DARK if _low(song, channels) else SndSong.RATE)]
			"mood": out.about.moods[w[1]] = int(w[2])
			"chords": out.about.chords = _chords(song, w[1])
			"phrase": out.about.phrase = _notes(song, w.slice(1), beat)
			"sting": out.about.stings[w[1]] = _notes(song, w.slice(2), beat)
			"shot":
				if song.real:
					chosen[w[1]] = w[2]
				else:
					out.add(w[1], [_soft(song.part(SndSong.CHANNELS.keys(), SndSong.RATE, w[2]), 1.0)], SndSong.RATE, 1.0)
	if song.real:
		_real(song, out, chosen)
	var level := _level(raw, out.about.layers) if not song.real else 1.0
	for id: String in raw:
		out.sounds[id] = [SndBank.pack(_soft(raw[id][1], level), DARK if raw[id][0] else SndSong.RATE, true)]
	for part: Dictionary in [out.about.phrase] + out.about.stings.values():
		if not part.is_empty() and not out.about.notes.has(part.voice):
			_instrument(song, part.voice, out)
	return out


## Organ and bass need no highs: half the size.
static func _low(song: SndSong, channels: Array[String]) -> bool:
	return channels.all(func(c: String) -> bool: return c in ["w", "o1", "o2"])


static func _soft(s: PackedFloat32Array, gain: float) -> PackedFloat32Array:
	for i in s.size():
		s[i] = tanh(s[i] * gain * 1.1) * 0.9
	return s


## The gain that brings the usual mood in full fight to LOUD.
static func _level(raw: Dictionary, layers: Array) -> float:
	var sum := 0.0
	for l: Dictionary in layers:
		if l["in"] in ["", "all"]:
			var s: PackedFloat32Array = raw[l.name][1]
			var own := 0.0
			for x in s:
				own += x * x
			sum += own / s.size() * db_to_linear(l.db) * db_to_linear(l.db)
	return LOUD / maxf(sqrt(sum), 0.0001)


## [[step, [midi, ...]], ...]
static func _chords(song: SndSong, channel: String) -> Array:
	return song.notes(channel).map(func(n: Dictionary) -> Array: return [roundi(n.t * 60.0), ([0] if n.chord.is_empty() else n.chord).map(func(up: int) -> int: return n.midi + up)])


## A line of notes outside of any pattern -> {voice, notes: [[step, midi, loudness], ...]}
static func _notes(song: SndSong, words: PackedStringArray, beat: float) -> Dictionary:
	var small := SndSong.new()
	small.voices = song.voices
	small._pattern("line", "p1", " ".join(words))
	song.problems.append_array(small.problems.filter(func(p: String) -> bool: return not "bars long" in p))
	var notes: Array = small.patterns.line.p1
	return {"voice": notes[0].voice, "notes": notes.map(func(n: Dictionary) -> Array: return [roundi(n.at * 4.0 * beat / SndSong.WHOLE), n.midi, n.vol])}


## The layers and shots of a tune with real instruments, side by side on all cores of the machine.
static func _real(song: SndSong, out: SndBank, chosen: Dictionary) -> void:
	for v: Dictionary in song.voices.values():
		SndReal.open(v.get("sample", ""))                 # read before the work is shared out
	var ids := chosen.keys()
	var made: Array = []
	made.resize(ids.size())
	var one := func(i: int) -> void:
		var what: Variant = chosen[ids[i]]
		made[i] = SndDesk.mix(song, what) if what is Array else SndDesk.mix(song, song.channels.keys(), what)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(one, ids.size()))
	var sum := 0.0
	for i in ids.size():
		var layer: Array = out.about.layers.filter(func(l: Dictionary) -> bool: return l.name == ids[i] and l["in"] in ["", "all"])
		if not layer.is_empty():
			var own := 0.0
			for side: PackedFloat32Array in made[i]:
				for x in side:
					own += x * x
			sum += own / made[i][0].size() * 0.5 * pow(db_to_linear(layer[0].db), 2.0)
	var level := LOUD / maxf(sqrt(sum), 0.0001)
	for i in ids.size():
		var both := [_soft(made[i][0], level), _soft(made[i][1], level)]
		out.sounds[ids[i]] = [SndBank.pack_ogg(both, SndDesk.RATE, chosen[ids[i]] is Array, 1.0 if ids[i] == "song" else 0.6, SndDesk.RATE if _bright(both[0]) else DULL)]
	out.about.packed = "Ogg Vorbis" if out.sounds[ids[0]][0] is AudioStreamOggVorbis else "QOA, large: there is no ffmpeg here"
	out.about.missing = song.missing


## Has it anything to speak of above 11,000 Hz? Cymbals have; bows, horns and guitars are kept with fewer samples, and nobody hears it.
static func _bright(s: PackedFloat32Array) -> bool:
	var high := s.duplicate()
	for twice in 2:
		SndDesk.filter(high, "low cut", 11000.0)
	return SndChip.loudness(high, SndDesk.RATE) > SndChip.loudness(s, SndDesk.RATE) * 0.025


static func _instrument(song: SndSong, id: String, out: SndBank) -> void:
	var streams: Array[PackedFloat32Array] = []
	if song.voices[id].has("sample") and song.missing.is_empty():
		for midi in range(48, 90, GAP):
			streams.append(SndChip.finish(SndDesk.one(song, id, midi, REAL_NOTE), SndDesk.RATE, 0.2))
		out.add("note " + id, streams, SndDesk.RATE, 0.2, 0.0)
		out.about.notes[id] = 48
		return
	for midi in range(48, 90, GAP):
		var s := SndChip.silence(NOTE, SndSong.RATE)
		SndTone.voice(s, SndSong.RATE, song.voices[id].merged({"f0": 440.0 * pow(2.0, (midi - 69) / 12.0), "len": NOTE, "release": 0.5}, true))
		streams.append(SndChip.finish(s, SndSong.RATE, 0.2))
	out.add("note " + id, streams, SndSong.RATE, 0.2)
	out.about.notes[id] = 48
