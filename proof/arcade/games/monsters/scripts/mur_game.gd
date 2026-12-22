class_name MurGame
extends Node2D
## The whole game in one place: title, world, battle, menus, stories, saving and the way from one to the other.
## step() gets the buttons as bits, sixty times a second; a test can call it without a window.
## The first of these that is active gets the buttons: fade, text, menu, battle, story, world.

signal left

enum Mode { TITLE, WORLD, CREDITS }

const SAVE: String = "user://murmur_vale.save"
const FADE_STEPS: int = 14
const START_PLACE: Array = ["home", Vector2i(5, 3), "down"]
const CREDITS_X: int = 153          # the middle of the words, right of the creature
const CREDITS_BEAST := Rect2(2, 92, 64, 64)
const LEARN_PERCENT: int = 250     # a short story: creatures learn two and a half times as fast as the plain formula
const BENCH_PERCENT: int = 50      # who only listens learns too, so a team grows together
const START_MONEY: int = 600

var book: MurBook
var team: MonTeam
var flags: Dictionary = {}
var story: MonStory
var world: MurWorld
var battle: MurBattle            # null when there is none
var battle_view: MurBattleView
var menu: MurMenu
var box := MurBox.new()
var mode: Mode = Mode.TITLE
var rng := RandomNumberGenerator.new()       # everything that matters
var look_rng := RandomNumberGenerator.new()  # only who looks where
var options: Dictionary = {"text": 2, "show": true}
var first: String = ""           # your first creature
var rest: Array = START_PLACE    # where you wake up after a defeat
var veil: int = 0
var picture: String = ""
var save_path: String = SAVE
var frame: int = 0
var title_at: int = 0
var credits_y: float = 0.0
var _last: int = 0
var _fade: int = 0               # counts down; the change happens in the middle
var _change: Callable            # what happens in the dark
var _wait: int = 0
var _then: Callable              # what happens when the text window is closed
var _opens_battle: bool = false
var _looked: int = -1            # when the title looked for a saved game, and what it saw
var _saved: bool = false


func _init() -> void:
	book = MurBook.new()
	world = MurWorld.new(self)
	menu = MurMenu.new(self)
	rng.randomize()
	_fresh()


func _fresh() -> void:
	team = MonTeam.new(book.rules)
	team.money = START_MONEY
	flags = {}
	story = MonStory.new(book.scripts, flags)
	battle = null
	menu.close()
	box.open = false
	first = ""
	rest = START_PLACE
	veil = 0
	picture = ""
	_then = Callable()


# ---------------------------------------------------------------- one step

func step(held: int) -> void:
	var pressed := held & ~_last
	_last = held
	frame += 1
	box.speed = options.text
	if _fade > 0:
		_fade -= 1
		if _fade == FADE_STEPS:
			_change.call()
		return
	if box.open:
		box.step(pressed, held)
	elif _then.is_valid():
		var now := _then
		_then = Callable()
		now.call()
	elif menu.open():
		menu.step(pressed)
	elif mode == Mode.TITLE:
		_title(pressed)
	elif mode == Mode.CREDITS:
		credits_y += 0.4 if held & MurPad.A == 0 else 2.0
		if credits_y > 330.0 and pressed & MurPad.A:
			to_title()
	elif battle != null:
		battle.step(pressed, held)
	elif _wait > 0:
		_wait -= 1
	elif story.running() and not world.busy():
		_story_step()
	else:
		world.step(pressed, held)


func busy() -> bool:
	return _fade > 0 or box.open or battle != null or menu.open() or story.running()


## Goes dark, makes the change, gets light again.
func fade(change: Callable) -> void:
	_change = change
	_fade = FADE_STEPS * 2


func _title(pressed: int) -> void:
	var lines := title_lines()
	title_at = MurUi.move(mini(title_at, lines.size() - 1), lines.size(), pressed)
	if pressed & MurPad.A:
		MurUi.sound("menu")
		match lines[title_at]:
			"new":
				fade(begin)
			"continue":
				fade(resume)
			"leave":
				left.emit()
	elif pressed & (MurPad.B | MurPad.START):
		left.emit()


func title_lines() -> Array[String]:
	var out: Array[String] = ["new", "leave"]
	if _has_save():
		out.push_front("continue")
	return out


## Looks at the file once a second only.
func _has_save() -> bool:
	if frame - _looked > 60 or _looked < 0:
		_looked = frame
		_saved = not MonSave.read(save_path).is_empty()
	return _saved


func to_title() -> void:
	fade(func() -> void:
		_fresh()
		title_at = 0
		_looked = -1
		mode = Mode.TITLE)


func begin() -> void:
	_fresh()
	mode = Mode.WORLD
	world.enter(START_PLACE[0], START_PLACE[1], START_PLACE[2])
	run_script("intro")


# ---------------------------------------------------------------- saving

func state() -> Dictionary:
	return {"team": team.to_dict(), "flags": flags.keys(), "map": world.map.id, "at": [world.at.x, world.at.y], "face": world.face,
		"rest": [rest[0], rest[1].x, rest[1].y, rest[2]], "first": first, "options": options.duplicate(), "veil": veil, "steps": world.steps}


func save_game() -> bool:
	return MonSave.write(save_path, state())


func resume() -> void:
	var got := MonSave.read(save_path)
	if got.is_empty() or not load_state(got.state):
		begin()
		return
	if got.from == "second":
		box.say(book.ui("second_copy"))


## False, and a fresh game, when the dictionary makes no sense.
func load_state(s: Dictionary) -> bool:
	_fresh()
	var t := MonTeam.from_dict(book.rules, s.get("team", {}))
	if t == null or not book.maps.has(s.get("map", "")):
		return false
	team = t
	for f: String in s.get("flags", []):
		flags[f] = true
	first = s.get("first", "")
	options.merge(s.get("options", {}), true)
	options.text = clampi(int(options.text), 0, 3)
	veil = int(s.get("veil", 0))
	var r: Array = s.get("rest", [])
	if r.size() == 4 and book.maps.has(r[0]):
		rest = [r[0], Vector2i(int(r[1]), int(r[2])), r[3]]
	var place := MonMap.place(s.get("at", [0, 0]))
	mode = Mode.WORLD
	if book.maps[s.map].solid(place):
		world.enter(rest[0], rest[1], rest[2])
	else:
		world.enter(s.map, place, s.get("face", "down"))
	world.steps = int(s.get("steps", 0))
	return true


# ---------------------------------------------------------------- stories

func run_script(id: String) -> void:
	story.start(id)


func _story_step() -> void:
	var todo := story.next()
	if todo.is_empty():
		if not team.party.is_empty() and not team.able():
			_wake_up()
		return
	var a: Array = todo.args
	match todo.do:
		"say":
			if story.peek() == "choose":     # words and answers in one window
				ask(book.story(a[0]), story.next().args[0].map(func(t: String) -> String: return book.ui(t)), story.answer)
			else:
				box.say(book.story(a[0]))
		"battle", "soothe":
			_trainer_battle(a[0], todo.do == "soothe", func(won: bool) -> void: story.answer(0 if won else 1))
		"give":
			team.give(a[0], int(a[1]))
			MurUi.sound("catch")
			box.say(book.ui("got", [book.name_of("item", a[0]), int(a[1])]))
		"money":
			team.earn(int(a[0]))
		"beast":
			if first == "":
				first = a[0]
			var where := team.add(MonBeast.make(book.rules, a[0], int(a[1]), rng))
			box.say(book.ui("got_beast", [book.name_of("creature", a[0])]) + ("\n" + book.ui("to_box", [book.name_of("creature", a[0])]) if where == "box" else ""))
		"heal":
			team.heal_all()
			rest = [world.map.id, world.at, world.face]
			MurUi.sound("heal")
		"shop":
			menu.open_shop(a[0])
		"storage":
			menu.open_storage()
		"warp":
			warp(a[0], Vector2i(int(a[1]), int(a[2])), a[3])
		"move":
			world.walk(a[0], a[1])
		"face":
			world.person(a[0]).face = a[1]
		"show", "hide":
			world.person(a[0]).hidden = todo.do == "hide"
		"picture":
			picture = a[0]
		"sound":
			MurUi.sound(a[0])
		"wait":
			_wait = int(a[0])
		"credits":
			fade(func() -> void:
				credits_y = 0.0
				save_game()
				mode = Mode.CREDITS)


## Asks something; `then` gets the number of the answer.
func ask(text: String, list: Array, then: Callable) -> void:
	box.ask(text, list)
	_then = func() -> void: then.call(box.answer)


func warp(to: String, place: Vector2i, look: String) -> void:
	fade(func() -> void: world.enter(to, place, look))


# ---------------------------------------------------------------- battles

## Somebody of the map with a team of their own: words, battle, words.
func trainer_talk(p: Dictionary) -> void:
	var id: String = p.d.trainer
	if flags.has("beat_" + id):
		box.say(book.name_of("trainer", id, 2))
		return
	box.say(book.name_of("trainer", id, 1))
	_then = func() -> void:
		_trainer_battle(id, false, func(won: bool) -> void:
			if won:
				flags["beat_" + id] = true
				box.say(book.name_of("trainer", id, 2))
			else:
				_wake_up())


func _trainer_battle(id: String, soothe: bool, then: Callable) -> void:
	var foes := book.team_of(id, first)
	var fight := MonBattle.new(team.party, foes, rng.randi(), soothe)
	fight.soothe = soothe
	_open_battle(fight, id, then)


func wild_battle(w: Dictionary) -> void:
	if w.is_empty():
		return
	var foes: Array[MonBeast] = [MonBeast.make(book.rules, w.kind, w.level, rng)]
	_open_battle(MonBattle.new(team.party, foes, rng.randi(), true), "", func(won: bool) -> void:
		if not won and not team.able():
			_wake_up())


func _open_battle(fight: MonBattle, trainer: String, then: Callable) -> void:
	MurUi.sound("hit_heavy")
	fight.bench_percent = BENCH_PERCENT
	fight.learn_percent = LEARN_PERCENT
	_opens_battle = true
	fade(func() -> void:
		_opens_battle = false
		battle = MurBattle.new(self, fight, trainer, then)
		battle_view = MurBattleView.new(battle))


## Called by the battle when its last word is read.
func battle_over(then: Callable) -> void:
	var fight := battle.fight
	if fight.caught != null:
		team.add(fight.caught)
	fade(func() -> void:
		battle = null
		battle_view = null
		then.call(fight.winner == 0))


func _wake_up() -> void:
	var lost := team.money / 10
	team.money -= lost
	box.say(book.ui("t_lost") + "\n" + book.ui("t_wake_up", [lost]))
	_then = func() -> void:
		fade(func() -> void:
			team.heal_all()
			world.enter(rest[0], rest[1], rest[2]))


## One walked tile: the veil gets thinner.
func count_step() -> void:
	if veil > 0:
		veil -= 1
		if veil == 0:
			box.say(book.ui("veil_off"))


# ---------------------------------------------------------------- the picture

func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if mode == Mode.TITLE:
		_paint_title()
	elif mode == Mode.CREDITS:
		_paint_credits()
	elif battle != null:
		battle_view.paint(self)
	else:
		world.paint(self)
	if menu.open():
		menu.paint(self)
	if picture != "" and mode == Mode.WORLD:
		MurUi.panel(self, Rect2(82, 24, 76, 76))
		draw_texture(MurCreatures.texture(picture, false, (frame / 28) % 2), Vector2(88, 29))
	box.paint(self)
	if _fade > 0:
		var share := 1.0 - absf(_fade - FADE_STEPS) / FADE_STEPS
		if _opens_battle:
			_paint_wipe(share)
		else:
			draw_rect(Rect2(0, 0, 240, 160), Color(MurUi.DARK, share))


## Stripes that close from both sides: a battle begins.
func _paint_wipe(share: float) -> void:
	for y in range(0, 160, 16):
		var w := 240.0 * share
		draw_rect(Rect2(0.0 if (y / 16) % 2 == 0 else 240.0 - w, y, w, 16), MurUi.DARK)


## Where things stand on the title; the test looks here that nothing covers anything.
func title_places(count: int) -> Dictionary:
	var wide := float(MurFont.width(book.ui("keys")))
	var tall := 12.0 + count * 13
	return {"subtitle": Rect2(120 - floorf(MurFont.width(book.ui("subtitle")) / 2.0), 34, MurFont.width(book.ui("subtitle")), 9),
		"beasts": Rect2(-2, 83, 164, 64), "lines": Rect2(162, 144 - tall, 74, tall), "keys": Rect2(120 - floorf(wide / 2.0), 150, wide, 9)}


func _paint_title() -> void:
	var lines := title_lines()
	var at := title_places(lines.size())
	draw_texture(MurBackdrop.title(), Vector2.ZERO)
	var kinds := ["fernip", "kindlam", "dribblet"]
	for n in 3:
		draw_texture(MurCreatures.texture(kinds[n], false, (frame / 28 + n) % 2), at.beasts.position + Vector2(n * 50, 0))
	draw_set_transform(Vector2(120, 10), 0.0, Vector2(2, 2))
	MurFont.write(self, Vector2(-MurFont.width(book.ui("title")) / 2, 0), book.ui("title"), Color("#ffe9a8"), -1, MurUi.DARK)
	draw_set_transform(Vector2.ZERO)
	MurUi.text_mid(self, 120, at.subtitle.position.y, book.ui("subtitle"), MurUi.LIGHT)
	draw_rect(Rect2(0, 147, 240, 13), MurUi.DARK)
	MurUi.text_mid(self, 120, at.keys.position.y, book.ui("keys"), MurUi.LIGHT)
	var r: Rect2 = at.lines
	MurUi.panel(self, r)
	for n in lines.size():
		MurUi.text(self, r.position.x + 18, r.position.y + 7 + n * 13, book.ui(lines[n]))
	MurUi.hand(self, r.position.x + 8, r.position.y + 7 + title_at * 13, frame)


func credits_lines() -> PackedStringArray:
	return (book.ui("credits") + "\n\n" + book.ui("played", [team.owned.size(), book.rules.creatures.size()]) + "\n\n\n" + book.ui("the_end")).split("\n")


func _paint_credits() -> void:
	draw_texture(MurBackdrop.title(), Vector2.ZERO)
	draw_rect(Rect2(0, 0, 240, 160), Color(MurUi.DARK, 0.6))   # words roll over the moon too
	var lines := credits_lines()
	for n in lines.size():
		var y := 165.0 + n * 14 - credits_y
		if n == lines.size() - 1:
			y = maxf(y, 74.0)
		if y > -14 and y < 160:
			MurUi.text_mid(self, CREDITS_X, floorf(y), lines[n], MurUi.LIGHT)
	var kinds: Array = team.owned.keys()
	if not kinds.is_empty():
		draw_texture(MurCreatures.texture(kinds[(frame / 240) % kinds.size()], false, (frame / 28) % 2), CREDITS_BEAST.position)
