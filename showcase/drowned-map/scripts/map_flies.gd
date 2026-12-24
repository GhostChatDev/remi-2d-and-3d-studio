class_name MapFlies
extends Node2D
## What the first lamp wakes: a ring of light goes through the meadow, and hundreds of small lights rise out of the grass, near the lamp first.
##   MapFlies.rise(stage, lamp)

const COUNT: int = 190
const WIDE: float = 1500.0
const GOES: float = 9.5                  # px a step the waking goes to both sides
const BALL: float = 620.0                # px from the lamp to where its light ends

static var _soft: Texture2D = null

var stage: MapStage
var at: Vector2
var _t: int = 0
var _list: Array[Dictionary] = []


static func rise(s: MapStage, lamp: Vector2, now_there: bool = false) -> MapFlies:
	var f := MapFlies.new()
	f.stage = s
	f.at = lamp
	f._t = 900 if now_there else 0
	var dice := RandomNumberGenerator.new()
	dice.seed = 12
	for i in COUNT:
		var x := lamp.x + dice.randf_range(-1.0, 1.0) * WIDE
		if x < 40.0 or x > s.wide() - 40.0:
			continue
		f._list.append({"home": Vector2(x, float(s.place.ground.top(x)) - 10.0), "from": int(absf(x - lamp.x) / GOES) + dice.randi_range(0, 50), "high": dice.randf_range(40.0, 430.0) * (1.0 if dice.randf() > 0.4 else 0.4), "beat": dice.randf_range(0.01, 0.03), "own": dice.randf() * TAU, "size": dice.randf_range(2.2, 5.0)})
	f.z_as_relative = false
	f.z_index = 7
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	f.material = m
	s.place.add_child(f)
	return f


func _physics_process(_delta: float) -> void:
	_t += 1
	queue_redraw()


## The lamp itself: a great warm ball that reaches the grass. It falls off softly, with a fine grain: rings of one colour each were seen in the sky.
static func _ball() -> Texture2D:
	if _soft == null:
		var dice := RandomNumberGenerator.new()
		dice.seed = 3
		var img := Image.create_empty(256, 256, false, Image.FORMAT_RGBA8)
		for y in 256:
			for x in 256:
				var far := clampf(Vector2(x - 127.5, y - 127.5).length() / 127.5, 0.0, 1.0)
				var much := 0.23 * pow(1.0 - far, 1.6) * 255.0 + dice.randf_range(-0.5, 0.5)
				img.set_pixel(x, y, Color(1.0, 0.58, 0.22, clampf(roundf(much), 0.0, 255.0) / 255.0))
		_soft = ImageTexture.create_from_image(img)
	return _soft


func _draw() -> void:
	var view := ActWorld.camera.view() if ActWorld.camera != null else Rect2i()
	var ring := _t * GOES
	var warm := smoothstep(0.0, 90.0, _t) * (0.96 + 0.04 * sin(_t * 0.07))
	draw_texture_rect(_ball(), Rect2(at - Vector2.ONE * BALL, Vector2.ONE * BALL * 2.0), false, Color(1, 1, 1, warm))
	draw_circle(at, 30.0, Color(1.0, 0.80, 0.45, 0.35 * warm))
	if ring < WIDE * 1.4:                          # the light that runs through the grass
		for side: float in [-1.0, 1.0]:
			var x := at.x + side * ring
			var y := float(stage.place.ground.top(clampf(x, 0.0, stage.wide())))
			var a := 0.20 * (1.0 - ring / (WIDE * 1.4))
			for i in 5:
				draw_circle(Vector2(x, y - 20.0), 170.0 - i * 30.0, Color(1.0, 0.72, 0.32, a * 0.32))
	for f in _list:
		var age: int = _t - f.from
		if age < 0:
			continue
		var up := 1.0 - exp(-age / 110.0)
		var p: Vector2 = f.home + Vector2(26.0 * sin(age * f.beat + f.own) + 12.0 * sin(age * 0.041 + f.own * 2.0), -f.high * up + 12.0 * sin(age * f.beat * 1.7 + f.own))
		if not Rect2(view).grow(40.0).has_point(p):
			continue
		var glim := clampf(age / 30.0, 0.0, 1.0) * (0.55 + 0.45 * sin(age * 0.05 + f.own * 3.0))
		draw_circle(p, f.size * 4.6, Color(1.0, 0.70, 0.28, 0.07 * glim))
		draw_circle(p, f.size * 2.3, Color(1.0, 0.78, 0.36, 0.16 * glim))
		draw_circle(p, f.size, Color(1.0, 0.93, 0.66, 0.85 * glim))
