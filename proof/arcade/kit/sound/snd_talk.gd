class_name SndTalk
extends RefCounted
## Speech without words: every syllable of a text gets a small sound of the mouth, with its own vowel and the melody of a sentence, so a
## question rises and a shout is loud. Nothing is recorded, nothing has to be translated.
##   var line := SndTalk.say("Who rings at night?", {"voice": "old_man"})             says it now; `at` = a place or a node, left out: everywhere
##   text.visible_characters = SndTalk.letters(line, seconds)                      writes the text in the same time; line.seconds = how long it takes
##   SndTalk.hush()                                                               somebody pressed the button: be silent
## Voices: VOICES, or your own fields: {"voice": "woman", "f0": 190.0, "speed": 1.2}. The first line of a voice makes its syllables (about a
## tenth of a second of work, beside the game); SndTalk.learn("old_man") does it before, at the start of a scene.

const VOICES: Dictionary = {                 # f0 Hz, size of the mouth, syllables a second, half notes the melody moves, and fields of SndMouth
	"man": {"f0": 112.0, "size": 1.0, "speed": 7.2, "lilt": 3.0, "push": 0.5},
	"woman": {"f0": 205.0, "size": 1.17, "speed": 7.6, "lilt": 3.6, "push": 0.45},
	"child": {"f0": 300.0, "size": 1.38, "speed": 8.4, "lilt": 4.6, "push": 0.5},
	"old_man": {"f0": 96.0, "size": 0.96, "speed": 5.2, "lilt": 3.8, "push": 0.36, "breath": 0.35, "rough": 0.32},
	"old_woman": {"f0": 176.0, "size": 1.12, "speed": 5.8, "lilt": 4.4, "push": 0.4, "breath": 0.3, "rough": 0.26},
	"giant": {"f0": 54.0, "size": 0.62, "speed": 3.9, "lilt": 2.2, "push": 0.6, "rough": 0.3},
	"imp": {"f0": 390.0, "size": 1.62, "speed": 10.5, "lilt": 6.5, "push": 0.8, "rough": 0.12},
	"ghost": {"f0": 150.0, "size": 1.05, "speed": 4.4, "lilt": 1.6, "push": 0.12, "breath": 1.3, "vib": 0.5},
}
const RATE: int = 16000
const VOWELS: String = "aeiou"
const OTHER: Dictionary = {"y": "i", "ä": "e", "ö": "o", "ü": "u", "é": "e", "è": "e", "á": "a", "à": "a", "ó": "o", "í": "i", "ú": "u"}
const BEGINS: Dictionary = {"m": "mnlrwyjv ", "t": "tkpdbgqcx", "s": "sfzh"}      # how a syllable begins: hummed, popped, hissed
const PAUSE: Dictionary = {",": 0.16, ";": 0.2, ":": 0.2, "-": 0.1, ".": 0.32, "!": 0.32, "?": 0.32, "…": 0.4}
const LOUD: float = 0.13

static var last: Dictionary = {}             # the last line that was said, for tests and tools
static var _made: Dictionary = {}            # voice -> {"ma": stream, ...}
static var _me: Node


## -> {seconds, syllables: [{t, letter (where in the text), sound, pitch, db}], text}
static func say(text: String, how: Dictionary = {}, at: Variant = null) -> Dictionary:
	var line := plan(text, how)
	last = line
	SndBox.counts["talk"] = SndBox.counts.get("talk", 0) + 1
	hush()
	if not SndBox.silent():
		_speak.call_deferred(line, how, SndBox.heard_at(at))
	return line


## What is said when, without a sound.
static func plan(text: String, how: Dictionary = {}) -> Dictionary:
	var v := voice(how)
	var said: Array[Dictionary] = []
	var t := 0.0
	var low := text.to_lower() + " "
	var from := 0
	for part in _sentences(low):
		var asks := part.strip_edges().ends_with("?")
		var calls := part.strip_edges().ends_with("!")
		var here: Array[Dictionary] = []
		var i := 0
		while i < part.length():
			var c: String = OTHER.get(part[i], part[i])
			if c in VOWELS:
				var before := part[i - 1] if i > 0 else " "
				var kind := "t" if before in BEGINS.t else "s" if before in BEGINS.s else "m"
				here.append({"t": t, "letter": from + i, "sound": kind + c})
				t += 1.0 / v.speed
				while i + 1 < part.length() and OTHER.get(part[i + 1], part[i + 1]) in VOWELS:
					i += 1                                          # "ou" is one sound
			elif PAUSE.has(c) and i > 0 and not PAUSE.has(part[i - 1]):
				t += PAUSE[c] * 6.0 / v.speed
			elif c == " ":
				t += 0.25 / v.speed
			i += 1
		for k in here.size():
			var way := k / maxf(here.size() - 1.0, 1.0)
			var up: float = lerpf(0.55, -0.6, way) + (0.35 if k % 3 == 0 else -0.1 * (k % 3))       # it sinks, with steps in it
			if asks and way > 0.6:
				up += (way - 0.6) * 4.2                             # and a question looks up at its end
			up += 0.4 if calls else 0.0
			here[k].pitch = pow(2.0, up * v.lilt / 12.0)
			here[k].db = (2.5 if calls else 0.0) - 2.0 * way
		said.append_array(here)
		from += part.length()
	return {"seconds": t, "syllables": said, "text": text, "speed": v.speed}


## How many letters of a line stand there after so many seconds: those of the syllable that is said now, too.
static func letters(line: Dictionary, seconds: float) -> int:
	if seconds >= line.seconds:
		return (line.text as String).length()
	var before := {"t": 0.0, "letter": 0}
	for s: Dictionary in line.syllables:
		if s.t > seconds:
			return int(lerpf(before.letter, s.letter, (seconds - before.t) / maxf(s.t - before.t, 0.001))) + 1
		before = s
	return int(lerpf(before.letter, (line.text as String).length(), (seconds - before.t) / maxf(line.seconds - before.t, 0.001)))


static func hush() -> void:
	if is_instance_valid(_me):
		_me.queue_free()
	_me = null


static func voice(how: Dictionary) -> Dictionary:
	if not VOICES.has(how.get("voice", "man")):
		push_warning("SndTalk: there is no voice '%s'. There is %s, or your own fields" % [how.voice, ", ".join(VOICES.keys())])
	return how.merged(VOICES.get(how.get("voice", "man"), VOICES.man))


static func _sentences(text: String) -> Array[String]:
	var out: Array[String] = [""]
	for i in text.length():
		out[-1] += text[i]
		if text[i] in ".!?…" and i + 1 < text.length() and not text[i + 1] in ".!?…":
			out.append("")
	return out


## The fifteen syllables of a voice.
static func learn(name_: String, how: Dictionary = {}) -> Dictionary:
	var key := name_ if how.size() < 2 else str(how)
	if not _made.has(key):
		var v := voice(how.merged({"voice": name_}))
		var made := {}
		for begin: String in BEGINS:
			for vowel in VOWELS:
				made[begin + vowel] = SndChip.stream(syllable(v, begin, vowel), RATE)
		_made[key] = made
	return _made[key]


static func syllable(v: Dictionary, begin: String, vowel: String) -> PackedFloat32Array:
	var long := minf(0.95 / v.speed, 0.24)
	var s := SndChip.silence(long + 0.03, RATE)
	var fields := {"f0": v.f0, "arch": 0.5, "size": v.size, "push": v.push, "breath": v.get("breath", 0.08), "rough": v.get("rough", 0.0), "vib": v.get("vib", 0.0), "seed": hash(begin + vowel)}
	var on := 0.0
	if begin == "m":
		SndMouth.sing(s, RATE, fields.merged({"len": long, "vowel": "m", "vowel1": vowel, "attack": 0.018, "release": long * 0.5}))
	else:
		on = 0.022 if begin == "t" else 0.05
		var noise := {"wave": "noise", "f0": 15000.0, "len": on + 0.012, "attack": 0.001 if begin == "t" else 0.018, "decay": 90.0 if begin == "t" else 12.0, "release": 0.01, "hp": 1300.0 * v.size if begin == "t" else 2600.0, "vol": 0.22}
		SndChip.voice(s, RATE, noise)
		SndMouth.sing(s, RATE, fields.merged({"at": on, "len": long - on, "vowel": "e" if vowel in "io" else vowel, "vowel1": vowel, "attack": 0.008, "release": (long - on) * 0.55}))
	SndDesk.filter(s, "low cut", 130.0, 0.7, 0.0, RATE)                  # the chest is left out and the lips brought near, as with a microphone
	SndDesk.filter(s, "low shelf", 280.0, 0.7, -9.0, RATE)
	SndDesk.filter(s, "bell", 2500.0, 0.45, 14.0, RATE)
	return SndChip.finish(s, RATE, LOUD)


## A whole line as one sound, for a film or for whoever plays it himself.
static func stream(text: String, how: Dictionary = {}) -> AudioStreamWAV:
	var line := plan(text, how)
	var v := voice(how)
	var out := SndChip.silence(line.seconds + 0.4, RATE)
	for y: Dictionary in line.syllables:
		var one := syllable(v, y.sound[0], y.sound[1])
		var first := int(y.t * RATE)
		for i in mini(int(one.size() / y.pitch) - 1, out.size() - first):
			out[first + i] += one[int(i * y.pitch)] * db_to_linear(y.db)
	return SndChip.stream(SndChip.finish(out, RATE, LOUD), RATE)


static func _speak(line: Dictionary, how: Dictionary, at: Variant) -> void:
	var made := learn(how.get("voice", "man"), how)
	SndBox._make_buses()
	var player := SndBox.make_player("2d" if at is Vector2 else "3d" if at is Vector3 else "flat")
	_me = player
	player.stream = AudioStreamPolyphonic.new()
	player.stream.polyphony = 4
	(Engine.get_main_loop() as SceneTree).root.add_child(player)
	SndBox.put(player, at)
	player.play()
	var tween := player.create_tween()
	var before := 0.0
	for s: Dictionary in line.syllables:
		tween.tween_interval(maxf(s.t - before, 0.001))
		tween.tween_callback(func() -> void: player.get_stream_playback().play_stream(made[s.sound], 0.0, s.db, s.pitch * randf_range(0.985, 1.015)))
		before = s.t
	tween.tween_interval(0.5)
	tween.tween_callback(player.queue_free)
