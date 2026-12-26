class_name MapSounds
extends RefCounted
## The tunes and noises of this game: sounds/*.ogg and *.wav, made by tools/make_sounds.gd. data/sounds.json says how loud each is.
##   MapSounds.ready_all()      MapSounds.tune("landing")      MapSounds.tune("none")      MapSounds.play("lamp_out", at)      MapSounds.voice("mote", "angry")

const BOOK: String = "res://game/data/sounds.json"
const HOME: String = "res://game/sounds/"
const COMES_BACK: float = 0.6                   # seconds in which a tune that goes on comes in again
const LINGERS: float = 2.5                      # seconds the fight's tune stays after the last of them fell: the next wave often comes at once
const AT_ONCE: int = 3                          # steps in which the same noise is one noise: sixteen apples together were a bang

static var book: Dictionary = {}
static var _loops: Dictionary = {}
static var _left: Dictionary = {}               # tune -> the second in which it was left
static var _softly: Tween
static var said: Array[String] = []             # what was asked for, for tests
static var _wants: int = 0                      # counts the wishes for a tune: an older one that waits is dropped
static var _heard: Dictionary = {}              # noise -> the step it was last played


static func ready_all() -> void:
	if not book.is_empty():
		return
	book = JSON.parse_string(FileAccess.get_file_as_string(BOOK)) if FileAccess.file_exists(BOOK) else {}
	for kind: String in ["tunes", "noises"]:
		for word: String in book.get(kind, {}):
			var stream := _file(word)
			if stream == null:
				continue
			if kind == "tunes" and bool(book.tunes[word].get("loop", true)):
				stream.set("loop", true)
			SndBox.add("map_" + word, stream, float(book[kind][word].get("db", 0.0)))


	for word: String in book.get("voices", {}):
		for id: Variant in (book.voices[word].values() if book.voices[word] is Dictionary else []):
			if _file(id) != null:
				SndBox.add("map_" + id, _file(id), float(book.voices.db))
	for word: String in book.get("instead", {}):
		if _file(book.instead[word]) != null:
			SndBox.add(word, _file(book.instead[word]), float(book.noises[book.instead[word]].db))


static func _file(word: String) -> AudioStream:
	for ending: String in [".ogg", ".wav"]:
		if ResourceLoader.exists(HOME + word + ending):
			return load(HOME + word + ending)
	return null


## "none": silence. The same tune plays on. One with "goes_on" in data/sounds.json goes on after a fight where it was left, softly: from its first
## bar again after each fight it sounded like a record that jumps back.
static func tune(word: String, fade: float = 1.2) -> void:
	said.append("tune " + word)
	_wants += 1
	if SndBox.tune == "map_fight" and bool(book.get("tunes", {}).get(word, {}).get("goes_on", false)):      # back to a room's own tune: not at once
		var mine := _wants
		(Engine.get_main_loop() as SceneTree).create_timer(LINGERS).timeout.connect(func() -> void:
			if mine == _wants:
				_change(word, fade))
		return
	_change(word, fade)


static func _change(word: String, fade: float) -> void:
	if SndBox.tune == "map_" + word:
		return
	var now := _playing()
	if now != null and SndBox.tune.begins_with("map_"):
		_left[SndBox.tune.trim_prefix("map_")] = fmod(now.get_playback_position(), now.stream.get_length())
	if word == "none" or word == "":
		SndBox.stop_music(fade)
	elif SndBox.has("map_" + word):
		SndBox.music("map_" + word, fade)
		if _left.has(word) and bool(book.tunes.get(word, {}).get("goes_on", false)):
			_go_on.call_deferred(word)                  # behind the box, which starts it at the end of this step


static func _playing() -> AudioStreamPlayer:
	return SndBox._box._music[0] if is_instance_valid(SndBox._box) and not SndBox._box._music.is_empty() else null


static func _go_on(word: String) -> void:
	var now := _playing()
	if now == null or SndBox.tune != "map_" + word:
		return
	if _softly != null:
		_softly.kill()
	now.volume_db = SndBox.SILENT_DB
	now.seek(_left[word])
	_softly = now.create_tween()
	_softly.tween_property(now, "volume_linear", db_to_linear(SndBox.MUSIC_DB), COMES_BACK)


static func play(word: String, at: Variant = null, pitch: float = 0.05) -> void:
	said.append(word)
	if said.size() > 400:
		said = said.slice(200)
	if book.get("noises", {}).has(word) and SndBox.has("map_" + word):
		var now := Engine.get_physics_frames()
		if _heard.has(word) and now - int(_heard[word]) < AT_ONCE and now >= int(_heard[word]):
			return
		_heard[word] = now
		SndBox.play("map_" + word, at, pitch)


## A short sound of somebody who opens the mouth: hm, oh, tz.
static func voice(who: String, mood: String = "calm") -> void:
	var words: Dictionary = book.get("voices", {}).get(who, {})
	if words.is_empty():
		return
	var word: String = words.get(mood, words.get("calm", ""))
	said.append(word)
	if SndBox.has("map_" + word):
		SndBox.play("map_" + word, null, 0.06)


## Sounds as long as something goes on: the whirligig, the marsh by day and by night. Call it each step with how loud, 0 to 1.
static func goes_on(word: String, much: float, pitch: float = 1.0) -> void:
	if SndBox.silent() or not book.get("loops", {}).has(word):
		return
	var player: AudioStreamPlayer = _loops.get(word)
	if not is_instance_valid(player):
		if much <= 0.0:
			return
		player = AudioStreamPlayer.new()
		player.stream = _file(word)
		player.stream.set("loop", true)
		player.bus = "Sfx"
		(Engine.get_main_loop() as SceneTree).root.add_child(player)
		_loops[word] = player
	var still := much <= 0.004
	if player.stream_paused != still:                  # in a browser, setting it again starts the loop anew, every step
		player.stream_paused = still
	if much > 0.004 and not player.playing:
		player.play()
	player.volume_db = float(book.loops[word].db) + linear_to_db(maxf(much, 0.0001))
	player.pitch_scale = pitch


## How somebody sounds in kit sound (SndLayers): "remi" or "foe" of data/sounds.json.
static func style(who: String) -> Dictionary:
	return book.get("styles", {}).get(who, {"as": "foe"} if who == "foe" else {})
