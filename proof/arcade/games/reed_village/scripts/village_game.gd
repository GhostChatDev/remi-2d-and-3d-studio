class_name VillageGame
extends Node
## Reed Village, the example of the kit tale: a street with six people, reeds with nibblers, an old ferry; three jobs that can be finished.
##   godot --path proof/arcade res://games/reed_village/main.tscn
## All of the adventure is in data/ (people, talks, jobs, things, rooms, words). This file only joins it to the fighting of the kit combo.
## Is the data right?   godot --headless -s kit/tale/tools/tale.gd -- data=res://games/reed_village/data

const DATA: String = "res://games/reed_village/data"
const TALL: float = 240.0
const TILE: int = 64
const BESIDE: float = 0.4                # so many heroes beside the picture foes come in
const LIES: int = 110                    # steps from the last blow to the stone she wakes at
const MUSIC: Dictionary = {"landing": "town", "marsh": "town"}

var tale: TalGame
var screens: TalScreens
var view: ActPixelView
var s: CmbScene
var room: TalRoom
var tint: CanvasModulate
var _fight: String = ""                  # the group she fights
var _down: int = 0
var _armed: Dictionary = {}              # the numbers her combo list was made with


func _ready() -> void:
	ActInput.setup()
	TalSettings.read("reed_village")
	view = ActPixelView.new(Vector2i(1920, 1080))
	add_child(view)
	view.world.process_mode = Node.PROCESS_MODE_PAUSABLE
	tale = TalGame.new(TalBook.open(DATA))
	add_child(tale)
	for sentence in tale.book.told + tale.book.wrong_names:
		push_warning("Reed Village: " + sentence)
	screens = TalScreens.make(tale, is_fighting)
	screens.talk_above = true                # the people stand low in the picture
	add_child(screens)
	screens.chosen.connect(_chosen)
	screens.opened.connect(func(is_open: bool) -> void:
		if not is_open:
			_arm())
	tale.asks.connect(_asked)
	tale.healed.connect(func(n: int) -> void:
		if s != null:
			s.hero.heal(n))
	_title()


func _exit_tree() -> void:
	get_tree().paused = false
	ActStep.reset()


func _title() -> void:
	tale.now = TalGame.empty()
	_empty()
	view.world.add_child(VillagePicture.new(Color("#b98a5a"), 14))
	SndBox.music("town")
	screens.open("title")


## From the title: new, load or leave; from the settings: leave.
func _chosen(what: String, _slot: int) -> void:
	if what != "leave":
		return build()
	if tale.now.room == "":
		get_tree().change_scene_to_file(Launcher.MAIN)
		return
	if s.hero.st != "dead" and not is_fighting():
		tale.slots.save(tale.slots.slot, true)
	screens.close()
	_title()


func _asked(what: String, id: String) -> void:
	if what == "go":
		_go(id.get_slice(" ", 0), id.get_slice(" ", 1))


func _go(to: String, letter: String) -> void:
	tale.enter(to, letter)
	tale.slots.save(tale.slots.slot, true)
	build()


# --- a room ----------------------------------------------------------------------------------------------------------------------------------------

func _empty() -> void:
	if s != null:
		s.clear()
		s = null
	room = null
	_fight = ""
	_down = 0
	for c in view.world.get_children():
		c.free()


## The room she is in now, from world.json: map, hero, companion, things.
func build() -> void:
	_empty()
	var of: Dictionary = tale.book.rooms[tale.now.room]
	var map := TalRoom.map_of(tale, TILE)
	map.colours = VillagePicture.GROUND
	map.spawns["P"] = [map.spawn(tale.now.letter)]
	view.world.add_child(VillagePicture.new(Color(str(tale.book.areas[of.area].colour)), map.rows - 3))
	tint = CanvasModulate.new()
	view.world.add_child(tint)
	s = CmbScene.make(view.world, map, {"list": _list(), "tall": TALL, "seed": tale.now.day})
	SndLayers.listen(s.hero)
	s.hero.control = screens.buttons
	s.hero.died.connect(func() -> void: _down = LIES)
	s.mote.quiet.assign(CmbMote.SAYS.keys())            # on the way she speaks out of remarks.json
	s.crowd.beaten.connect(_beaten)
	room = TalRoom.make(tale, screens, map, TALL)
	room.hero = func() -> Vector2: return s.hero.position
	room.may = func() -> bool: return s.hero.on_floor and s.hero.st in ["stand", "crouch"]
	room.goes.connect(_go, CONNECT_DEFERRED)        # later, for this room goes away by it
	room.meets.connect(_meets)
	view.world.add_child(room)
	_health()
	SndBox.music(MUSIC.get(of.area, "town"))


## Her combo list with the numbers of level and gear in it.
func _list() -> CmbList:
	_armed = tale.fight()
	var list := CmbList.open()
	TalLevels.arm(list.data, _armed)
	return list


## After a screen was shut: other gear, other points. A new list would fill her spin and choose the first spark: both stay as they were.
func _arm() -> void:
	if s == null or s.hero.st == "dead":
		return
	if tale.fight() != _armed:
		var meter := s.hero.spin.meter
		var spark := s.hero.spark_kind
		s.hero.takes(_list(), TALL)
		s.hero.spin.meter = meter
		s.hero.spark_kind = spark
		s.sparks.learn(s.hero.list, TALL)
	_health()


## How much she has and can have is told by the tale, not by the combo list.
func _health() -> void:
	s.hero.feel.max_hp = tale.most_health()
	s.hero.hp = clampi(tale.now.health, 1, s.hero.feel.max_hp)


## As long as she lies there nobody talks to her either.
func is_fighting() -> bool:
	return room != null and (room.is_fighting() or _down > 0)


func _physics_process(_delta: float) -> void:
	if s == null:
		return
	if s.hero.feel.max_hp != tale.most_health():
		s.hero.feel.max_hp = tale.most_health()
	tale.now.health = maxi(s.hero.hp, 0)
	tint.color = Color.WHITE.lerp(Color("#5c6796"), tale.dark() * 0.85)
	if _down > 0:
		_down -= 1
		if _down == 0:
			_wake()


# --- fights ----------------------------------------------------------------------------------------------------------------------------------------

## They come in from both sides of the picture. What they are called in the fight and how strong they are: foes.json.
func _meets(letter: String, group: Dictionary, at: Vector2) -> void:
	_fight = letter
	s.crowd.turns = group.turns
	var places := _out_of_sight()
	for i: int in group.who.size():
		var id: String = group.who[i]
		var foe: Dictionary = tale.book.foes[id]
		var over: Dictionary = (foe.over as Dictionary).duplicate()
		over.damage = TalLevels.hurt(int(over.get("damage", 6)), tale.fight().less)
		var n := places.size()
		var behind := TALL * 0.5 * (i / n) * signf(places[i % n] - s.hero.position.x)
		var place := _on_ground(places[i % n] + behind, at.y)
		for f in s.crowd.call_wave([foe.fights_as], view.world, TALL, [place], over):
			SndLayers.listen(f, {"as": "foe"})
			f.died.connect(func(_f: ActFoe) -> void: tale.beat(id))
	SndBox.play("warn")
	SndBox.music("blade")


## Left and right of the picture, so that nobody appears out of nothing; at the end of a room only one of the two, in a small room the farther end.
func _out_of_sight() -> Array[float]:
	var wide: float = s.map.cols * TILE
	var middle := clampf(s.hero.position.x, 960.0, wide - 960.0)
	var out: Array[float] = []
	for x: float in [middle + 960.0 + BESIDE * TALL, middle - 960.0 - BESIDE * TALL]:
		if x > 2 * TILE and x < wide - 2 * TILE:
			out.append(x)
	if out.is_empty():
		out.append(2.0 * TILE if s.hero.position.x > wide * 0.5 else wide - 2.0 * TILE)
	return out


## Inside the room, and on a step rather than in it.
func _on_ground(x: float, y: float) -> Vector2:
	var at := Vector2(clampf(x, 1.5 * TILE, (s.map.cols - 1.5) * TILE), y)
	while at.y > TILE and s.map.kind(int(at.x / TILE), int((at.y - 1.0) / TILE)) == ActMap.SOLID:
		at.y -= TILE
	return at


func _beaten() -> void:
	if _fight == "":
		return
	room.beaten(_fight)
	_fight = ""
	SndBox.music(MUSIC.get(tale.book.rooms[tale.now.room].area, "town"))


## Nothing is lost by a fall: she wakes at the last stone, whole.
func _wake() -> void:
	var stone: String = tale.now.stones[-1] if not tale.now.stones.is_empty() else "%s.%s" % [tale.book.book.start.room, tale.book.book.start.letter]
	tale.now.health = tale.most_health()
	_go(stone.get_slice(".", 0), stone.get_slice(".", 1))
