class_name FxPulse
extends Node2D
## Light that a great blow throws on the wall behind: round, in four hard tones, it opens and goes out in some steps. It lies behind the hero.
##   pulse.flash(contact, 1.0, ramp)      pulse.step() in every step
## Lamps of the room can answer too:  pulse.lit.connect(func(at: Vector2, strength: float) -> void: ...)

signal lit(at: Vector2, strength: float)

const WIDE: float = 104.0              # px from its middle to its edge, when it is widest
const OPENS: Array[float] = [0.5, 0.85, 1.0, 1.0, 0.94, 0.86, 0.76, 0.64, 0.5]        # of WIDE, by step
const BRIGHT: float = 0.55

var tall: float = 1.0
var place: Vector2 = Vector2.ZERO
var strength: float = 0.0
var colour: Color = Color.WHITE
var t: int = 99


func _init() -> void:
	material = ShaderMaterial.new()
	material.shader = preload("fx_pulse.gdshader")


func flash(where: Vector2, how: float, ramp: PackedColorArray) -> void:
	if how <= 0.0:
		return
	place = where
	strength = how
	colour = ramp[2]
	t = 0
	lit.emit(where, how)


func step() -> void:
	if t < OPENS.size():
		t += 1 if ActStep.running() or t < 3 else 0       # it stands open while the hit holds
		queue_redraw()


func _draw() -> void:
	if t < OPENS.size():
		var r := WIDE * tall * OPENS[t]
		draw_colored_polygon([place + Vector2(-r, -r), place + Vector2(r, -r), place + Vector2(r, r), place + Vector2(-r, r)], Color(colour, BRIGHT * strength * OPENS[t]), [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN])
