class_name MapBoat
extends Node2D
## Odo in his boat: he sits, he rows, he grows smaller towards the far water; his lantern stays to the last.
##   var boat := MapBoat.on(stage, Vector2(6740, water))

const LASTS: float = 840.0               # steps until he is only a light
const FAR: Vector2 = Vector2(210.0, -168.0)     # px he goes in the picture, to the side and up to the far water
const BOW: float = 96.0                  # px his way swings out to the right
const SMALL: float = 0.17
const BEAT: float = 74.0                 # steps for one stroke of the oars

var stage: MapStage
var things: MapThings
var odo: PntSkin
var _from: Vector2
var _t: float = 0.0
var _light: Node2D
var _oars: MapThings


static func on(s: MapStage, at: Vector2) -> MapBoat:
	var b := MapBoat.new()
	b.stage = s
	b._from = at
	b.position = at
	b.z_as_relative = false
	b.z_index = -23
	s.place.add_child(b)
	b.odo = PntSkin.wear(b, MapFolk.CAST + "odo", MapStage.TALL * 0.92)
	b.odo.fears = false
	b.odo.facing = -1.0                    # he looks back at the landing while he rows
	b.things = MapThings.on(s.place, -22)
	b._light = Node2D.new()
	b._light.z_as_relative = false
	b._light.z_index = -21
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	b._light.material = m
	b._light.draw.connect(b._glow)
	s.place.add_child(b._light)
	return b


func _exit_tree() -> void:
	for n: Node in [things, _light]:
		if is_instance_valid(n):
			n.queue_free()


func _physics_process(_delta: float) -> void:
	_t += 1.0
	var u := clampf(_t / LASTS, 0.0, 1.0)
	var go := pow(u, 1.25)
	var pull := sin(_t / BEAT * TAU)
	var size := lerpf(1.0, SMALL, pow(u, 0.72))
	var at := _from + Vector2(FAR.x * go + BOW * sin(PI * pow(u, 0.6)) + pull * 7.0 * size, FAR.y * pow(u, 0.85) + sin(_t * 0.05) * 2.5 * size)
	position = at + Vector2(-12.0 * size, 34.0 * size)       # he sits: his legs are in the boat
	scale = Vector2.ONE * size
	rotation = 0.10 * pull
	var fades := 1.0 - smoothstep(0.86, 1.0, u)
	var l := stage.place.light_at(at + Vector2(0, -80))
	var dim := lerpf(1.0, 0.46, smoothstep(0.1, 0.8, u))
	odo.light((l.key as Color) * dim, l.rim, l.way, l.shade)
	odo.modulate.a = fades
	things.clear()
	things.show_at("oar", at + Vector2(30.0, -52.0) * size, 2.5 + 0.42 * pull, size, false, fades * 0.9)
	things.show_at("boat", at + Vector2(0, 14.0 * size), 0.012 * pull, size, false, fades)
	things.show_at("oar", at + Vector2(-6.0, -34.0) * size, 0.95 + 0.42 * pull, size, false, fades)
	_light.position = MapThings.lamp_of("boat", at + Vector2(0, 14.0 * size), 0.012 * pull, size)
	_light.scale = Vector2.ONE * lerpf(1.0, 0.30, u)
	_light.queue_redraw()


## A warm ball of light, and its long shiver on the water.
func _glow() -> void:
	var beat := 1.0 + 0.05 * sin(_t * 0.31) + 0.04 * sin(_t * 0.13)
	for i in 9:
		_light.draw_circle(Vector2.ZERO, (150.0 - i * 16.0) * beat, Color(1.0, 0.62, 0.24, 0.028 + i * 0.006))
	_light.draw_circle(Vector2.ZERO, 11.0, Color(1.0, 0.86, 0.55, 0.9))
	var water := (_from.y + FAR.y * pow(clampf(_t / LASTS, 0.0, 1.0), 0.85) - _light.position.y) / _light.scale.y
	for i in 7:
		var w := 46.0 - i * 5.0 + 9.0 * sin(_t * 0.09 + i * 1.7)
		_light.draw_line(Vector2(-w + 6.0 * sin(_t * 0.05 + i), water + 30.0 + i * 15.0), Vector2(w + 6.0 * sin(_t * 0.05 + i), water + 30.0 + i * 15.0), Color(1.0, 0.66, 0.30, 0.30 - i * 0.035), 5.0, true)
