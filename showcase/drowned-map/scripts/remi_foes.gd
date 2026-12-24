class_name RemiFoes
extends Node2D
## A foe of kit combo for this game: painted, without the small pixel marks of the kit; what warns of its blow is a mark that looks written with a pencil.
##   RemiFoes.dress(scene.foe("grunt", at, {...}), "res://art/foes/plum")

const HEART: Color = Color("#f3a04d")
const LEAD: Color = Color("#2b2730")
const FLASH: float = 0.25                  # of the white that the kit gives a body that is hit: nobody turns into a white paper figure

var foe: CmbFoe


static func dress(f: CmbFoe, folder: String) -> PntSkin:
	PntSkin.flash_most = FLASH
	var skin := PntSkin.wear(f, folder)
	f.self_modulate.a = 0.0
	var mark := RemiFoes.new()
	mark.foe = f
	mark.z_index = 4
	f.add_child(mark)
	return skin


func _physics_process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if foe == null or foe.st != "warn":
		return
	var h := float(foe.hero_px)
	var u := smoothstep(0.0, 6.0, foe.t)
	var at := Vector2(0, -float(foe.size.y) - h * (0.10 + 0.10 * u))
	var lean := Vector2(0.18, -1.0).normalized() * h * 0.20 * u
	for one: Array in [[LEAD, 0.030], [HEART, 0.016]]:
		var c: Color = one[0]
		var w: float = one[1] * h
		draw_colored_polygon([at + Vector2(-w * 0.35, 0), at + Vector2(w * 0.35, 0), at + lean + Vector2(w, 0), at + lean + Vector2(-w * 0.6, -w * 0.8)], c)
		draw_circle(at + Vector2(-0.004, 0.042) * h, w * 0.75, c, true, -1.0, true)
