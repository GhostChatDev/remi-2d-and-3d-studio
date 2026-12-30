class_name TduVersus
extends Control
## Who against whom, painted large, before a duel. It also covers the moment in which the place is made.

const STEPS: int = 100

var left: int = 0                      ## steps still to go
var who: Array[String] = ["remi", "nerin"]
var where: String = ""


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false


func show_them(a: String, b: String, place: String) -> void:
	who = [a, b]
	where = place
	left = STEPS
	visible = true
	queue_redraw()


## True when it is over, by itself or by a press.
func step(fresh: int) -> bool:
	left -= 1
	if fresh != 0 and left < STEPS - 14 and left > 10:
		left = 10
	if left == STEPS - 14:
		SndLayers.play("hit", {"weight": 4, "material": "metal"})
	queue_redraw()
	visible = left > 0
	return left <= 0


func _draw() -> void:
	var k := maxf(size.x / 1920.0, size.y / 1080.0)
	var from := (size - Vector2(1920, 1080) * k) * 0.5
	var t := float(STEPS - left)
	var come := 1.0 - pow(1.0 - clampf(t / 14.0, 0.0, 1.0), 3.0)
	var leaves := 1.0 - clampf(left / 10.0, 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(TduHud.INK, 1.0 - leaves))
	for i in 2:
		var way := 1.0 if i == 0 else -1.0
		var slide := -way * ((1.0 - come) * 1300.0 + leaves * leaves * 1400.0)
		draw_set_transform(from + Vector2(slide, 0) * k, 0.0, Vector2.ONE * k)
		var one: Dictionary = TduBook.PEOPLE[who[i]]
		var own := Color(one.colour)
		var x := 0.0 if i == 0 else 1920.0
		draw_colored_polygon(PackedVector2Array([Vector2(x - 700 * way, -20), Vector2(960 + 96 * way * (1 if i == 0 else -1) - (0 if i == 0 else 0), -20), Vector2(960 - 96, 1100) if i == 0 else Vector2(960 - 96, 1100), Vector2(x - 700 * way, 1100)]), own.darkened(0.45))
		for n in 6:                        # strokes of a dry brush
			var y := 90.0 + n * 170.0
			var far := 520.0 + 60.0 * sin(n * 2.3 + i)
			draw_line(Vector2(x - 700 * way, y), Vector2(x + way * far, y - 60), Color(own, 0.30), 46.0 - 5.0 * (n % 3), true)
		var c := Vector2(x + way * 430.0 + way * t * 0.35, 460)
		var r := 262.0
		draw_circle(c, r + 20, TduHud.INK)
		draw_circle(c, r, own.darkened(0.25))
		TduHud.face_on(self, c, r, load("res://games/tide_duel/art/%s/face.webp" % one.art), way)
		draw_arc(c, r + 6, 0, TAU, 72, own.lightened(0.2), 14.0, true)
		TduHud.text_on(self, Vector2(c.x, 838), str(one.name).to_upper(), 100, TduHud.PAPER, 0, 26)
		TduHud.text_on(self, Vector2(c.x, 912), "\"%s\"" % one.talk[0], 40, Color("ffd9a0"), 0, 12)
	draw_set_transform(from, 0.0, Vector2.ONE * k)
	var hit := clampf((t - 14.0) / 5.0, 0.0, 1.0)
	if hit > 0.0 and leaves < 1.0:
		var big := int(lerpf(420.0, 210.0, hit))
		var shake := Vector2(sin(t * 2.4), cos(t * 1.9)) * maxf(24.0 - t, 0.0)
		draw_line(Vector2(1064, -20), Vector2(856, 1100), Color(TduHud.PAPER, 1.0 - leaves), 12.0, true)
		TduHud.text_on(self, Vector2(960, 530 + big * 0.18) + shake, "VS", big, Color("ffc861", 1.0 - leaves), 0, int(40 * (1.0 - leaves)))
		TduHud.text_on(self, Vector2(960, 1024), where, 42, Color(TduHud.PAPER, 1.0 - leaves), 0, int(12 * (1.0 - leaves)))
