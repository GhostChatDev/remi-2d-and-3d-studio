class_name ReedHud
extends Node2D
## All that stands before the yard: health, the meter of the spin, the kind of spark, the wave, the counter with its rank, and what Mote says. Only reads.

const INK := Color("#fdf3de")
const SOFT := Color("#c9b99a")
const GOLD := Color("#ffc65c")
const DARK := Color("#1b1a22")
const RED := Color("#ff6a55")
const MENU: float = 5.0                # the menu counts in fifths of the picture
const PAD: Dictionary = {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB"}
const HELP: Array[String] = ["attack", "jump", "shoot", "special", "dash"]
const RANKS: Array[Color] = [INK, INK, Color("#8effd0"), Color("#7fe3ff"), Color("#ff9ff0")]
const LINE_STEPS: int = 200            # how long a line of Mote stands

var game: ReedGame
var _bold := FontVariation.new()
var _said: String = ""
var _said_t: int = 0
var _big: String = ""                  # a reward or the end of a chain
var _big_t: int = 0
var _jump: float = 0.0                 # the number hops when it grows
var _count: int = 0
var _hp: float = 100.0


func _init() -> void:
	_bold.base_font = ThemeDB.fallback_font
	_bold.variation_embolden = 0.9


func mote_says(id: String) -> void:
	_said = str(game.words.mote.get(id, ""))
	_said_t = LINE_STEPS


func reward(r: Dictionary) -> void:
	_big = str(game.words.rewards.get(r.id, r.id))
	_big_t = 110
	SndBox.play("level_up")


func chain_over(count: int, _by_hurt: bool) -> void:
	if count >= 10:
		_big = "%d %s" % [count, game.words.hits]
		_big_t = 80


static func menu_y(y: int) -> int:
	return roundi((y - 540 * (1.0 - MENU)) / MENU)


## A word of ActMenu, sharp: drawn in its real size.
func menu_word(on: CanvasItem, at: Vector2, text: String, colour: Color) -> void:
	on.draw_set_transform(at, 0.0, Vector2.ONE / MENU)
	_write(on, Vector2(0, 46), _translated(text), 44, colour, 0.5, 800)
	on.draw_set_transform(Vector2.ZERO)


## ActMenu gives its own words, with a bar or a switch behind some and "- -" round the chosen one; the player reads those of words.json.
func _translated(text: String) -> String:
	var chosen := text.begins_with("- ")
	var parts := text.trim_prefix("- ").trim_suffix(" -").split("  ") if chosen else text.split("  ")
	for i in parts.size():
		parts[i] = str(game.words.menu.get(parts[i], parts[i]))
	return "- %s -" % "  ".join(parts) if chosen else "  ".join(parts)


## What stands on the button that does this, on what the player holds: thumbs, controller or keys. `where`: play or menu.
func _button(action: String, where: String = "play") -> String:
	var spec: Array = ActInput.ACTIONS["act_" + action]
	if TchPad.on():
		return TchPad.word_of(spec[2], where)
	return PAD.get(spec[2], "") if game.by_pad else OS.get_keycode_string(spec[1][0])


## align 0 left, 0.5 middle, 1 right of `at`; `at` lies on the line of the letters. Text wider than `most` px gets smaller.
func _write(on: CanvasItem, at: Vector2, text: String, size: int, colour: Color, align: float = 0.0, most: float = 1780.0) -> void:
	var wide := _bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if wide > most:
		size = maxi(int(size * most / wide), 8)
		wide = _bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var from := at - Vector2(wide * align, 0)
	on.draw_string_outline(_bold, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, maxi(size / 5, 6), Color(DARK, colour.a))
	on.draw_string(_bold, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, colour)


func _draw() -> void:
	if game == null or game.s == null or not is_instance_valid(game.s.hero):
		return
	if game.mode == ReedGame.Mode.TITLE:
		return _title()
	_health()
	_wave()
	_counter()
	_line()
	if game.mode != ReedGame.Mode.PLAY:
		_end()


func _title() -> void:
	draw_rect(Rect2(0, 0, 1920, 1080), Color(DARK, 0.45))
	_write(self, Vector2(960, 360), game.words.title, 150, INK, 0.5)
	_write(self, Vector2(960, 440), game.words.under, 38, SOFT, 0.5)
	draw_rect(Rect2(400, 496, 1120, 324), Color(DARK, 0.86))
	var keys := HELP.map(func(id: String) -> String: return _button(id))
	var wide: float = keys.reduce(func(most: float, k: String) -> float: return maxf(most, _bold.get_string_size(k, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x), 40.0)
	for i in HELP.size():
		var y := 560 + i * 56
		_write(self, Vector2(440 + wide * 0.5, y), keys[i], 36, GOLD, 0.5)
		_write(self, Vector2(480 + wide, y), str(game.words.help.get(HELP[i], "")).format({"button": _button("aim")}), 34, INK, 0.0, 1010 - wide)
	var begin := (game.words.begin as String).format({"button": _button("jump", "menu") if TchPad.on() else _button("attack")})
	_write(self, Vector2(960, 900), begin, 40, Color(GOLD, 0.6 + 0.4 * sin(Engine.get_physics_frames() * 0.08)), 0.5)
	for i in mini(game.wrong.size(), 3):
		_write(self, Vector2(960, 960 + i * 38), game.wrong[i], 28, RED, 0.5)


func _health() -> void:
	var h := game.s.hero
	_hp = move_toward(_hp, h.hp, 0.5)
	var box := Rect2(60, 52, 520, 34)
	draw_rect(box.grow(6), DARK)
	draw_rect(Rect2(box.position, Vector2(box.size.x * _hp / h.feel.max_hp, box.size.y)), Color("#8a3b34"))
	draw_rect(Rect2(box.position, Vector2(box.size.x * h.hp / h.feel.max_hp, box.size.y)), RED if h.hp * 4 <= h.feel.max_hp else GOLD)
	var part := h.spin.meter / float(h.spin.numbers.meter)
	var low := Rect2(60, 102, 360, 16)
	draw_rect(low.grow(5), DARK)
	draw_rect(Rect2(low.position, Vector2(low.size.x * part, low.size.y)), Color("#7fe3ff") if h.spin.ready() else Color("#58707c"))
	draw_rect(Rect2(low.position.x + low.size.x * float(h.spin.numbers.needs) / float(h.spin.numbers.meter), low.position.y - 5, 4, 26), INK)      # from here on she can spin
	var c := Color(h.list.data.sparks.kinds[h.spark_kind].colour)
	draw_circle(Vector2(462, 110), 16, DARK)
	draw_circle(Vector2(462, 110), 11, c)
	_write(self, Vector2(490, 121), str(game.words.sparks.get(h.spark_kind, h.spark_kind)), 28, INK, 0.0, 500)


func _wave() -> void:
	if game.wave >= 0:
		_write(self, Vector2(1860, 84), (game.words.wave as String).format({"n": game.wave + 1, "of": (game.waves.waves as Array).size()}), 36, SOFT, 1.0, 700)


func _counter() -> void:
	var c := game.s.counter
	if c.count > _count:
		_jump = 1.0
	_count = c.count
	_jump = move_toward(_jump, 0.0, 0.12)
	if c.count >= 2:
		var size := 120 + int(_jump * 26) + mini(c.count / 2, 40)
		_write(self, Vector2(1740, 330), str(c.count), size, INK.lerp(GOLD, minf(c.count / 50.0, 1.0)), 1.0)
		_write(self, Vector2(1754, 330), game.words.hits, 34, SOFT, 0.0, 150)
		var part := float(c.left) / float(c.numbers.lasts)
		draw_rect(Rect2(1480, 352, 380, 14), DARK)
		draw_rect(Rect2(1860 - 376 * part, 355, 376 * part, 8), GOLD)
		if c.rank > 0:
			_write(self, Vector2(1860, 420), rank_word(c.rank), 44, RANKS[mini(c.rank, RANKS.size() - 1)], 1.0, 700)
	if _big_t > 0:
		_big_t -= 1
		_write(self, Vector2(1860, 490), _big, 46, Color(GOLD, minf(_big_t / 20.0, 1.0)), 1.0, 900)


func _line() -> void:
	if _said_t <= 0 or _said == "":
		return
	_said_t -= 1
	var a := minf(_said_t / 15.0, 1.0)
	var wide := minf(_bold.get_string_size(_said, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x, 1600.0)
	draw_set_transform(Vector2(960, 1000))
	draw_rect(Rect2(-wide * 0.5 - 90, -44, wide + 130, 66), Color(DARK, 0.75 * a))
	_write(self, Vector2(-wide * 0.5, 2), _said, 36, Color(INK, a), 0.0, 1600)
	draw_set_transform(Vector2(960 - wide * 0.5 - 48, 988))
	CmbDoll.moth(self, 200.0, Engine.get_physics_frames(), Color(GOLD, a), 0)
	draw_set_transform(Vector2.ZERO)


func _end() -> void:
	var won := game.mode == ReedGame.Mode.WON
	draw_rect(Rect2(0, 0, 1920, 1080), Color(DARK, 0.4))
	_write(self, Vector2(960, 430), game.words.won if won else game.words.lost, 110, GOLD if won else INK, 0.5)
	_write(self, Vector2(960, 520), (game.words.end as String).format({"time": "%d:%02d" % [game.clock / 3600, game.clock / 60 % 60], "n": game.s.counter.best, "xp": game.s.counter.xp, "rank": rank_word(game.s.counter.best_rank)}), 38, INK, 0.5)


## The word of a rank; a list may have more ranks than there are words.
func rank_word(rank: int) -> String:
	return str(game.words.ranks[mini(rank, game.words.ranks.size() - 1)]) if not game.words.ranks.is_empty() else ""
