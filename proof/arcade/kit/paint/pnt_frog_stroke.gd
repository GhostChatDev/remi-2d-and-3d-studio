class_name PntFrogStroke
extends PntSmear
## What the blow of a pencil leaves in the air: cut air, without colour. It flashes up and is gone again quickly, so that the eye is on him and on whom he hits.

const HIS_STANDS: int = 4                      # steps it is whole
const HIS_CRUMBLES: int = 10                   # steps until it is gone


func _init() -> void:
	super()
	for n in _nodes:
		(n.material as ShaderMaterial).shader = preload("pnt_frog_stroke.gdshader")


func step() -> void:
	if strokes.is_empty():
		return
	for s in strokes:
		s.age += 1
	strokes = strokes.filter(func(s: Dictionary) -> bool: return s.age < HIS_STANDS + HIS_CRUMBLES)
	_show()


func _show() -> void:
	super()
	for i in mini(strokes.size(), MOST):
		var m := _nodes[i].material as ShaderMaterial
		m.set_shader_parameter("old", clampf((strokes[i].age - HIS_STANDS + 1) / float(HIS_CRUMBLES), 0.0, 1.0) if strokes[i].age >= HIS_STANDS else 0.0)
