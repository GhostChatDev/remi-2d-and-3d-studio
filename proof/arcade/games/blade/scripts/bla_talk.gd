class_name BlaTalk
extends RefCounted
## Short talks with portraits. Letters run in; a press shows the whole line, the next one goes on; holding dash skips all of it.

const RATE: float = 1.2              # letters a step
static var story: Dictionary = {}
static var faces: Dictionary = {}

var lines: Array = []
var i: int = 0
var shown: float = 0.0
var steps: int = 0


static func book() -> Dictionary:
	if story.is_empty():
		story = JSON.parse_string(FileAccess.get_file_as_string("res://games/blade/data/story.json"))
	return story


static func start(id: String) -> BlaTalk:
	var t := BlaTalk.new()
	t.lines = book().get(id, [])
	return t


func over() -> bool:
	return i >= lines.size()


func text() -> String:
	return SprFont.wrap(lines[i][1], 218)


func step() -> void:
	steps += 1
	if over():
		return
	var before := int(shown)
	shown = minf(shown + RATE, text().length())
	if int(shown) != before and int(shown) % 4 == 0:
		SndBox.play("menu", null, 0.2)


func press() -> void:
	if over():
		return
	if shown < text().length():
		shown = text().length()
	else:
		i += 1
		shown = 0.0
		SndBox.play("select")


static func face(who: String) -> Texture2D:
	if not faces.has(who):          # kept: a canvas does not hold what it draws
		faces[who] = load("res://games/blade/art/face_%s.png" % who)
	return faces[who]


func draw(c: CanvasItem) -> void:
	if over():
		return
	var who: String = lines[i][0]
	var mine := who in ["sael", "odd"]
	var slide := maxf(6.0 - shown, 0.0) if i == 0 else 0.0
	var r := Rect2(8, 122 + slide * 4.0, 304, 52)
	c.draw_rect(r.grow(1), Color("#ffb45a") if mine else Color("#ff5a6c"))
	c.draw_rect(r, Color("#140e22"))
	c.draw_rect(Rect2(r.position, Vector2(304, 1)), Color("#40345c"))
	var at := r.position + Vector2(4 if mine else 256, 4)
	c.draw_rect(Rect2(at - Vector2.ONE, Vector2(46, 46)), Color("#40345c"))
	c.draw_rect(Rect2(at, Vector2(44, 44)), Color("#2c2448") if mine else Color("#4a1c34"))
	c.draw_texture_rect(face(who), Rect2(at, Vector2(44 if mine else -44, 44)), false)
	var x := r.position.x + (56 if mine else 10)
	SprFont.draw(c, book().names[who], Vector2(x, r.position.y + 5), Color("#ffb45a") if mine else Color("#ff8a9c"))
	SprFont.draw(c, text(), Vector2(x, r.position.y + 17), Color("#f8f0e0"), {"shown": int(shown)})
	if shown >= text().length() and steps / 16 % 2 == 0:
		SprFont.draw(c, "↓", Vector2(x + 226, r.position.y + 41), BlaFx.GOLD)
