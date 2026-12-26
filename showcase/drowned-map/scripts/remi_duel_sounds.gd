class_name RemiDuelSounds
extends Node
## What a duel sounds like: the clack that climbs with a chain, the dull block, the ward of a foe and its bright one, three low warnings, a balance that breaks, the final stroke.
##   RemiDuelSounds.listen(hero)          once; it hears every foe by itself. Loudness and how they are made: data/duel_sounds.json, files: sounds_duel/

const HIGHEST: int = 6                     # repel_1 to repel_6

const PARTS: Dictionary = {"slash": ["slash_1", "slash_2", "slash_3"], "slash_big": ["slash_big_1", "slash_big_2"], "cut": ["cut"], "gust": ["gust"],
	"tide": ["tide_1", "tide_2", "tide_3"], "tide_big": ["tide_big_1", "tide_big_2"], "frost_cut": ["frost_cut"]}

var hero: CmbHero
var home: String


static func listen(who: CmbHero) -> RemiDuelSounds:
	var me := RemiDuelSounds.new()
	me.hero = who
	me.home = (me.get_script() as Script).resource_path.get_base_dir().get_base_dir()
	me._load()
	who.repelled.connect(me._repelled)
	who.guarded.connect(func(_hit: Dictionary) -> void: me.play("block"))
	who.guard_broke.connect(func() -> void: me.play("guard_breaks"))
	who.answered.connect(func(what: String, _foe: CmbFoe, _at: Vector2) -> void: me.play(what + "_answer"))
	who.camera_wish.connect(func(what: String, _at: Vector2, _steps: int) -> void: me.play("final_wind" if what == "final_stroke" else ""))
	who.final_stroke.connect(func(_foe: CmbFoe) -> void: me.play("final"))
	who.woke.connect(func() -> void: me.play("woken"))
	who.add_child(me)
	return me


func _load() -> void:
	var book: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(home + "/data/duel_sounds.json"))
	for id: String in book.noises:
		var file := "%s/sounds_duel/%s.ogg" % [home, id]
		if ResourceLoader.exists(file):
			SndBox.add("duel_" + id, load(file), float(book.noises[id].db))
	for part: String in PARTS:                    # the strokes of data/sounds.json, styles: another brother each time
		var brothers: Array = PARTS[part].map(func(id: String) -> String: return "%s/sounds_duel/%s.ogg" % [home, id]).filter(func(f: String) -> bool: return ResourceLoader.exists(f)).map(func(f: String) -> Resource: return load(f))
		if not brothers.is_empty():
			SndLayers.add(part, brothers, float(book.noises[PARTS[part][0]].db))


func _enter_tree() -> void:
	get_tree().node_added.connect(_meets)
	for f in CmbFoe.all:
		_meets(f)


func _exit_tree() -> void:
	get_tree().node_added.disconnect(_meets)


func _meets(n: Node) -> void:
	if not n is CmbFoe or n.is_connected("warded", _warded):
		return
	n.connect("warded", _warded)
	n.connect("opened", func(foe: CmbFoe) -> void: play("foe_breaks", foe))
	n.connect("danger_shown", func(foe: CmbFoe, what: String, _steps: int) -> void: play("warn_" + what, foe))


## Hardly any other pitch from one time to the next: the ladder of a chain must be heard.
func play(id: String, where: Variant = null) -> void:
	if id != "" and SndBox.has("duel_" + id):
		SndBox.play("duel_" + id, where if where != null else hero, 0.01)


func _repelled(hit: Dictionary, chain: int, _at: Vector2) -> void:
	play("repel_last" if chain >= 3 and hit.get("last", false) else "repel_%d" % mini(chain, HIGHEST))


func _warded(foe: CmbFoe, _count: int, bright: bool, _at: Vector2) -> void:
	play("ward_bright" if bright else "ward", foe)
