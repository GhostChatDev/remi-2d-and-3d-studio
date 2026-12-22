class_name StrMenu
extends StrPage
## Every page that is a list: the main menu, options, buttons, the pause, what to do after a fight.

var title: String = ""
var note: Callable                       # gives a line of help for the chosen row
var list: StrList
var build: Callable                      # makes the rows; called again after changes of the page
var box: Rect2 = Rect2(150, 70, 180, 120)
var line: float = 16.0
var can_leave: bool = true
var lined_up: bool = false               # rows start in the middle of the picture, with the logo above


static func make(name: String, rows: Callable, over: bool = false) -> StrMenu:
	var m := StrMenu.new()
	m.title = name
	m.build = rows
	m.covers = not over
	return m


func open() -> void:
	list = StrList.new(build.call(self))
	var wide := 0.0
	for r in list.rows:
		wide = maxf(wide, SprFont.measure(r.text).x + (110.0 if r.has("get") else 0.0))
	wide = maxf(wide, 130.0) + 8.0
	var high := list.rows.size() * line
	box = Rect2(roundf(240 - wide / 2), roundf((150 if lined_up else 138) - high / 2), wide, high)


func step() -> void:
	var pressed := game.pad.pressed
	if can_leave and game.pad.waiting.is_empty() and pressed & (StrPad.BACK | StrPad.PAUSE):
		SndBox.play("select", null, 0.0)
		game.pop()
		return
	if game.pad.waiting.is_empty():
		list.step(pressed)


func paint() -> void:
	if covers:
		StrUi.night_sky(self, game.steps)
	else:
		draw_rect(Rect2(0, 0, 480, 270), Color(StrUi.INK, 0.74))
	if lined_up:
		StrTitle.logo(self, Vector2(240, 16), 100 + age)
	else:
		SprBig.text(self, title, Vector2(240, box.position.y - 42), 2, "gold", 0.5)
	StrUi.panel(self, box.grow_individual(14, 10, 14, 6))
	list.draw(self, box.position + Vector2(0, 4), box.size.x, line)
	if note.is_valid():
		StrUi.text(self, note.call(list.at), Vector2(240, minf(box.end.y + 18, 242)), StrUi.DIM, 0.5)
	if not game.pad.waiting.is_empty():
		StrUi.panel(self, Rect2(110, 116, 260, 38), Color("#5a2040"), StrUi.GOLD)
		StrUi.text(self, "Press a new key or pad button", Vector2(240, 124), StrUi.PALE, 0.5)
		StrUi.text(self, "for %s of player %d" % [StrPad.NAMES[game.pad.waiting[1]], game.pad.waiting[0] + 1], Vector2(240, 138), StrUi.GOLD, 0.5)
	else:
		StrUi.foot(self, "↑↓ CHOOSE    ENTER / A: OK    BACKSPACE / B: BACK" if can_leave else "↑↓ CHOOSE    ENTER / A: OK")


# ---- the pages ----

static func main() -> StrMenu:
	var m := make("LANTERN ROW", func(me: StrMenu) -> Array[Dictionary]:
		var g := me.game
		return [
			{"text": "ARCADE", "do": func() -> void: g.push(StrSelect.make("arcade"))},
			{"text": "VERSUS: TWO PLAYERS", "do": func() -> void: g.push(StrSelect.make("versus"))},
			{"text": "VERSUS: COMPUTER", "do": func() -> void: g.push(StrSelect.make("cpu"))},
			{"text": "VERSUS: ONLINE", "do": func() -> void: g.push(StrOnline.menu())},
			{"text": "TRAINING", "do": func() -> void: g.push(training())},
			{"text": "OPTIONS", "do": func() -> void: g.push(options())},
			{"text": "LEAVE THE GAME", "do": g.leave}])
	m.lined_up = true
	m.line = 15.0
	m.note = func(at: int) -> String:
		return ["Beat three rivals and your own shadow, see an ending.", "Two people, one keyboard or two controllers.", "One fight against level 1 to 5.", "Someone on another machine, by address.", "Lessons, combo trials, a practice room, all moves.",
			"Sound, level, less motion, buttons.", "Back to the choice of games."][at]
	return m


static func training() -> StrMenu:
	var m := make("TRAINING", func(me: StrMenu) -> Array[Dictionary]:
		var g := me.game
		var many := StrLessons.tasks().size()
		return [
			{"text": "LESSONS", "do": func() -> void: g.push(StrFight.lessons(g.save.next_task("lessons", many)))},
			{"text": "COMBO TRIALS", "do": func() -> void: g.push(StrSelect.make("trial"))},
			{"text": "PRACTICE", "do": func() -> void: g.push(StrSelect.make("practice"))},
			{"text": "HOW TO PLAY", "do": func() -> void: g.push(StrHelp.new())},
			{"text": "MOVES AND COMBOS", "do": func() -> void: g.push(StrMoves.make("suna"))},
			{"text": "BACK", "do": g.pop}])
	m.note = func(at: int) -> String:
		var s := m.game.save
		return ["Eleven short tasks, from the first step to the super.  Done: %d of 11" % s.has_learned("lessons").size(), "Seven combos for each fighter, from easy to hard.", "Frame data, boxes, button history, a dummy that obeys.",
			"The rules on four short pages.", "Every move and combo of the four, with arrows.", "Back to the main menu."][at]
	return m


static func options(over: bool = false) -> StrMenu:
	return make("OPTIONS", func(me: StrMenu) -> Array[Dictionary]:
		var g := me.game
		var d := g.save.data
		var ten := range(11)
		return [
			{"text": "MUSIC", "values": ten, "bar": true, "get": func() -> int: return roundi(d.music * 10), "set": func(v: int) -> void:
				d.music = v / 10.0
				SndBox.set_volume("Music", d.music)
				g.keep()},
			{"text": "SOUNDS", "values": ten, "bar": true, "get": func() -> int: return roundi(d.sfx * 10), "set": func(v: int) -> void:
				d.sfx = v / 10.0
				SndBox.set_volume("Sfx", d.sfx)
				g.keep()},
			{"text": "ARCADE LEVEL", "values": ["1 GENTLE", "2 NORMAL", "3 HARD", "4 FIERCE", "5 MASTER"], "get": func() -> int: return int(d.level) - 1, "set": func(v: int) -> void:
				d.level = v + 1
				g.keep()},
			{"text": "LESS MOTION", "values": ["OFF", "ON"], "get": func() -> int: return int(d.calm), "set": func(v: int) -> void:
				d.calm = v == 1
				g.keep()},
			{"text": "BUTTONS OF PLAYER 1", "do": func() -> void: g.push(StrButtons.of(0, over))},
			{"text": "BUTTONS OF PLAYER 2", "do": func() -> void: g.push(StrButtons.of(1, over))},
			{"text": "DONE", "do": g.pop}], over)
