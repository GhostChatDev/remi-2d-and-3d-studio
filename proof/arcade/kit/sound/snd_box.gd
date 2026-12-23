class_name SndBox
extends Node
## The one place that plays sound, from anywhere and without setting anything up:
##   SndBox.play("hit_heavy", position)      SndBox.music("fight_1")      SndBox.count("hit_heavy")
##   SndBox.play("blast_fuel", position)      any line of SndLayers.TABLE that is no effect of its own
##   SndBox.play("call_round_1")              the announcer (shelf item "announcer"): call_1 .. call_10, call_fight, call_winner, call_final_round ...
## `at` is null (everywhere), a node, a Vector2 or a Vector3. Without a screen nothing sounds, but everything is counted,
## so a test can ask whether a blow made its noise. The buses Music and Sfx are made if they are missing.
## A 2D game that paints itself into a SubViewport of its own puts that into the group "game_picture" (ActPixelView does it), so that a
## sound comes from where it is seen. Without it a hero grows silent the farther she runs: the window does not know that camera.

const CEILING: float = -0.6         # dB no sum of sounds goes over: a limiter on Master, or a big blast in a loud tune crackles
const VOICES: int = 16              # sounds at the same time, for each of flat, 2D and 3D; the oldest gives way
const MUSIC_DB: float = -5.0
const SILENT_DB: float = -60.0
const SONG: String = "song "           # before the name of a tune: "menu" is an effect and a tune too
const BUSES: Array[String] = ["Music", "Sfx"]
const CALLS: String = "res://art/shelf/announcer/"
const PICTURE: String = "game_picture"
const REACH: float = 1400.0         # px from the middle of the window to where a sound is gone; in a wide window more, or its edges were silent

static var counts: Dictionary = {}  # id -> how often it was asked for
static var tune: String = ""        # the tune that plays now, "" = none
static var always: bool = false     # true = really play without a screen too; for tests
static var _box: SndBox
static var _streams: Dictionary = {}
static var _levels: Dictionary = {} # id -> dB; the ready effects from levels.json, the game's own from add()
static var _levels_read: bool = false

var _pools: Dictionary = {}         # "flat" / "2d" / "3d" -> players, the one that started longest ago first
var _played: Dictionary = {}        # id -> step it last sounded; the same sound twice in a step would only be louder
var _music: Array[AudioStreamPlayer] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()   # only for pitch, never for rules
var _duck: Tween


static func play(id: String, at: Variant = null, pitch: float = 0.06) -> void:
	if SndLayers.TABLE.has(id) and not SndFx.ALL.has(id) and not _streams.has(id):
		SndLayers.play(id, {}, at)
		return
	pitch = 0.0 if id.begins_with("call_") else pitch
	counts[id] = counts.get(id, 0) + 1
	var stream := _stream(id)
	if stream != null and not silent():
		_get_box()._start.call_deferred(id, stream, heard_at(at), pitch)


## Starts a tune of SndSong.NAMES (or one given with add) and fades out the one before. The same tune plays on.
static func music(id: String, fade: float = 0.5) -> void:
	if id == tune:
		return
	SndBand.stop(fade)
	tune = id
	counts[id] = counts.get(id, 0) + 1
	var stream := _stream(SONG + id if SndSong.NAMES.has(id) else id)
	if stream != null and not silent():
		_get_box()._cross.call_deferred(stream, fade)


static func stop_music(fade: float = 0.5) -> void:
	SndBand.stop(fade)
	tune = ""
	if _box != null:
		_box._cross.call_deferred(null, fade)


## Turns the music down for a moment, for a big blow or a line of talk.
static func duck(db: float = -9.0, seconds: float = 0.5) -> void:
	if not silent():
		_get_box()._dip.call_deferred(db, seconds)


static func count(id: String) -> int:
	return counts.get(id, 0)


static func forget_counts() -> void:
	counts.clear()


## A sound of the game's own, made with SndChip or loaded.
static func add(id: String, stream: AudioStream, db: float = 0.0) -> void:
	_read_levels()
	_streams[id] = stream
	_streams[SONG + id] = stream
	_levels[id] = db


static func has(id: String) -> bool:
	return _stream(id, false) != null


## Volume 0..1 of "Music", "Sfx" or "Master", as a slider shows it.
static func set_volume(bus: String, volume: float) -> void:
	_make_buses()
	var i := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(volume * volume, 0.0001)))
	AudioServer.set_bus_mute(i, volume <= 0.0)


static func volume(bus: String) -> float:
	_make_buses()
	var i := AudioServer.get_bus_index(bus)
	return 0.0 if AudioServer.is_bus_mute(i) else sqrt(db_to_linear(AudioServer.get_bus_volume_db(i)))


## A place in the game -> where the ear of the window must have it. `view`: the picture it is in, else that of the group PICTURE.
static func heard_at(at: Variant, view: Viewport = null) -> Variant:
	if at is Node2D or at is Node3D:
		view = at.get_viewport()
		at = at.global_position
	var window := (Engine.get_main_loop() as SceneTree).root
	if at is Vector2 and view == null:
		view = window.get_tree().get_nodes_in_group(PICTURE).pop_back()
	if not at is Vector2 or view == null or view == window:
		return at
	var share: Vector2 = view.get_canvas_transform() * at / view.get_visible_rect().size          # 0..1 across the picture
	return window.get_canvas_transform().affine_inverse() * (share * window.get_visible_rect().size)


## A player for the bus of the effects: "flat", "2d" or "3d".
static func make_player(kind: String) -> Node:
	var player: Node
	match kind:
		"2d":
			player = AudioStreamPlayer2D.new()
			player.panning_strength = 0.6
		"3d":
			player = AudioStreamPlayer3D.new()
			player.unit_size = 9.0
			player.panning_strength = 0.6
		_: player = AudioStreamPlayer.new()
	player.bus = "Sfx"
	return player


## Puts a player where heard_at() says.
static func put(player: Node, at: Variant) -> void:
	if at != null:
		player.position = at
	if at is Vector2:
		player.max_distance = maxf(REACH, (Engine.get_main_loop() as SceneTree).root.get_visible_rect().size.x * 1.25)


static func silent() -> bool:
	return DisplayServer.get_name() == "headless" and not always


static func _make_buses() -> void:
	for bus in BUSES:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	for i in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0, i) is AudioEffectHardLimiter:
			return
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = CEILING
	AudioServer.add_bus_effect(0, limiter)


static func _stream(id: String, complain: bool = true) -> AudioStream:
	_read_levels()
	if not _streams.has(id):
		var song := id.begins_with(SONG) or SndSong.NAMES.has(id) and not SndFx.ALL.has(id)
		var path := SndSong.path(id.trim_prefix(SONG)) if song else SndFx.path(id)
		if id.begins_with("call_"):
			path = CALLS + id + ".ogg"
			_streams[id] = SndBank.recording(path)
			if _streams[id] == null:
				push_warning("SndBox: %s is not there, a mouth by maths calls instead. next: studio.gd -- add announcer" % path)
				_streams[id] = SndTalk.stream(id.trim_prefix("call_").replace("_", " ") + "!", {"voice": "giant", "speed": 5.5})
			_levels[id] = -3.0
		elif ResourceLoader.exists(path):
			_streams[id] = load(path)
			if song:
				SndChip.loop_whole(_streams[id])
		elif complain:
			push_error("SndBox: there is no sound '%s'" % id)
	return _streams.get(id)


## Has its own flag: a game may add its own sound before the first ready one is played.
static func _read_levels() -> void:
	if not _levels_read:
		_levels_read = true
		_levels.merge(JSON.parse_string(FileAccess.get_file_as_string(SndFx.FOLDER + "levels.json")))


static func _get_box() -> SndBox:
	if not is_instance_valid(_box):
		_make_buses()
		_box = SndBox.new()
		_box.name = "SndBox"
		_box.process_mode = Node.PROCESS_MODE_ALWAYS
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_box)
	return _box


func _start(id: String, stream: AudioStream, at: Variant, pitch: float) -> void:
	if _played.get(id, -1) == Engine.get_physics_frames():
		return
	_played[id] = Engine.get_physics_frames()
	var player := _player("2d" if at is Vector2 else "3d" if at is Vector3 else "flat")
	player.stream = stream
	player.volume_db = _levels.get(id, 0.0)
	player.pitch_scale = 1.0 + _rng.randf_range(-pitch, pitch)
	put(player, at)
	player.play()


## A free player of a pool, or the one that started longest ago. Players are made when first needed.
func _player(kind: String) -> Node:
	var pool: Array = _pools.get_or_add(kind, [])
	var free := pool.find_custom(func(p: Node) -> bool: return not p.playing)
	if free >= 0 or pool.size() == VOICES:
		var used: Node = pool.pop_at(maxi(free, 0))
		pool.append(used)
		return used
	var player := make_player(kind)
	add_child(player)
	pool.append(player)
	return player


func _cross(stream: AudioStream, fade: float) -> void:
	if _duck != null:
		_duck.kill()                # it would pull on a tune that is on its way out
	for old in _music:
		var t := create_tween()
		t.tween_property(old, "volume_db", SILENT_DB, maxf(fade, 0.01))
		t.tween_callback(old.queue_free)
	_music.clear()
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.bus = "Music"
	player.stream = stream
	player.volume_db = MUSIC_DB
	add_child(player)
	player.play()
	_music.append(player)


func _dip(db: float, seconds: float) -> void:
	if _music.is_empty():
		return
	if _duck != null:
		_duck.kill()
	_duck = create_tween()
	_music[0].volume_db = MUSIC_DB + db
	_duck.tween_interval(seconds)
	_duck.tween_property(_music[0], "volume_db", MUSIC_DB, 0.4)
