class_name ActJuice
extends Node2D
## What makes a hit felt: shake with trauma, sparks, damage numbers, a kick of the camera, a flash over the picture.
## Put one into the world. Everything can be called from anywhere (ActJuice.hit(...)); without one, nothing happens.
## ActJuice.calm = true (a setting for the player): no shake, no kick, no flash over the picture, fewer sparks.

const SHAKE_MAX: float = 5.0         # px at full trauma
const FADE: float = 0.05             # trauma lost in a step
const SPARKS_MAX: int = 160
const NUMBER_STEPS: int = 36

static var calm: bool = false
static var current: ActJuice = null

var trauma: float = 0.0              # 0..1, the shake is its square
var kick: Vector2 = Vector2.ZERO     # px, falls back quickly
var offset: Vector2i = Vector2i.ZERO # what the camera adds, whole px
var numbers: bool = true             # damage numbers on or off
var veil: float = 0.0                # flash over the picture, 0..1
var veil_colour: Color = Color.WHITE
var sparks: Array[Dictionary] = []   # {at, v, left, all, colour, size, fall}
var texts: Array[Dictionary] = []    # {at, left, text, colour}
var _dice := RandomNumberGenerator.new()


func _init() -> void:
	z_index = 50
	process_physics_priority = 90    # after the actors, before the camera


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


## The usual answer to a hit. `strength` 1..4 as in the hit events of the fighter; `dir` is where the blow goes.
static func hit(at: Vector2, strength: int, dir: Vector2 = Vector2.RIGHT, damage: int = 0, colour: Color = Color("#ffe9a8")) -> void:
	if current == null:
		return
	shake(0.12 + 0.16 * strength)
	push(dir.normalized() * strength)
	current._spray(at, 3 + 3 * strength, colour, dir, 1.0 + 0.6 * strength)
	current.sparks.append({"at": at, "v": Vector2.ZERO, "left": 5, "all": 5, "colour": Color.WHITE, "size": 3 + 2 * strength, "fall": 0.0})
	if damage > 0 and current.numbers:
		number(at + Vector2(0, -10), str(damage))


static func shake(amount: float) -> void:
	if current != null and not calm:
		current.trauma = minf(current.trauma + amount, 1.0)


static func push(by: Vector2) -> void:
	if current != null and not calm:
		current.kick = (current.kick + by).limit_length(6.0)


static func flash(strength: float, colour: Color = Color.WHITE) -> void:
	if current != null and not calm:
		current.veil = clampf(strength, 0.0, 0.7)
		current.veil_colour = colour


## Pieces that fly to all sides: a broken wall, a beaten foe.
static func burst(at: Vector2, count: int, colour: Color) -> void:
	if current != null:
		current._spray(at, count, colour, Vector2.ZERO, 2.0)


## A little dust at the feet.
static func dust(at: Vector2, dir: float = 0.0) -> void:
	if current != null:
		current._spray(at, 3, Color(0.8, 0.82, 0.9, 0.7), Vector2(dir, -0.3), 0.7, 0.02)


static func number(at: Vector2, text: String, colour: Color = Color.WHITE) -> void:
	if current != null:
		current.texts.append({"at": at, "left": NUMBER_STEPS, "text": text, "colour": colour})


func _spray(at: Vector2, count: int, colour: Color, dir: Vector2, speed: float, fall: float = 0.12) -> void:
	for i in (ceili(count / 2.0) if calm else count):
		if sparks.size() >= SPARKS_MAX:
			sparks.pop_front()
		var angle := _dice.randf_range(-PI, PI) if dir == Vector2.ZERO else dir.angle() + _dice.randf_range(-0.8, 0.8)
		var steps := _dice.randi_range(10, 22)
		sparks.append({"at": at, "v": Vector2.from_angle(angle) * speed * _dice.randf_range(0.4, 1.3), "left": steps, "all": steps, "colour": colour, "size": _dice.randi_range(1, 2), "fall": fall})


func _physics_process(_delta: float) -> void:
	# The shake goes on while everyone is frozen: that is what sells the freeze.
	trauma = maxf(trauma - FADE, 0.0)
	kick = kick.move_toward(Vector2.ZERO, 0.8)
	veil = 0.0 if calm else maxf(veil - 0.06, 0.0)
	var power := trauma * trauma * SHAKE_MAX
	offset = Vector2i.ZERO if calm else Vector2i((Vector2(_dice.randf_range(-power, power), _dice.randf_range(-power, power)) + kick).round())
	if ActStep.running():
		for s in sparks:
			s.at += s.v
			s.v.y += s.fall
			s.left -= 1
		sparks = sparks.filter(func(s: Dictionary) -> bool: return s.left > 0)
		for t in texts:
			t.left -= 1
			t.at.y -= 0.8 if t.left > NUMBER_STEPS - 14 else 0.1
		texts = texts.filter(func(t: Dictionary) -> bool: return t.left > 0)
	queue_redraw()


func _draw() -> void:
	for s in sparks:
		var at: Vector2 = s.at.round()
		if s.size > 2:       # the star of a hit
			var r: float = s.size * (0.6 + 0.4 * s.left / s.all)
			draw_colored_polygon([at + Vector2(-r, 0), at + Vector2(0, -r * 0.3), at + Vector2(r, 0), at + Vector2(0, r * 0.3)], s.colour)
			draw_colored_polygon([at + Vector2(0, -r), at + Vector2(r * 0.3, 0), at + Vector2(0, r), at + Vector2(-r * 0.3, 0)], s.colour)
		else:
			draw_rect(Rect2(at, Vector2(s.size, s.size)), s.colour)
	for t in texts:
		ActText.write(self, t.at.round(), t.text, t.colour if t.left > 8 or t.left % 2 == 0 else Color.TRANSPARENT, true)
	if veil > 0.0:
		draw_rect(Rect2(ActWorld.view()).grow(8), Color(veil_colour, veil))
