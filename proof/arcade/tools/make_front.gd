extends SceneTree
## Makes the pictures of the front page from the shots of the games, and the icon, by code.
##   godot --headless -s tools/make_front.gd      then import again

const SHOTS: Dictionary = {"held_moon": "1_twelfth", "arena": "5_palm_on_guard", "street": "2_glassworks", "rungun": "3_scrap_crab", "blade": "4_vesper", "castle": "3_host", "monsters": "1_battle",
	"warden": "1_sail", "net_duel": "under_the_sea", "feel_room": "1_boss_lab", "reed_yard": "1_storm", "reed_village": "1_street", "tide_duel": "1_crossed_out"}
## The part of the shot without bars, names and numbers: a front page shows a game, not its display.
## The words of the page lie over the left third, two buttons over the right top corner: what counts stands between them.
const CUT: Dictionary = {"held_moon": Rect2i(144, 0, 1776, 999), "arena": Rect2i(200, 146, 1520, 855), "street": Rect2i(200, 186, 1440, 810), "rungun": Rect2i(384, 96, 1440, 810), "blade": Rect2i(264, 174, 1440, 810), "castle": Rect2i(270, 180, 1376, 774),
	"monsters": Rect2i(240, 60, 1440, 810), "warden": Rect2i(480, 160, 1440, 810), "net_duel": Rect2i(300, 160, 1400, 787), "feel_room": Rect2i(96, 378, 1152, 648), "reed_yard": Rect2i(120, 150, 1360, 765), "reed_village": Rect2i(640, 345, 1200, 675), "tide_duel": Rect2i(0, 0, 960, 540)}
const MADE: String = "res://tools/front_made.json"       # from which shots; tests/test_front.gd says when a picture is old
const SIZE := Vector2i(960, 540)
const ICON: int = 256


func _initialize() -> void:
	for game: String in SHOTS:
		var img := Image.load_from_file(ProjectSettings.globalize_path(shot(game))).get_region(CUT[game])
		img.convert(Image.FORMAT_RGB8)
		img.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
		img.save_jpg("res://front/%s.jpg" % game, 0.86)
	FileAccess.open(MADE, FileAccess.WRITE).store_string(JSON.stringify(marks(), "\t") + "\n")
	var icon := Image.create_empty(ICON, ICON, false, Image.FORMAT_RGBA8)
	for y in ICON:
		for x in ICON:
			var sum := Color(0, 0, 0, 0)
			for k in 4:
				var c := _paint(Vector2(x + 0.25 + 0.5 * (k % 2), y + 0.25 + 0.5 * (k >> 1)) / ICON)
				sum += Color(c.r * c.a, c.g * c.a, c.b * c.a, c.a)
			icon.set_pixel(x, y, Color(sum.r / sum.a, sum.g / sum.a, sum.b / sum.a, sum.a / 4.0) if sum.a > 0.0 else sum)
	icon.save_png("res://front/icon.png")
	quit()


static func shot(game: String) -> String:
	return "res://games/%s/shots/%s.png" % [game, SHOTS[game]]


## What each picture is made from: the content of the shot and the part of it.
static func marks() -> Dictionary:
	var out := {}
	for game: String in SHOTS:
		out[game] = "%s %s" % [FileAccess.get_md5(shot(game)), CUT[game]]
	return out


## A joystick whose ball is a lantern: warm light on a dark plum square.
func _paint(p: Vector2) -> Color:
	var q := (p - Vector2(0.5, 0.5)).abs() - Vector2(0.28, 0.28)
	if Vector2(maxf(q.x, 0), maxf(q.y, 0)).length() > 0.2:
		return Color(0, 0, 0, 0)
	var ball := Vector2(0.5, 0.35)
	var far := p.distance_to(ball)
	var c := Color("#2b1d44").lerp(Color("#160f26"), p.y).lerp(Color("#ff9a4c"), 0.62 * exp(-far * far * 16.0))
	if absf(p.x - 0.5) < 0.034 and p.y > 0.4 and p.y < 0.72:
		c = Color("#cfc4e6") if p.x < 0.5 else Color("#8f83ad")
	var base := (p - Vector2(0.5, 0.74)) / Vector2(0.27, 0.095)
	if base.length() < 1.0:
		c = Color("#e8514a").lerp(Color("#7a1f3c"), clampf(base.y * 0.5 + 0.5, 0, 1))
	base = (p - Vector2(0.5, 0.725)) / Vector2(0.1, 0.03)
	if base.length() < 1.0:
		c = Color("#3a1230")
	if far < 0.165:
		var lit := clampf(1.0 - p.distance_to(ball + Vector2(-0.05, -0.055)) / 0.2, 0, 1)
		c = Color("#ff8a3c").lerp(Color("#fff2c4"), lit)
	return c
