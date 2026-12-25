class_name MapEnd
extends Control
## The end of a story on the open picture: its name in Remi's hand, what he has become, and what comes next.

var tale: TalGame
var look: TalLook
var t: int = 0
var lines: Array = []


static func over(g: MapGame, story: int = 1) -> MapEnd:
	var e := MapEnd.new()
	e.tale = g.tale
	e.look = g.screens.look
	var s := "" if story == 1 else "%d" % story
	var facts := {"level": g.tale.now.level, "skills": g.tale.now.skills.size(), "chain": int(g.tale.now.get("chain", 0))}
	e.lines = [[g.tale.book.t("map_ui.end_title" + s), 3.4, 0.36, 60], [g.tale.book.t("map_ui.end_of" + s), 1.5, 0.47, 130], [g.tale.book.t("map_ui.end_facts", facts), 1.2, 0.56, 200], [g.tale.book.t("map_ui.end_next" + s), 1.3, 0.66, 290]]
	e.mouse_filter = MOUSE_FILTER_IGNORE
	e.set_anchors_preset(PRESET_FULL_RECT)
	g.layer.add_child(e)
	return e


func _physics_process(_delta: float) -> void:
	t += 1
	queue_redraw()


func _draw() -> void:
	var font: Font = look.theme.default_font
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.05, 0.12, 0.40 * smoothstep(0.0, 70.0, t)))
	for l: Array in lines:
		var a := smoothstep(float(l[3]), float(l[3]) + 50.0, t)
		if a <= 0.0:
			continue
		var px := int(look.size * float(l[1]))
		var wide := font.get_string_size(l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		if wide > size.x * 0.9:
			px = int(px * size.x * 0.9 / wide)
			wide = size.x * 0.9
		var at := Vector2((size.x - wide) * 0.5, size.y * float(l[2]) + (1.0 - a) * 12.0)
		draw_string_outline(font, at, l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, px, maxi(px / 5, 4), Color(0.12, 0.07, 0.10, 0.75 * a))
		draw_string(font, at, l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(1.0, 0.94, 0.80, a))
