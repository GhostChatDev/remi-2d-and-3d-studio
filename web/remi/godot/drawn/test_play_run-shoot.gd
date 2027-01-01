extends TestKit
## Bots play the drawn roof with the buttons of a player, from the title to the light. The first walks the way that Remi Game Studio found (way.json), past
## kettles who see nobody and a big one that sleeps on: that has to work. Red after a change of the roof or of the jump: the way can not be gone any more.
## Draw it easier, or open remi.json in Remi Game Studio again: it finds a new way and saves it.
## The second goes the same way and shoots at whoever sees it, three goes. How hard a roof is, is a matter of taste: when it wins none of them, that is only told.

const MOST: int = 60 * 120              # steps for one go

var game: GameMain
var walker: WayBot
var shooter: ShootBot = null            # with him: he says what to press while somebody is there
var _fought: int = 0                    # steps since the last blow that told, while somebody is there
var _left: int = 0                      # steps in which he leaves alone whom he can not reach
var _hurt: int = 0


func run() -> void:
	game = load("res://game/main.tscn").instantiate()
	root.add_child(game)
	await frames(30)
	check(game.mode == GameMain.Mode.TITLE and game.room.hero.position == game.room.map.spawn("P"), "the title waits, the hero behind it too")
	await tap("act_jump")
	check(game.mode == GameMain.Mode.PLAY and (game.room.hero as GameGunner).did.is_empty(), "jump starts the game, and only that")
	await frames(60)
	check(game.mode == GameMain.Mode.PLAY and not game.room.reached(), "standing still wins nothing")

	var way: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/way.json"))
	check(not way.is_empty(), "somebody found a way over this roof (if not: open remi.json in Remi Game Studio, it looks for one)")
	var room := game.room as GameRoof
	room.quiet = true
	for foe in room.foes:
		foe.data = foe.data.merged({"sight": -1}, true)
	walker = WayBot.new(room, way)
	walker.fights = false
	print(await _go())
	check(game.mode == GameMain.Mode.WON, "it reaches the light within two minutes, past foes who see nobody")
	for what in GameData.WAY_NEEDS:
		check(walker.seen.has(what), "the way needs '%s' (if it no longer shall: take that out of WAY_NEEDS in game/data.gd)" % what)
	for i in 120:                           # he may have touched it high in the air
		await frames(1)
		if game.room.hero.state().clip == "cheer":
			break
	check(game.room.hero.state().clip == "cheer", "and he dances there")
	await tap("act_jump")
	check(game.mode == GameMain.Mode.PLAY and game.room.foes_left() == game.room.foes.size() and game.room.coins.has() == 0, "jump starts it again from the beginning")

	var told := PackedStringArray()
	SndBox.forget_counts()
	for go in 3:                            # as a person: who falls, tries again
		game.start()
		await frames(20 + go * 23)
		walker = WayBot.new(game.room, way)
		walker.fights = false
		shooter = ShootBot.new(game.room)
		told.append(await _go())
		if game.mode == GameMain.Mode.WON:
			check(SndBox.count("gun") > 0 and SndBox.count("level_up") > 0, "shooting it wins against everybody on the roof too, in go %d: %s" % [go + 1, told[-1]])
			return
	print("NOT CHECKED: a plain bot wins none of three goes against the %d foes of this roof. Is it too hard? Try it yourself. %s" % [game.room.foes.size(), " | ".join(told)])


## A whole flight is never broken off: he would fall where the way does not come by.
func _press() -> int:
	if shooter == null or walker._playing:
		return walker.think()
	_left -= 1
	var out := shooter.fights()
	var room := game.room as GameRoof
	var health := 0
	for f: Variant in room.foes + [room.boss]:
		health += f.hp if is_instance_valid(f) else 0
	_fought = 0 if out < 0 or health != _hurt else _fought + 1
	_hurt = health
	if _fought > 400:
		_left = 300
		_fought = 0
	return out if out >= 0 and _left <= 0 else walker.think()


func _go() -> String:
	var hero := game.room.hero
	hero.control = _press
	for i in MOST:
		await physics_frame
		if game.mode != GameMain.Mode.PLAY:
			break
	return "%s after %.1f s, health %d of %d, at %s on the way to %s, did %s" % [GameMain.Mode.find_key(game.mode), walker.steps / 60.0,
		hero.hp, hero.feel.max_hp, hero.position, walker.marks[walker.at], (shooter.seen if shooter != null else walker.seen).keys()]
