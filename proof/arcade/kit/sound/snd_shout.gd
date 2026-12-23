class_name SndShout
extends RefCounted
## The voice of a fighter: a short breath for a light blow, a shout for a heavy one, a cry when struck, a last one at the end.
##   SndShout.listen(hero, "mara")                 hears the signal moved(what, how) of any node (contract "Events"), beside SndLayers.listen
##   SndShout.listen(foe, "ogre", {"db": -3.0, "pitch": 0.9, "often": 0.5})
##   SndShout.shout("heavy", "mara", place)        by hand; kinds: light, heavy, hurt, hurt_big, die, and laugh for beasts
## People: mara, ines (women), tobin, bruno (men). Beasts: ogre, troll, giant. The recordings are the shelf item "voices"
## (`studio.gd -- add voices`); without it a throat by maths shouts instead, and says so. Never the same shout twice in a row, and nobody
## shouts at every small blow: that is what makes people switch the sound off.

const FOLDER: String = "res://art/shelf/voices/"
const THROATS: Dictionary = {"mara": [235.0, 1.17], "ines": [205.0, 1.12], "tobin": [135.0, 1.02], "bruno": [108.0, 0.96], "troll": [120.0, 0.8], "ogre": [80.0, 0.66], "giant": [56.0, 0.55]}     # Hz, size of the mouth
const KINDS: Dictionary = {                  # for the throat by maths: how high it starts and ends (half notes), s, vowels, push, how many
	"light": [3.0, -2.0, 0.17, "e", "a", 0.7, 4], "heavy": [6.0, -5.0, 0.42, "a", "o", 1.0, 4], "hurt": [7.0, -3.0, 0.3, "a", "e", 0.9, 4],
	"hurt_big": [9.0, -7.0, 0.55, "a", "o", 1.0, 3], "die": [8.0, -12.0, 1.1, "a", "u", 0.8, 3], "laugh": [2.0, -4.0, 0.9, "a", "a", 0.7, 2],
}
const OFTEN: Array[float] = [0.0, 0.35, 0.6, 1.0, 1.0]       # how often a blow of weight 1..4 is worth a shout
const GAP: int = 16              # steps between two shouts of one fighter; being struck does not wait
const DB: Dictionary = {"light": -10.0, "heavy": -4.0, "hurt": -5.0, "hurt_big": -3.0, "die": -2.0, "laugh": -4.0}      # beside the blows

static var history: Array[Dictionary] = []   # the last 40: {voice, kind, take, step, db}
static var _made: Dictionary = {}            # voice -> {kind: [streams]}
static var _last: Dictionary = {}
static var _told: bool = false


static func listen(actor: Node, voice: String = "mara", how: Dictionary = {}) -> void:
	if not actor.has_signal("moved"):
		push_error("SndShout: %s has no signal moved(what, how)" % actor)
		return
	voices(voice)                    # loaded now, not at the first blow
	var state := {"step": -999, "player": null}
	actor.connect("moved", func(what: String, more: Dictionary) -> void: _hear(actor, voice, what, more, how, state))


static func shout(kind: String, voice: String = "mara", at: Variant = null, how: Dictionary = {}) -> Node:
	var streams: Array = voices(voice).get(kind, [])
	if streams.is_empty():
		push_error("SndShout: %s has no '%s'. There is %s" % [voice, kind, ", ".join(voices(voice).keys())])
		return null
	var key := voice + kind
	var take: int = randi() % streams.size() if not _last.has(key) else (_last[key] + 1 + randi() % maxi(streams.size() - 1, 1)) % streams.size()
	_last[key] = take
	var db: float = DB.get(kind, -4.0) + how.get("db", 0.0) + randf_range(-1.5, 0.5)
	history.append({"voice": voice, "kind": kind, "take": take, "step": Engine.get_physics_frames(), "db": db})
	if history.size() > 40:
		history.pop_front()
	SndBox.counts["shout"] = SndBox.counts.get("shout", 0) + 1
	if SndBox.silent():
		return null
	SndBox._make_buses()
	var where: Variant = SndBox.heard_at(at)
	var player := SndBox.make_player("2d" if where is Vector2 else "3d" if where is Vector3 else "flat")
	player.stream = streams[take]
	player.volume_db = db + (SndLayers.MIDDLE if where is Vector2 else 0.0)
	player.pitch_scale = how.get("pitch", 1.0) * randf_range(0.97, 1.03)
	SndBox.put(player, where)
	player.finished.connect(player.queue_free)
	player.autoplay = true
	(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(player)
	return player


## All shouts of a voice: recorded, or by maths.
static func voices(voice: String) -> Dictionary:
	if _made.has(voice):
		return _made[voice]
	var out := {}
	var files := ResourceLoader.list_directory(FOLDER + voice)
	if files.is_empty() and DirAccess.dir_exists_absolute(SndBank.on_shelf(FOLDER + voice)):
		files = DirAccess.get_files_at(SndBank.on_shelf(FOLDER + voice))
	for file in files:
		if file.get_extension() == "ogg":
			out.get_or_add(file.get_basename().rstrip("0123456789").trim_suffix("_"), []).append(SndBank.recording(FOLDER + voice + "/" + file))
	if out.is_empty():
		if not _told:
			_told = true
			push_warning("SndShout: no recordings of '%s' in %s, a throat by maths shouts instead. next: studio.gd -- add voices; there are %s" % [voice, FOLDER, ", ".join(THROATS.keys())])
		out = _by_maths(voice)
	_made[voice] = out
	return out


static func _by_maths(voice: String) -> Dictionary:
	var out := {}
	var throat: Array = THROATS.get(voice, THROATS.mara)
	for kind: String in KINDS:
		var k: Array = KINDS[kind]
		out[kind] = range(k[6]).map(func(i: int) -> AudioStream:
			var s := SndChip.silence(k[2] + 0.03, 16000)
			var up: float = [0.0, 1.6, -1.4, 0.7][i]
			SndMouth.sing(s, 16000, {"len": k[2], "f0": throat[0] * pow(2.0, (k[0] + up) / 12.0), "f1": throat[0] * pow(2.0, (k[1] + up) / 12.0), "bend": 1.6 / k[2], "vowel": k[3], "vowel1": k[4], "size": throat[1],
				"push": k[5], "breath": 0.9, "rough": 0.25, "attack": 0.012, "release": k[2] * 0.5, "seed": i + 3})
			return SndChip.stream(SndChip.finish(s, 16000, 0.2), 16000))
	return out


static func _hear(actor: Node, voice: String, what: String, more: Dictionary, how: Dictionary, state: Dictionary) -> void:
	var weight: int = clampi(more.get("weight", 2), 1, 4)
	var kind := ""
	match what:
		"swing": kind = "heavy" if weight >= 3 else "light"
		"hurt": kind = "hurt_big" if weight >= 3 else "hurt"
		"die": kind = "die"
	var now := Engine.get_physics_frames()
	if kind == "" or (what == "swing" and (now - state.step < GAP or randf() > OFTEN[weight] * how.get("often", 1.0))):
		return
	if what != "swing" and is_instance_valid(state.player):
		state.player.queue_free()                # one throat, one shout: the pain takes the breath away
	state.step = now
	state.player = shout(kind, voice, actor if actor is Node2D or actor is Node3D else null, how.merged({"db": how.get("db", 0.0) + (2.0 if weight == 4 else 0.0)}, true))
