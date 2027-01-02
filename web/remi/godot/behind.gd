class_name RemiBehind
extends Node
## A second room behind the scenes, built from any choices, while the room of the person goes on untouched. eyes.gd looks at it and plays in it.
## How: all rooms share a few things (who is solid, who the hero is, the numbers of GameData, the sounds). _cross() takes all of them out and puts ours in, and back
## again before anybody draws or moves. Between two _cross() stands only one call: if something breaks in there, the way back is gone all the same.
## A new thing that rooms share (a static var in a kit or a starter that changes while one plays) has to be written into _shared: tests/godot/test_eyes.gd counts them.

const STEP: float = 1.0 / 60.0
const NUMBER: int = 7                  # of the road that is looked at: always the same one, or two looks could not be compared

var game: RemiBridge
var inside: bool = false               # ours is in: nobody may wait for anything now
var _shared: Array                     # [whose, [names]]
var _other: Array = []                 # their values on the other side, in the same order
var _met: Array[Callable] = []         # who listens there for new nodes
var _stage: SubViewport                # with the second room
var _sheet: Dictionary = {}            # the hero of another game than the one that runs, painted for this look alone
var _calls: Array[Callable] = []       # what moves in the second room, in its order
var _new: bool = true                  # somebody came or went: the list has to be made anew
var _bare: bool = false                # the rules alone, nothing for the eye
var _frozen: int = 0                   # steps that everybody still waits after a blow
var _slowly: PackedByteArray = []      # slow motion that somebody asked for: which steps run
var _slow_at: int = 0                  # how far it is
var _bots: Array = []                  # the hero only borrows them
var _choices: Dictionary = {}          # of the game that is looked at


## Sounds for nobody.
class DeafBox extends SndBox:
	func _start(_id: String, _stream_: AudioStream, _at: Variant, _pitch: float) -> void: pass
	func _cross(_stream_: AudioStream, _fade: float) -> void: pass
	func _dip(_db: float, _seconds: float) -> void: pass


class DeafLayers extends SndLayers:
	func _hear(_actor: Node, _what: String, _how: Dictionary, _style: Dictionary) -> void: pass
	func _lay(_event: String, _how: Dictionary, _at: Variant, _touch: int, _actor: Node, _style: Dictionary = {}) -> void: pass


func _init(of: RemiBridge) -> void:
	game = of
	process_mode = Node.PROCESS_MODE_ALWAYS
	_shared = [
		[ActWorld, ["maps", "solids", "actors", "hero", "camera"]], [ActBox, ["all"]], [ActShots, ["current"]], [ActJuice, ["current", "calm"]],
		[ActStep, ["_from", "_until", "_slow_from", "_slow"]], [FxFeel, ["_off"]], [FxWind, ["base", "_blows"]], [FxCamera, ["rumbled"]],
		[SndBox, ["_box", "counts"]], [SndLayers, ["_me", "history", "_last"]], [SndBand, ["_me", "history"]], [SprSheet, ["_open"]],
		[GameData, ["HERO", "FEEL", "HINTS", "PICTURE", "FOE", "PLACE", "ROOM", "WORDS", "BLOW", "SHAKE", "THINGS", "WEAPON", "INK"]],
		[GameKitchen, ["TIMES", "ARM"]], [GameRoad, ["MANY"]], [GameRun, ["best", "number", "knows"]], [GameRoof, ["again"]], [GameHalls, ["TIMES"]], [GameCastle, ["again"]], [GameBout, ["RIVAL", "TIMES", "SEEN"]], [GameRing, ["number", "level"]], [GameRoom, ["rows"]], [GameCast, ["playing"]], [GameComfort, ["easy", "_owed"]], [game, ["room", "mine", "kind"]],
	]


# --- the way behind the scenes and back -------------------------------------------------------------------------------------------

func _cross() -> void:
	var i := 0
	for s: Array in _shared:
		for name_: String in s[1]:
			var was: Variant = (s[0] as Object).get(name_)
			(s[0] as Object).set(name_, _other[i])
			_other[i] = was
			i += 1
	var ears: Array[Callable] = []               # an FxFeel listens to everybody who comes, also in another room
	for c: Dictionary in get_tree().node_added.get_connections():
		if (c.callable as Callable).get_object() is FxFeel:
			ears.append(c.callable)
			get_tree().node_added.disconnect(c.callable)
	for c in _met:
		if c.is_valid():
			get_tree().node_added.connect(c)
	_met = ears
	inside = not inside
	if inside:
		get_tree().node_added.connect(_came)
	else:
		get_tree().node_added.disconnect(_came)


func _came(_n: Node) -> void:
	_new = true


## What a world is before anything stands in it.
func _nothing() -> void:
	_other = []
	_met = []
	for s: Array in _shared:
		for name_: String in s[1]:
			var v: Variant = (s[0] as Object).get(name_)
			if v is Array or v is Dictionary:
				v = v.duplicate()
				v.clear()
			elif v is Object:
				v = null
			elif v is PackedByteArray:
				v = PackedByteArray()
			_other.append(v)


# --- the second room --------------------------------------------------------------------------------------------------------------

## Builds the room of these choices behind the scenes. bare: for the test player, without anything that is only for the eye.
func _open(bare: bool) -> void:
	_bare = bare
	var book := _book(str(_choices.get("kind", "side-action")))
	_nothing()
	_other[_at(SprSheet, "_open")] = SprSheet._open.duplicate()
	var dressed: bool = _choices.hero == game.mine.hero and _choices.moves == game.mine.moves
	_cross()
	_furnish(book, dressed)
	_cross()


func _furnish(book: Dictionary, dressed: bool) -> void:
	var c := _choices
	ActStep.reset()
	ActJuice.calm = true                          # no shake, no flash, and no push for the hands of whoever plays now
	FxFeel._off["rumble"] = true
	SndBox._box = DeafBox.new()
	SndLayers._me = DeafLayers.new()
	GameRun.best = 1000000                        # nobody comes farther: so none of this is ever kept as his best
	GameRun.number = NUMBER
	game.mine = c
	game.kind = c.get("kind", "side-action")
	var data: Object = GameData
	for key: String in book:
		data.set(key, book[key])
	GameData.HERO = book.HERO.duplicate(true)
	GameData.WEAPON = game.limits.arm(c.hero)
	GameKitchen.ARM = game.limits.gun_of(c.hero)
	GameData.INK = game.limits.ink(c.hero)
	GameData.FEEL = {"blade": game.limits.all.heroes[c.hero.look].blade, "ghost": game.limits.all.heroes[c.hero.look].ghost, "signature": []}
	var n: Dictionary = game.limits.numbers(c.feel)
	for key: String in n:
		if key in ["BLOW", "SHAKE"]:
			data.set(key, n[key])
		else:
			GameData.HERO[key] = n[key]
	GameData.ROOM.assign(c.room)
	GameData.THINGS = c.get("things", [])
	GameKitchen.TIMES = game.limits.times(c.gun) if c.has("gun") else {"power": 1.0, "rate": 1.0, "kick": 1.0, "sparks": 1.0, "boss": 1.0}
	GameHalls.TIMES = game.limits.times(c.halls, game.limits.all.games.castle.halls) if c.has("halls") else {"wings": 1.0, "foes": 1.0, "harm": 1.0, "flyers": 1.0}
	GameRing.number = NUMBER
	GameRing.level = 0
	GameBout.TIMES = {"health": 1.0, "harm": 1.0, "clock": 1.0, "stage": 1.0}
	if c.has("bout"):
		game._bout(c)
	GameRoad.MANY = game.limits.many(c.road) if c.has("road") else {"foes": 1.0, "boxes": 1.0, "spikes": 1.0, "holes": 1.0, "coins": 1.0}
	if not dressed:
		_dress(c.hero)
	_stage = SubViewport.new()
	_stage.size = GameData.PICTURE
	_stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_stage.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_stage.snap_2d_transforms_to_pixel = true
	_stage.handle_input_locally = false
	_stage.set("disable_3d", true)                # by its word, as in bridge.gd
	_stage.process_mode = Node.PROCESS_MODE_DISABLED      # nobody but us lets it go on
	add_child(_stage)
	var world := Node2D.new()
	world.hide()                                  # until somebody wants a picture
	_stage.add_child(world)
	var room := game._room()
	game.room = room
	room.hero.control = func() -> int: return 0
	room.camera.size = GameData.PICTURE
	world.add_child(room)
	room.camera.make_current()
	room.camera.follow(room.hero)
	_new = true
	_frozen = 0
	_slowly = []
	if _bare:
		FxFeel.of(room.hero).free()
		return
	game._paint_place()
	for l: Dictionary in room.place.layers if not room is GameRun and not room is GameRing else []:
		if l.has("hang"):
			l.node.things.assign(l.node.things.filter(game._holds))


## Where the value of this name lies in _other.
func _at(whose: Object, name_: String) -> int:
	var i := 0
	for s: Array in _shared:
		if s[0] == whose:
			return i + (s[1] as Array).find(name_)
		i += (s[1] as Array).size()
	return -1


## The numbers that a kind of game brings along, as bridge.gd lays them (_lay).
func _book(kind: String) -> Dictionary:
	var own: Dictionary = game._own if not game._own.is_empty() else {"HERO": GameData.HERO, "FOE": GameData.FOE, "WORDS": GameData.WORDS, "PLACE": GameData.PLACE, "PICTURE": GameData.PICTURE}
	if game.KINDS.has(kind):
		own = (load(game.KINDS[kind].path_join("data.gd")) as GDScript).get_script_constant_map().merged({"PLACE": game.KINDS[kind].path_join("place")}, true)
	return {"HERO": own.HERO, "FOE": own.FOE, "WORDS": own.WORDS, "PLACE": own.PLACE, "PICTURE": own.PICTURE}


## The hero of another game: a sheet and colours of his own, for one sheet has room for one hero only. His own moves he shows only in the game that runs.
func _dress(hero: Dictionary) -> void:
	var key: String = game._hero_of(hero.look, game.mine.get("kind", "side-action"))
	SprSheet._open.erase(game.hero_at(key))
	_sheet = game._open(key)
	(_sheet.paint as ShaderMaterial).set_shader_parameter("tones", game._tones(_sheet))
	(_sheet.view as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
	SprSheet._open[game.HERO_ART] = _sheet.sheet


## Away with the second room.
func _clear() -> void:
	if _other.is_empty():
		return
	_cross()
	_away()
	_cross()
	_other = []


func _away() -> void:
	_bots = []
	_calls = []
	if is_instance_valid(_stage):
		_stage.free()
	_stage = null
	if not _sheet.is_empty():
		(_sheet.view as SubViewport).free()
		_sheet = {}
	SndBox._box.free()
	SndLayers._me.free()


## One step of everybody there, in the order of the engine. The clock of the engine stands still meanwhile, so the freeze after a blow and slow motion are counted here:
## for ActStep it is this very step that waits.
func _step() -> void:
	if _new:
		_new = false
		_list()
	var now := Engine.get_physics_frames()
	ActStep._from = now - 1 if _frozen > 0 else -1
	ActStep._until = now if _frozen > 0 else -1
	ActStep._slow = _slowly
	ActStep._slow_from = now - 1 - _slow_at
	for c in _calls:
		if c.is_valid() and not (c.get_object() as Node).is_queued_for_deletion():
			c.call(STEP)
	for c in _calls:                          # gone at the end of this step, not of this frame
		if c.is_valid() and (c.get_object() as Node).is_queued_for_deletion():
			c.get_object().free()
	_frozen = maxi(_frozen - 1, ActStep._until - now)
	_slow_at = 0 if ActStep._slow_from == now else _slow_at + 1      # asked for in this step: it begins with the next
	_slowly = ActStep._slow if _slow_at < ActStep._slow.size() else PackedByteArray()
	ActStep.reset()


func _list() -> void:
	var all: Array = []
	for n: Node in [game.room] + game.room.find_children("*", "", true, false):
		if n.is_physics_processing() and n.get_script() != null and n.has_method("_physics_process") and not (_bare and (n is StgRoom or n is ActJuice or n is GameSteam)):
			all.append([n.process_physics_priority, all.size(), Callable(n, "_physics_process")])
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	_calls.assign(all.map(func(a: Array) -> Callable: return a[2]))
