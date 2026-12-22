class_name CasDark
extends ColorRect
## Night over the picture, with holes where candles burn: a multiply pass with stepped, dithered edges, and thin fog that
## drifts along the floors. Lights are asked for in every step: {"at", "r" px, "c" colour}.

const MOST: int = 28
const CODE: String = "
shader_type canvas_item;
render_mode unshaded, %s;
uniform vec4 lights[28];
uniform vec4 tints[28];
uniform int count = 0;
uniform vec3 night : source_color = vec3(0.42, 0.42, 0.62);
uniform vec2 corner;
uniform float clock = 0.0;
uniform float fog = 0.0;
uniform vec3 mist : source_color = vec3(0.5, 0.6, 0.8);
varying vec2 px;
float bayer(vec2 p) {
	ivec2 i = ivec2(p) & ivec2(3);
	int m[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[i.y * 4 + i.x]) + 0.5) / 16.0;
}
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float cloud(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() { px = VERTEX; }
void fragment() {
	vec2 p = floor(px);
	float d = bayer(p);
%s
}"
const NIGHT: String = "
	vec3 sum = night;
	for (int i = 0; i < count; i++) {
		float far = length((p - lights[i].xy) * vec2(1.0, 1.15)) / lights[i].z;
		float s = clamp(1.0 - far, 0.0, 1.0);
		s = floor(s * 5.0 + d) / 5.0;
		sum += tints[i].rgb * s * lights[i].w;
	}
	COLOR = vec4(min(sum, vec3(1.18, 1.12, 1.05)), 1.0);"
const FOG: String = "
	vec2 w = p + corner;
	float c = cloud(vec2(w.x * 0.018 + clock * 0.004, w.y * 0.05)) * 0.6 + cloud(vec2(w.x * 0.045 - clock * 0.007, w.y * 0.11 + 7.0)) * 0.4;
	float low = smoothstep(60.0, 180.0, p.y);
	float a = floor(c * low * fog * 6.0 + d) / 6.0 * 0.42;
	vec3 glow = vec3(0.0);
	for (int i = 0; i < count; i++) { glow += tints[i].rgb * clamp(1.0 - length(p - lights[i].xy) / lights[i].z, 0.0, 1.0) * 0.35; }
	COLOR = vec4(mist + glow, a);"

static var shaders: Array[Shader] = []

var asked: Array[Dictionary] = []


static func make(foggy: bool, night: Color, mist: Color = Color("#7f9cc8"), thick: float = 1.0) -> CasDark:
	if shaders.is_empty():
		for i in 2:
			var s := Shader.new()
			s.code = CODE % (["blend_mul", NIGHT] if i == 0 else ["blend_mix", FOG])
			shaders.append(s)
	var d := CasDark.new()
	var m := ShaderMaterial.new()
	m.shader = shaders[1 if foggy else 0]
	m.set_shader_parameter("night", night)
	m.set_shader_parameter("mist", mist)
	m.set_shader_parameter("fog", thick)
	d.material = m
	d.size = Vector2(320, 180)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.z_index = 39 if foggy else 40
	return d


## Called by the stage after the camera has moved.
func show_lights(list: Array[Dictionary], at: Vector2, clock: int) -> void:
	position = at
	var spots: Array[Vector4] = []
	var tints: Array[Vector4] = []
	for l in list:
		var p: Vector2 = l.at - at
		var r: float = l.r
		if p.x < -r or p.x > 320 + r or p.y < -r or p.y > 180 + r or spots.size() >= MOST:
			continue
		var c: Color = l.c
		spots.append(Vector4(roundf(p.x), roundf(p.y), r, l.get("w", 1.0)))
		tints.append(Vector4(c.r, c.g, c.b, 1.0))
	var n := spots.size()
	spots.resize(MOST)
	tints.resize(MOST)
	var m := material as ShaderMaterial
	m.set_shader_parameter("lights", spots)
	m.set_shader_parameter("tints", tints)
	m.set_shader_parameter("count", n)
	m.set_shader_parameter("corner", at)
	m.set_shader_parameter("clock", float(clock))
