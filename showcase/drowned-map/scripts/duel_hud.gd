class_name DuelHud
extends Control
## Health and balance of a duel, small and round: on the left Remi, on the right the other one with his lamps. The outer ring is health, the inner one is what is lost of the balance:
## not there while it is whole, it closes and glows before it breaks.
##   var hud := DuelHud.over(canvas_layer, hero);  hud.foe = foe

const INK: Color = Color(0.13, 0.11, 0.16, 0.72)
const PAPER: Color = Color("#f7ecd0")
const LIFE: Color = Color("#e9a24a")
const LOST: Color = Color("#8c3b2c")
const WEARS: Color = Color("#f7ecd0")
const BREAKS: Color = Color("#ff6a3c")
const R: float = 46.0
const EDGE: Vector2 = Vector2(92, 92)

var hero: CmbHero
var foe: CmbFoe = null
var alone: bool = false                    # only the other one: his own health stands elsewhere
var safe: Vector4 = Vector4.ZERO           # left, top, right, bottom: what a phone has cut off
var _late: Array[float] = [1.0, 1.0]
var _life: Array[float] = [1.0, 1.0]
var _wear: Array[float] = [0.0, 0.0]
var _t: int = 0


static func over(layer: Node, who: CmbHero) -> DuelHud:
	var h := DuelHud.new()
	h.hero = who
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(h)
	return h


func _physics_process(_delta: float) -> void:
	_t += 1
	if is_instance_valid(hero):
		_moves(0, clampf(float(hero.hp) / hero.feel.max_hp, 0.0, 1.0), hero.guard.balance.part() if hero.guard != null else 0.0)
	if _has_foe():
		_moves(1, clampf(float(foe.hp) / int(foe.data.hp), 0.0, 1.0) if foe.st != "dead" else 0.0, foe.duel.balance.part() if foe.st != "dead" else 0.0)
	queue_redraw()


func _has_foe() -> bool:
	return is_instance_valid(foe) and foe.duel != null and not foe.duel.n.get("teacher", false)


func _moves(i: int, life: float, wear: float) -> void:
	_life[i] = lerpf(_life[i], life, 0.35)
	_late[i] = maxf(move_toward(_late[i], life, 0.006), _life[i])
	_wear[i] = lerpf(_wear[i], wear, 0.3)


func _draw() -> void:
	var k := size.y / 1080.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * k)
	var wide := size.x / k
	if not alone:
		_ring(0, EDGE + Vector2(safe.x, safe.y) / k, 1.0)
		_nib(EDGE + Vector2(safe.x, safe.y) / k)
	if _has_foe():
		var at := Vector2(wide - EDGE.x - safe.z / k, EDGE.y + safe.y / k)
		_ring(1, at, -1.0)
		var lamps := int(foe.duel.n.lamps)
		for i in lamps:
			_lamp(at + Vector2((i - (lamps - 1) * 0.5) * 26.0, 1.0), i < foe.duel.lamps)


func _ring(i: int, at: Vector2, way: float) -> void:
	draw_circle(at, R + 9.0, INK, true, -1.0, true)
	var top := -PI * 0.5
	draw_arc(at, R, 0.0, TAU, 64, Color(PAPER, 0.16), 8.0, true)
	if _late[i] > _life[i] + 0.004:
		draw_arc(at, R, top + way * TAU * _life[i], top + way * TAU * _late[i], 32, LOST, 8.0, true)
	if _life[i] > 0.005:
		draw_arc(at, R, top, top + way * TAU * _life[i], 64, LIFE, 8.0, true)
	var w := _wear[i]
	if w > 0.02:
		var c := WEARS.lerp(BREAKS, smoothstep(0.45, 0.9, w))
		var beats := 1.0 + (0.5 * sin(_t * 0.35) if w > 0.75 else 0.0)
		var half := PI * minf(w, 1.0)
		draw_arc(at, R - 11.0, PI * 0.5 - half, PI * 0.5 + half, 48, c, 5.0 + beats, true)


## The point of his pencil.
func _nib(at: Vector2) -> void:
	draw_colored_polygon([at + Vector2(-9, 16), at + Vector2(9, 16), at + Vector2(9, -4), at + Vector2(0, -22), at + Vector2(-9, -4)], Color("#d98f3e"))
	draw_colored_polygon([at + Vector2(-9, -4), at + Vector2(9, -4), at + Vector2(0, -22)], PAPER)
	draw_colored_polygon([at + Vector2(-3.4, -15), at + Vector2(3.4, -15), at + Vector2(0, -22)], Color("#2b2a30"))


func _lamp(at: Vector2, burns: bool) -> void:
	var c := Color("#ffbe5c") if burns else Color(PAPER, 0.22)
	draw_line(at + Vector2(-6, -11), at + Vector2(6, -11), c, 3.0, true)
	draw_circle(at, 8.5, c, true, -1.0, true)
	draw_line(at + Vector2(-5, 11), at + Vector2(5, 11), c, 3.0, true)
	if burns:
		draw_circle(at, 3.6 + 0.5 * sin(_t * 0.2), Color("#fff4d0"), true, -1.0, true)
