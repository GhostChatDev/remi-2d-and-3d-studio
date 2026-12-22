class_name WarFx
extends Node3D
## Sparks, dust and embers: one pool, one mesh, one draw call, counted in steps. Also the short lights of blows.

const MOST: int = 260
const KINDS: Dictionary = {
	## many, speed, upwards, falls, lives (steps), size, colours
	"spark": [14, 6.5, 2.5, 14.0, 22, 0.055, [Color(1.0, 0.95, 0.75), Color(1.0, 0.70, 0.30)]],
	"steel": [22, 8.5, 2.0, 16.0, 20, 0.05, [Color(0.85, 0.95, 1.0), Color(1.0, 0.92, 0.65)]],
	"wound": [12, 4.0, 2.0, 12.0, 26, 0.085, [Color(0.45, 0.95, 0.85), Color(0.25, 0.60, 0.62)]],
	"dust": [9, 2.2, 0.8, -0.6, 34, 0.20, [Color(0.78, 0.72, 0.62, 0.45), Color(0.66, 0.62, 0.56, 0.4)]],
	"ember": [26, 2.6, 3.2, -2.0, 60, 0.07, [Color(1.0, 0.62, 0.22), Color(1.0, 0.85, 0.45)]],
	"splash": [20, 3.0, 5.0, 14.0, 34, 0.10, [Color(0.85, 0.95, 1.0, 0.8), Color(0.55, 0.80, 0.85, 0.7)]],
	"leaf": [6, 2.0, 2.5, 4.0, 40, 0.09, [Color(0.50, 0.62, 0.28), Color(0.38, 0.50, 0.24)]],
}

var _at := PackedVector3Array()
var _v := PackedVector3Array()
var _life := PackedInt32Array()
var _all := PackedInt32Array()
var _size := PackedFloat32Array()
var _fall := PackedFloat32Array()
var _color := PackedColorArray()
var _next: int = 0
var _live: int = 0
var _mm := MultiMesh.new()
var _rng := RandomNumberGenerator.new()
var _light := OmniLight3D.new()
var _light_left: int = 0


func _ready() -> void:
	_at.resize(MOST)
	_v.resize(MOST)
	_life.resize(MOST)
	_all.resize(MOST)
	_size.resize(MOST)
	_fall.resize(MOST)
	_color.resize(MOST)
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	q.material = m
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = q
	_mm.instance_count = MOST
	_mm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = _mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 4000.0
	add_child(node)
	_light.omni_range = 7.0
	_light.visible = false
	add_child(_light)


## `way`: where most of them fly.
func burst(kind: String, at: Vector3, way := Vector3.ZERO, share: float = 1.0) -> void:
	var k: Array = KINDS[kind]
	for i in maxi(1, int(int(k[0]) * share)):
		var n: int = _next
		_next = (_next + 1) % MOST
		var dir := Vector3(_rng.randfn(), _rng.randfn(), _rng.randfn()).normalized()
		_at[n] = at + dir * 0.08
		_v[n] = (dir + way * 0.9) * float(k[1]) * _rng.randf_range(0.4, 1.1) + Vector3(0, float(k[2]) * _rng.randf(), 0)
		_fall[n] = k[3]
		_all[n] = int(int(k[4]) * _rng.randf_range(0.6, 1.2))
		_life[n] = _all[n]
		_size[n] = float(k[5]) * _rng.randf_range(0.6, 1.4)
		_color[n] = (k[6][0] as Color).lerp(k[6][1], _rng.randf())


func shine(at: Vector3, color: Color, power: float, steps: int) -> void:
	_light.position = at
	_light.light_color = color
	_light.light_energy = power
	_light.visible = true
	_light_left = steps


func step() -> void:
	if _light_left > 0:
		_light_left -= 1
		_light.light_energy *= 0.84
		_light.visible = _light_left > 0
	_live = 0
	for i in MOST:
		if _life[i] <= 0:
			continue
		_life[i] -= 1
		var x: float = float(_life[i]) / _all[i]
		_v[i] = Vector3(_v[i].x * 0.95, _v[i].y - _fall[i] / 60.0, _v[i].z * 0.95)
		_at[i] += _v[i] / 60.0
		var s: float = _size[i] * (minf(x * 2.0, 1.0) if _fall[i] > 0.0 else 1.6 - x)
		_mm.set_instance_transform(_live, Transform3D(Basis.IDENTITY.scaled(Vector3(s, s, s)), _at[i]))
		_mm.set_instance_color(_live, Color(_color[i], _color[i].a * minf(x * 2.0, 1.0)))
		_live += 1
	_mm.visible_instance_count = _live


func live() -> int:
	return _live
