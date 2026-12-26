class_name WarHud
extends Control
## Everything flat on the screen: health, stamina, draughts, embers, the foe in the lock, prompts, hints, titles, talks, the end.
## It only reads the game. Sizes are for 1280 x 720; the window stretches them.

const TALK_BIG: int = 32             ## sizes of the letters that must be read from a sofa
const SAY_BIG: int = 27
const TALK_HIGH: float = 228.0       ## the dark field under a talk
const INK := Color("12151d")
const PAPER := Color("f3ead6")
const FIRE := Color("f0772e")
const GOLD := Color("e6b660")
const SEA := Color("8fd8c8")
const BLOOD := Color("d8432f")

var game: WarGame
var loaded: float = 0.0
var dark: float = 0.0                ## 1 = black; fades by itself while playing
var hint: String = ""
var place_shown: String = ""
var new_best: bool = false
var final: Array = []
var plain: Font
var wide := FontVariation.new()
var _t: int = 0
var _hp_shown: float = 1.0
var _boss_shown: float = 1.0
var _banner: Array = ["", "", 0]
var _said: Array = ["", 0]
var _place: Array = ["", 0]
var _clear: float = 1.0              ## 0 = the titles are hidden by a talk
var _hint_shown: String = ""
var _hint_x: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	plain = ThemeDB.fallback_font
	wide.base_font = plain
	wide.spacing_glyph = 5
	wide.variation_embolden = 0.6


func banner(title: String, text: String) -> void:
	_banner = [title, text, 230]


func say(text: String) -> void:
	_said = [text, 150]


func show_place(id: String) -> void:
	place_shown = id
	_place = [WarText.t("place_" + id), 210]


func _physics_process(_delta: float) -> void:
	_t += 1
	# the title of a place or a find waits until a talk or a pause is over: it must not stand on the faces or the menu
	var quiet: bool = game.mode not in [WarGame.Mode.TALK, WarGame.Mode.PAUSE]
	_clear = move_toward(_clear, 1.0 if quiet else 0.0, 0.05)
	for a: Array in [_banner, _said, _place]:
		a[-1] = maxi(int(a[-1]) - int(quiet), 0)
	if game.mode in [WarGame.Mode.PLAY, WarGame.Mode.TALK] and game.rest_left == 0:
		dark = maxf(dark - 0.03, 0.0)
	if hint != "":
		_hint_shown = hint
	_hint_x = move_toward(_hint_x, 1.0 if hint != "" and game.near == null else 0.0, 0.06)
	queue_redraw()


# ---------------------------------------------------------------- pencils

func words(at: Vector2, text: String, size: int, color: Color, font: Font = null, middle: bool = false, shade: float = 0.65) -> void:
	var f: Font = plain if font == null else font
	if middle:
		at.x -= f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.5
	draw_string_outline(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, maxi(4, size / 5), Color(INK, color.a * shade))
	draw_string(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func panel(r: Rect2, alpha: float = 0.82) -> void:
	draw_rect(r, Color(INK, alpha))
	draw_rect(Rect2(r.position, Vector2(3, r.size.y)), Color(GOLD, alpha))


func gem(at: Vector2, r: float, color: Color, full: bool) -> void:
	var p := PackedVector2Array([at + Vector2(0, -r * 1.35), at + Vector2(r, 0), at + Vector2(0, r * 1.35), at + Vector2(-r, 0)])
	draw_colored_polygon(p, color if full else Color(INK, 0.55))
	p.append(p[0])
	draw_polyline(p, Color(INK, 0.9) if full else Color(PAPER, 0.5), 2.0, true)
	if full:
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r * 0.9), at + Vector2(r * 0.45, 0), at + Vector2(0, r * 0.2), at + Vector2(-r * 0.45, 0)]), color.lightened(0.45))


## A slanted bar with a pale tail of what was just lost.
func bar(at: Vector2, long: float, high: float, x: float, tail: float, color: Color) -> void:
	var s: float = high * 0.5
	var shape := func(a: float, b: float) -> PackedVector2Array:
		return PackedVector2Array([at + Vector2(a + s, 0), at + Vector2(b + s, 0), at + Vector2(b, high), at + Vector2(a, high)])
	draw_colored_polygon(PackedVector2Array([at + Vector2(s - 3, -3), at + Vector2(long + s + 4, -3), at + Vector2(long + 3, high + 3), at + Vector2(-4, high + 3)]), Color(INK, 0.72))
	if tail > 0.005:
		draw_colored_polygon(shape.call(0.0, long * tail), Color(PAPER, 0.55))
	if x > 0.005:
		draw_colored_polygon(shape.call(0.0, long * x), color)
		draw_line(at + Vector2(s, 2), at + Vector2(long * x + s - 1, 2), Color(color.lightened(0.45), 0.8), 2.0)


# ---------------------------------------------------------------- pages

func _draw() -> void:
	var m: WarGame.Mode = game.mode
	if m == WarGame.Mode.LOADING:
		_loading()
		return
	if m == WarGame.Mode.ENDING:
		_ending()
		game.menu.draw(self)
		return
	if m != WarGame.Mode.TITLE and is_instance_valid(game.hero):
		_edges()
		_foes()
		if m != WarGame.Mode.TALK:
			_status()
		if m == WarGame.Mode.PLAY:
			_prompts()
		if m == WarGame.Mode.PLAY:
			_titles()
		if m == WarGame.Mode.TALK:
			_talk()
	if dark > 0.0 and m != WarGame.Mode.TITLE:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.025, 0.04, dark))
	if m == WarGame.Mode.DEAD:
		var a: float = clampf((game.t - 20) / 40.0, 0.0, 1.0)
		words(Vector2(size.x * 0.5, size.y * 0.47), WarText.t("dead"), 54, Color(FIRE, a), wide, true)
		words(Vector2(size.x * 0.5, size.y * 0.47 + 46), WarText.t("dead_text"), 26, Color(PAPER, a * 0.85), null, true)
	game.menu.draw(self)


func _loading() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), INK)
	var mid: Vector2 = size * 0.5
	words(mid + Vector2(0, -10), WarText.t("title"), 58, PAPER, wide, true)
	words(mid + Vector2(0, 32), WarText.t("loading"), 24, Color(PAPER, 0.6), null, true)
	draw_rect(Rect2(mid + Vector2(-160, 52), Vector2(320, 5)), Color(PAPER, 0.15))
	draw_rect(Rect2(mid + Vector2(-160, 52), Vector2(320 * loaded, 5)), FIRE)


## Red edges when little life is left; a soft dark frame always.
func _edges() -> void:
	var x: float = float(game.hero.hp) / game.hero.hp_most
	var low: float = clampf((0.34 - x) / 0.34, 0.0, 1.0) * (0.75 + 0.25 * sin(_t * 0.09))
	var flash: float = game.hero.flash * 0.5
	var c := Color(0.75, 0.10, 0.06, maxf(low * 0.42, flash * 0.55))
	if c.a < 0.01:
		return
	var w: float = 150.0
	var clear := Color(c, 0.0)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, size.y), Vector2(0, size.y)]), PackedColorArray([c, clear, clear, c]))
	draw_polygon(PackedVector2Array([Vector2(size.x - w, 0), Vector2(size.x, 0), size, Vector2(size.x - w, size.y)]), PackedColorArray([clear, c, c, clear]))


func _status() -> void:
	var h: WarHero = game.hero
	var x: float = float(h.hp) / h.hp_most
	_hp_shown = maxf(x, _hp_shown - 0.006) if _hp_shown > x else x
	var long: float = 2.4 * h.hp_most
	bar(Vector2(40, 34), long, 17, x, _hp_shown, BLOOD)
	bar(Vector2(36, 59), 200, 8, h.stamina / float(WarData.HERO.stamina), 0.0, Color("7f8f94") if h.tired else Color("8cc26a"))
	for i in h.flasks_most:
		var at := Vector2(48 + i * 24, 92)
		var full: bool = i < h.flasks
		draw_colored_polygon(PackedVector2Array([at + Vector2(-3, -11), at + Vector2(3, -11), at + Vector2(3, -5), at + Vector2(8, 3), at + Vector2(6, 10), at + Vector2(-6, 10), at + Vector2(-8, 3), at + Vector2(-3, -5)]), Color(INK, 0.75))
		if full:
			draw_colored_polygon(PackedVector2Array([at + Vector2(-4, -1), at + Vector2(4, -1), at + Vector2(6, 4), at + Vector2(4, 8), at + Vector2(-4, 8), at + Vector2(-6, 4)]), FIRE)
	for i in 3:
		gem(Vector2(size.x - 104 + i * 32, 44), 10.0, FIRE, i < game.save.embers.size())
	for i in 4:
		gem(Vector2(size.x - 100 + i * 20, 76), 5.0, Color("7cc4ff"), i < game.save.shards.size())


## The mark of the lock, small bars over the hurt, the wide bar of the last warden.
func _foes() -> void:
	var eye: Camera3D = game.camera.eye
	var seen: Rect2 = get_viewport_rect().grow(80.0)      # who stands right beside the camera lies millions of px away: no mark is drawn there, and none can be
	for f: WarActor in game.fight.foes:
		if not is_instance_valid(f) or f.dead() or f == game.boss:
			continue
		var locked: bool = f == game.hero.lock
		if (f.hp < f.hp_most or locked) and f.global_position.distance_to(game.hero.global_position) < 20.0:
			var over: Vector3 = f.global_position + Vector3(0, 2.05 * f.size, 0)
			if not eye.is_position_behind(over):
				var at: Vector2 = eye.unproject_position(over)
				if seen.has_point(at):
					bar(at + Vector2(-32, -8), 60, 5, float(f.hp) / f.hp_most, 0.0, BLOOD if f.st != "open" else GOLD)
	var l: WarActor = game.hero.lock
	if l != null and is_instance_valid(l) and not l.dead():
		var chest: Vector3 = l.body.joint("chest")
		if not eye.is_position_behind(chest):
			var at: Vector2 = eye.unproject_position(chest)
			var r: float = 7.0 + sin(_t * 0.12)
			for i in 4 if seen.has_point(at) else 0:
				var d: Vector2 = Vector2.from_angle(TAU * i / 4.0)
				draw_colored_polygon(PackedVector2Array([at + d * r, at + d * (r + 8) + d.orthogonal() * 3.5, at + d * (r + 8) - d.orthogonal() * 3.5]), PAPER)
	if game.boss_on and is_instance_valid(game.boss):
		var x: float = float(game.boss.hp) / game.boss.hp_most
		_boss_shown = maxf(x, _boss_shown - 0.003) if _boss_shown > x else x
		var long: float = minf(size.x * 0.52, 760.0)
		var at := Vector2((size.x - long) * 0.5, size.y - 58)
		words(at + Vector2(4, -12), WarData.BOSS.name, 26, PAPER)
		bar(at, long, 13, x, _boss_shown, FIRE)
		for p: Dictionary in WarData.BOSS.phases:
			if p.from < 1.0:
				draw_line(at + Vector2(long * float(p.from) + 6, -3), at + Vector2(long * float(p.from), 16), Color(PAPER, 0.8), 2.0)


func _prompts() -> void:
	var low: float = size.y - (104.0 if game.boss_on else 62.0)
	var text: String = ""
	if game.hero.held != null:
		text = WarText.keys(WarText.t("use_throw"), game.inp)
	elif game.near != null:
		var key: String = "use_" + game.near.kind
		if game.near.kind == "hearth" and not game.near.on:
			key = "use_hearth_new"
		text = WarText.keys("{war_use}  ", game.inp) + WarText.t(key)
	if text != "":
		_strip(low, text, SAY_BIG, 1.0)
	elif _hint_x > 0.01:
		_strip(low, _hint_shown, SAY_BIG, _hint_x)
	if int(_said[1]) > 0:
		_strip(low - 56, _said[0], SAY_BIG, minf(int(_said[1]) / 20.0, 1.0))


func _strip(y: float, text: String, big: int, alpha: float) -> void:
	var w: float = plain.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	while w > size.x - 80.0 and big > 16:
		big -= 1
		w = plain.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	var r := Rect2(size.x * 0.5 - w * 0.5 - 22, y - big - 8, w + 44, big + 20)
	draw_rect(r, Color(INK, 0.62 * alpha))
	draw_rect(Rect2(r.position + Vector2(0, r.size.y - 2), Vector2(r.size.x, 2)), Color(GOLD, 0.7 * alpha))
	words(Vector2(size.x * 0.5, y), text, big, Color(PAPER, alpha), null, true, 0.3)


func _titles() -> void:
	var left: int = _place[1]
	if left > 0 and int(_banner[2]) == 0:
		var a: float = minf(minf(left / 40.0, (210 - left) / 30.0), 1.0) * _clear
		words(Vector2(size.x * 0.5, size.y * 0.27), _place[0], 38, Color(PAPER, a), wide, true)
		var w: float = 190.0 * a
		draw_line(Vector2(size.x * 0.5 - w, size.y * 0.27 + 18), Vector2(size.x * 0.5 + w, size.y * 0.27 + 18), Color(GOLD, a * 0.9), 2.0)
	left = _banner[2]
	if left > 0:
		var a: float = minf(minf(left / 40.0, (230 - left) / 15.0), 1.0) * _clear
		var y: float = size.y * 0.27
		draw_rect(Rect2(0, y - 58, size.x, 118 if _banner[1] != "" else 84), Color(INK, 0.55 * a))
		words(Vector2(size.x * 0.5, y), _banner[0], 42, Color(GOLD, a), wide, true)
		words(Vector2(size.x * 0.5, y + 40), _banner[1], SAY_BIG, Color(PAPER, a), null, true)


func talk_wide() -> float:
	return minf(1040.0, size.x - 120.0)


func _talk() -> void:
	var k: WarTalk = game.talk
	draw_rect(Rect2(0, 0, size.x, 54), INK)
	draw_rect(Rect2(0, size.y - TALK_HIGH, size.x, TALK_HIGH), Color(INK, 0.92))
	var w: float = talk_wide()
	var at := Vector2((size.x - w) * 0.5, size.y - TALK_HIGH + 44)
	words(at, k.who(), 26, GOLD)
	var shown: String = k.line().left(int(k.letters))
	draw_multiline_string(plain, at + Vector2(0, 44), shown, HORIZONTAL_ALIGNMENT_LEFT, w, TALK_BIG, 3, PAPER)
	if k.whole():
		words(Vector2(at.x + w - 90, size.y - 18), WarText.keys(WarText.t("continue"), game.inp), 22, Color(PAPER, 0.6 + 0.3 * sin(_t * 0.1)))


func _ending() -> void:
	if game.ending == "":
		return
	draw_rect(Rect2(0, 0, size.x, 64), INK)
	draw_rect(Rect2(0, size.y - 110, size.x, 110), INK)
	var page: int = WarEnding.page(game)
	var into: float = (game.t - 60 - page * WarEnding.TURN) / 30.0
	if page < 3:
		var out: float = (WarEnding.TURN - (game.t - 60 - page * WarEnding.TURN)) / 20.0
		words(Vector2(size.x * 0.5, size.y - 44), WarText.lines(game.ending)[page], 32, Color(PAPER, clampf(minf(into, out), 0.0, 1.0)), null, true)
		return
	var a: float = clampf(into, 0.0, 1.0)
	draw_rect(Rect2(0, size.y * 0.33 - 66, size.x, 180), Color(INK, 0.72 * a))
	words(Vector2(size.x * 0.5, size.y * 0.33), WarText.t("won_title"), 50, Color(GOLD, a), wide, true)
	words(Vector2(size.x * 0.5, size.y * 0.33 + 52), WarText.t("won_stats") % final, 28, Color(PAPER, a), null, true)
	words(Vector2(size.x * 0.5, size.y * 0.33 + 92), WarText.t("won_best") if new_best else WarText.t("won_last") % WarSave.clock(int(game.save.best.steps)), 24, Color(SEA, a), null, true)
	words(Vector2(size.x * 0.5, size.y - 48), WarText.t("end_thanks") + "     " + WarText.keys(WarText.t("continue"), game.inp), 24, Color(PAPER, a * 0.8), null, true)
