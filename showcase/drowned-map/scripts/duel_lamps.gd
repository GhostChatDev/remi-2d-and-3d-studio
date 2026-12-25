class_name DuelLamps
extends Node2D
## The lamps that hang on a duelist are his lamps of life: they glow, they flicker when his balance goes, and with each final stroke one goes out in smoke; the boards on his shoulders fly.
##   DuelLamps.on(foe, skin, ["lamp_b_1", "lamp_a_1"])         in the order in which they go out

const WARM: Color = Color("#ffb354")
const DARK: Color = Color("#1f1c28")
const HANGS: float = 0.043                 # body heights of him from the bone to the flame

var foe: CmbFoe
var skin: PntSkin
var bones: Array[String] = []
var out: int = 0
var tones: Dictionary = {}                 # lamp -> colour, when it does not burn like the others
var smoke: Array[Dictionary] = []
var _glow: GradientTexture2D
var _light: Node2D
var _t: int = 0
var _flare: float = 0.0


static func on(who: CmbFoe, its: PntSkin, which: Array[String]) -> DuelLamps:
	var l := DuelLamps.new()
	l.foe = who
	l.skin = its
	l.bones = which
	l.top_level = true
	l.z_index = who.z_index + 1
	l._glow = GradientTexture2D.new()
	l._glow.gradient = Gradient.new()
	l._glow.gradient.offsets = PackedFloat32Array([0.0, 0.18, 0.5, 1.0])
	l._glow.gradient.colors = PackedColorArray([Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.34), Color(1, 1, 1, 0.09), Color(1, 1, 1, 0)])
	l._glow.fill = GradientTexture2D.FILL_RADIAL
	l._glow.fill_from = Vector2(0.5, 0.5)
	l._glow.fill_to = Vector2(1.0, 0.5)
	l._glow.width = 128
	l._glow.height = 128
	l._light = Node2D.new()
	l._light.material = CanvasItemMaterial.new()
	(l._light.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	l._light.draw.connect(l._shine)
	l.add_child(l._light)
	who.lamp_out.connect(l._goes_out)
	who.add_child(l)
	return l


func where(i: int) -> Vector2:
	var s := skin.body.solve
	var b: int = skin.fig.id[bones[i]]
	var p := s.spot[b] + s.turn[b] * Vector3(0, -HANGS, 0)
	return foe.drawn_at() + PntSolve.seen(p) * skin.tall * Vector2(skin.body.facing, 1)


func _goes_out(_f: CmbFoe, _left: int) -> void:
	if out >= bones.size():
		return
	var at := where(out)
	for i in 14:
		smoke.append({"at": at, "v": Vector2(randf_range(-0.6, 0.6), randf_range(-1.6, -0.5)), "age": -i * 1.5, "life": randf_range(50, 90), "r": randf_range(0.02, 0.045)})
	if out == 0:
		foe.data["armour"] = 1.0               # else the skin puts them on again; and they never mend
		foe.data["mends"] = 1 << 30
		foe.plates = 0.0
		skin.body.plates_off()
	out += 1
	_flare = 1.0


func _physics_process(_delta: float) -> void:
	if ActStep.running():
		_t += 1
		_flare = maxf(_flare - 0.012, 0.0)
		for s in smoke:
			s.age += 1.0
			if s.age > 0.0:
				s.at += s.v + Vector2(sin(s.age * 0.09 + s.r * 90.0) * 0.5, 0)
				s.v *= 0.985
		smoke = smoke.filter(func(s: Dictionary) -> bool: return s.age < s.life)
	queue_redraw()
	_light.queue_redraw()


## How bright: it breathes, and it gutters while his balance is nearly gone. The last one burns higher.
func power(i: int) -> float:
	if i < out:
		return 0.0
	var p := 0.88 + 0.08 * sin(_t * 0.13 + i * 2.0) + 0.05 * sin(_t * 0.41 + i)
	var worn := foe.duel.balance.part() if foe.duel != null else 0.0
	p *= 1.0 - 0.45 * smoothstep(0.75, 1.0, worn) * (0.5 + 0.5 * sin(_t * 0.9))
	return p * (1.0 + 0.5 * _flare + 0.25 * float(out > 0))


func _draw() -> void:
	for i in mini(out, bones.size()):
		draw_circle(where(i), 0.030 * skin.tall, Color(DARK, 0.86), true, -1.0, true)
	for s in smoke:
		if s.age > 0.0:
			var u: float = s.age / s.life
			draw_circle(s.at, skin.tall * float(s.r) * (0.5 + 1.6 * u), Color(0.55, 0.52, 0.58, 0.34 * (1.0 - u) * minf(u * 8.0, 1.0)), true, -1.0, true)


func _shine() -> void:
	for i in bones.size():
		var p := power(i)
		if p <= 0.0:
			continue
		var r := skin.tall * 0.42 * p
		_light.draw_texture_rect(_glow, Rect2(where(i) - Vector2.ONE * r, Vector2.ONE * r * 2.0), false, tones[i] if tones.has(i) else WARM if out == 0 else WARM.lerp(Color("#ff7a3a"), 0.45))
