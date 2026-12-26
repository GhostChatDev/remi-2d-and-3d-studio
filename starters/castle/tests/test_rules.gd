extends TestKit
## What must stay true however the numbers in GameData change: the castle falls into rooms, each skill opens what was shut, nobody can be stuck, a seat
## heals and keeps, the foes are fair, the light wins. Pictures, blows, the place and the menu: test_base.gd. A whole game: test_play.gd.

## True: castle and jump come from somebody's drawing in Remi Studio, not from here. Then a skill that opens nothing is told, not red.
const OWN_ROOM: bool = false

var game: GameMain
var room: GameCastle
var hero: GameClimber
var held: int = 0


func run() -> void:
	GameMain.settings_file = "user://test_rules.cfg"
	DirAccess.remove_absolute(GameMain.settings_file)
	_data()
	_drawn()
	_rooms()
	_gates()
	game = load("res://game/main.tscn").instantiate()
	root.add_child(game)
	await _picture()
	await _doors()
	await _skills()
	await _seat()
	await _hints()
	await _foes()
	await _there()
	DirAccess.remove_absolute(GameMain.settings_file)


## A new castle, the buttons in `held`. alone: nobody else is there.
func _again(alone: bool = true, keep: bool = false) -> void:
	held = 0
	if not keep:
		GameCastle.again = {}
	game.start()
	room = game.room
	hero = room.hero
	hero.control = func() -> int: return held
	if alone:
		for f in room.foes:
			f.process_mode = Node.PROCESS_MODE_DISABLED
			f.hurt.on = false
	await frames(5)


func _data() -> void:
	var numbers := ActMap.problems(GameData.ROOM)
	check(numbers.is_empty(), "the castle can be read %s" % [numbers])
	check(GameData.feel().problems().is_empty(), "every blow is whole and every name in the chains exists %s" % [GameData.feel().problems()])
	check(ActPattern.problems(GameData.FOE.pattern).is_empty(), "one can see the walker's blow coming %s" % [ActPattern.problems(GameData.FOE.pattern)])
	for letter: String in GameHalls.FOES:
		check(ActPattern.problems(GameHalls.FOES[letter].pattern).is_empty(), "and what %s does %s" % [letter, ActPattern.problems(GameHalls.FOES[letter].pattern)])
	for letter: String in GameHalls.SKILLS:
		var what: Dictionary = GameHalls.SKILLS[letter]
		check(what.press.all(func(b: String) -> bool: return ActInput.ACTIONS.has(b)) and what.until in ["air", "wall", "dash", "floor"], "%s: its buttons exist, and it says which jump ends the hint" % what.name)


## Every sheet of ours is baked from its body as it is now, and has a picture for all that is asked of it.
func _drawn() -> void:
	for letter: String in GameHalls.FOES:
		var who: String = GameHalls.FOES[letter].look
		var body := DrwBody.open("res://game/%s_body.gd" % who)
		var art := SprSheet.open(GameGuard.art(who))
		check(body.problems().is_empty() and art.problems.is_empty() and art.made_from == body.mark(), "art/%s shows %s_body.gd as it is now (if not: bake it again) %s %s" % [who, who, body.problems(), art.problems])
		check(art.has(ActPattern.clip(GameHalls.FOES[letter].pattern)), "%s has a picture for what it does" % who)


## Small castles of a few signs: which cells are one room. And ours.
func _rooms() -> void:
	var made := func(opening: int, floor_: int) -> Array:
		var c := GameHalls.CELL
		var lines: Array[String] = []
		for y in c.y * 2:
			var line := ""
			for x in c.x * 2:
				var wall: bool = (x in [c.x - 1, c.x] and y % c.y >= opening) or (y in [c.y - 1, c.y] and x % c.x >= floor_)
				line += "#" if wall else "."
			lines.append(line)
		var m := ActMap.make(lines)
		var out := GameCastle.rooms_of(m)
		m.free()
		return out
	var c := GameHalls.CELL
	check(made.call(3, 3).size() == 4, "small openings are doors: four rooms")
	check(made.call(c.y, 3) == [Rect2i(0, 0, c.x * 2, c.y), Rect2i(0, c.y, c.x * 2, c.y)], "no wall between two cells: one wide room")
	check(made.call(3, c.x) == [Rect2i(0, 0, c.x, c.y * 2), Rect2i(c.x, 0, c.x, c.y * 2)], "no floor between two cells: one high room")
	check(made.call(c.y, c.x) == [Rect2i(0, 0, c.x * 2, c.y * 2)], "neither: one large room")
	var map := ActMap.make(GameData.ROOM, GameData.TILE)
	var all := GameCastle.rooms_of(map)
	var whole := all.reduce(func(sum: int, r: Rect2i) -> int: return sum + r.get_area(), 0) as int
	check(whole == map.cols * map.rows and all.all(func(a: Rect2i) -> bool: return all.all(func(b: Rect2i) -> bool: return a == b or not a.intersects(b))), "every sign of the castle belongs to one room: %d rooms" % all.size())
	map.free()


## With the curves of the real hero (reach.gd): without a skill the light can not be reached, each skill opens the way to the next, and nobody is ever stuck.
func _gates() -> void:
	var map := ActMap.make(GameData.ROOM, GameData.TILE)
	check(map.spawns.has("P") and map.spawns.has("G"), "the castle has a hero P and a light G")
	var reach := CastleReach.new(map)
	var top := func(move: String) -> float: return -Array(reach.arcs[move + "/0"]).reduce(func(y: float, at: Vector2) -> float: return minf(y, at.y), 0.0)
	var feel := GameData.feel()
	near(top.call("jump"), feel.jump_height, 1.5 * maxf(1.0, feel.jump_height / 138.0), "the jump is as high as the number")
	check(top.call("twice") > feel.jump_height * 0.95 + feel.air_jump_height * GameHalls.TIMES.wings * 0.9, "with wings he comes as high as both numbers together: %.0f px instead of %.0f" % [top.call("twice"), top.call("jump")])
	var start := reach.cell_of("P")
	var there: Array = GameHalls.SKILLS.keys().filter(func(l: String) -> bool: return map.spawns.has(l))
	var has: Array = []
	var stuck: Array = []
	while true:
		var free := reach.from(start, has)
		var next := there.filter(func(l: String) -> bool: return not l in has and free.has(reach.cell_of(l)))
		var goal: Vector2i = reach.cell_of(next[0] if not next.is_empty() else "G")
		var back := reach.toward(goal, has)
		stuck.append_array(free.keys().filter(func(cell: Vector2i) -> bool: return not back.has(cell)))
		if next.is_empty():
			check(free.has(goal), "with %s the light can be reached" % [has])
			if has.size() == there.size() and not OWN_ROOM:
				check(there.size() == GameHalls.SKILLS.size() and free.size() == reach.ways.size(), "and every place where one can stand: %d of %d" % [free.size(), reach.ways.size()])
			break
		_opens(not free.has(reach.cell_of("G")), "with %s the light is still shut" % [has])
		has.append(next[0])
		var more := reach.from(start, has).size()
		_opens(more > free.size(), "%s opens %d places more" % [GameHalls.SKILLS[next[0]].name, more - free.size()])
	check(stuck.is_empty(), "wherever he goes, the way to the next thing is open: nobody is stuck %s" % [stuck.slice(0, 5)])
	var wide := all_doors(map)
	check(wide.is_empty(), "every door is as high and as wide as he is %s" % [wide])
	map.free()


func _opens(right: bool, what: String) -> void:
	if OWN_ROOM and not right:
		print("NOT CHECKED: %s. That is no longer so in this castle" % what)
	else:
		check(right, what)


## Openings between rooms that he does not fit through: [cell, how many signs].
func all_doors(map: ActMap) -> Array:
	var out: Array = []
	var size := GameData.feel().size
	for r in GameCastle.rooms_of(map):
		if r.end.x < map.cols:
			var run := 0
			for y in range(r.position.y, r.end.y + 1):
				var open := y < r.end.y and map.kind(r.end.x - 1, y) == ActMap.AIR and map.kind(r.end.x, y) == ActMap.AIR
				if not open and run > 0 and run * map.tile < size.y and not OWN_ROOM:
					out.append([Vector2i(r.end.x, y - run), run])
				run = run + 1 if open else 0
	return out


func _picture() -> void:
	await _again()
	check(game.view.small.size == GameData.PICTURE and room.camera.view().size == GameData.PICTURE, "the picture has the size that GameData says")
	check(room.place.view == Rect2i(room.camera.corner, GameData.PICTURE), "the place behind fills it, wherever the camera is (if not: bake it again, see place.gd): %s" % room.place.view)
	check(game.view.fills, "the picture fills every window, not only those of a whole multiple of its size")
	for size: Vector2i in [GameData.PICTURE, Vector2i(640, 360)]:
		game.view.small.size = size
		check(Rect2(Vector2.ZERO, size).encloses(game.hud.menu_box()) and game.hud.menu_box().get_center().is_equal_approx(Vector2(size) * 0.5), "the menu stands in its middle")
	await _again()


## The picture stays in his room, slides into the next one, and the map in the corner knows where he has been.
func _doors() -> void:
	await _again()
	var rooms := room.camera.rooms
	check(room.seen.size() == 1 and room.seen.has(room.camera.room), "at the beginning he knows one room")
	if rooms.size() < 2:
		print("NOT CHECKED: doors. This castle is one room")
		return
	var from := room.camera.room
	var to := rooms.find_custom(func(r: Rect2i) -> bool: return r != rooms[from])
	hero.place(Vector2(rooms[to].get_center().x, rooms[to].end.y - GameData.TILE * 2))
	await frames(2)
	var there := Vector2(room.camera.corner)
	await frames(50)
	check(room.camera.room == to and room.seen.size() == 2, "in another room the map has one room more")
	check(Vector2(room.camera.corner) != there, "the picture slides there, it does not jump")
	var seen := room.camera.view().intersection(rooms[to])
	check(seen.size.x == mini(GameData.PICTURE.x, rooms[to].size.x) and seen.size.y == mini(GameData.PICTURE.y, rooms[to].size.y), "and shows only this room: %s of %s" % [room.camera.view(), rooms[to]])


## What he has not found he can not do; what he has found he can, at once, and the buttons are shown until he did it.
func _skills() -> void:
	for letter: String in GameHalls.SKILLS:
		await _again()
		if not room.lies.has(letter):
			print("NOT CHECKED: %s. It does not lie in this castle" % GameHalls.SKILLS[letter].name)
			continue
		var what: Dictionary = GameHalls.SKILLS[letter]
		check(not hero.feel.has(what.skill), "%s: he begins without" % what.name)
		hero.set_feel(GameData.feel())
		check(not hero.feel.has(what.skill), "%s: and other numbers give him none" % what.name)
		SndBox.forget_counts()
		hero.place(room.lies[letter])
		await frames(4)
		check(hero.feel.has(what.skill) and letter in hero.skills and not room.lies.has(letter) and SndBox.count("level_up") == 1, "%s: touched, his, gone, heard" % what.name)
		check(room.says.slice(0, 2) == [what.name, what.says], "%s: its words stand in the picture" % what.name)
		await frames(70)
		var hints := room.get_children().filter(func(n: Node) -> bool: return n is ActHint and not n.is_queued_for_deletion() and n.visible and n.actions == what.press)
		check(hints.size() == 1, "%s: the buttons are shown" % what.name)
		hero.set_feel(GameData.feel())
		check(hero.feel.has(what.skill), "%s: other numbers do not take it away" % what.name)
		hero.did[what.until] = true
		await frames(3)
		check(room.get_children().all(func(n: Node) -> bool: return not n is ActHint or n.is_queued_for_deletion() or n.actions != what.press), "%s: done once, the buttons are gone" % what.name)


## A seat gives back all health. Who falls wakes there, with his skills, his coins and his time; who begins again from the menu has nothing.
func _seat() -> void:
	await _again()
	if room.seats.is_empty():
		print("NOT CHECKED: a seat. There is none in this castle")
		return
	hero.hp = 1
	hero.learn("j")
	room.lies.erase("j")
	hero.place(room.seats[0])
	await frames(3)
	check(hero.hp == hero.feel.max_hp and room.seat == 0, "a seat gives back all health")
	if not room.coins.lie.is_empty():
		room.coins.lie.pop_back()
	var coins := room.coins.lie.size()
	var clock := game.clock
	hero.place(room.map.spawn("P"))
	hero.take({"damage": 999, "dir": 1})
	for i in 120:
		await physics_frame
		if game.mode == GameMain.Mode.LOST:
			break
	check(game.mode == GameMain.Mode.LOST, "no health left: lost")
	await _again(true, true)
	check(hero.position.distance_to(room.seats[0]) < 4.0 and hero.hp == hero.feel.max_hp, "he wakes on the seat")
	check(hero.skills == (["j"] as Array[String]) and not room.lies.has("j") and room.coins.lie.size() == coins and game.clock >= clock, "with his skill, his coins and his time")
	await _again(true, true)
	check(hero.position.distance_to(room.map.spawn("P")) < 4.0 and hero.skills.is_empty(), "begun again from the menu he starts at the door, without skills")


func _hints() -> void:
	await _again()
	for letter: String in GameData.HINTS:
		check(room.map.spawns.has(letter) and GameData.HINTS[letter].press.all(func(b: String) -> bool: return ActInput.ACTIONS.has(b)), "hint %s has its place in ROOM, and its buttons exist" % letter)


## Every foe warns, can be heard, hurts who stands there, and falls.
func _foes() -> void:
	for letter: String in ["f"] + GameHalls.FOES.keys():
		await _again()
		var foe := GameGuard.make_sort(letter, hero.position)
		room.add_child(foe)
		foe.place(hero.position + (Vector2(hero.size.y * 1.6, -hero.size.y * 1.1) if foe.flies() else Vector2(hero.size.y, 0)))
		foe.rest_left = 0
		var warned := 0
		var hp := hero.hp
		SndBox.forget_counts()
		for i in 400:
			await physics_frame
			warned += int(foe.st == "warn")
			if hero.hp < hp:
				break
		check(warned >= 15 and SndBox.count("warn") >= 1 and hero.hp < hp and hero.hp > 0, "%s warns for %d steps, one can hear it, then it hurts who stands there: %d" % [letter, warned, hp - hero.hp])
		foe.take({"damage": 999, "dir": 1})
		await frames(int(foe.data.dead_steps) + 40)
		check(not is_instance_valid(foe), "%s: beaten, it is gone" % letter)


## Whoever touches the light is there, also in the middle of a jump, and nothing takes it away again.
func _there() -> void:
	await _again()
	hero.place(room.goal - Vector2(0, 130))
	hero.go("air")
	hero.vel = Vector2.ZERO
	await frames(2)
	check(game.mode == GameMain.Mode.PLAY, "above the light nothing is won yet")
	for i in 90:
		await physics_frame
		if game.mode != GameMain.Mode.PLAY:
			break
	check(game.mode == GameMain.Mode.WON, "touching it wins")
	check(hero.take({"damage": 99, "dir": 1}) == "miss" and hero.hp > 0 and game.mode == GameMain.Mode.WON, "and who has won is not hurt any more")
