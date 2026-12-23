shader_type spatial;
// Slabs of a quay, drawn: lines that break off, two tones, a painted ring worn by feet, the shadow of the houses.
render_mode unshaded, shadows_disabled;
uniform vec4 stone : source_color = vec4(0.905, 0.850, 0.690, 1.0);
uniform vec4 stone_two : source_color = vec4(0.870, 0.815, 0.655, 1.0);
uniform vec4 shade : source_color = vec4(0.700, 0.720, 0.610, 1.0);
uniform vec4 line_colour : source_color = vec4(0.560, 0.520, 0.440, 1.0);
uniform vec4 ring_colour : source_color = vec4(0.850, 0.500, 0.390, 1.0);
uniform float swap = 0.0;
uniform vec4 swap_colour : source_color = vec4(0.80, 0.16, 0.13, 1.0);
varying vec3 at;

float hash1(float p) {
	return fract(sin(p * 127.1) * 43758.5453);
}
float grain1(float x) {
	float i = floor(x);
	float f = fract(x);
	return mix(hash1(i), hash1(i + 1.0), f * f * (3.0 - 2.0 * f));
}
float grain2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n = i.x + i.y * 57.0;
	return mix(mix(hash1(n), hash1(n + 1.0), f.x), mix(hash1(n + 57.0), hash1(n + 58.0), f.x), f.y);
}
float cut(float v) {
	return clamp(v / clamp(fwidth(v), 1e-5, 0.30) + 0.5, 0.0, 1.0);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float deep = 0.92;
	float r = floor(at.z / deep);
	float wide = 1.55;
	float x = at.x + hash1(r + 4.0) * wide;
	float c = floor(x / wide);
	float tone = hash1(c * 3.1 + r * 7.7);
	vec3 col = mix(stone.rgb, stone_two.rgb, step(0.58, tone));
	// the houses throw a long shadow on both sides; the light lies where the fight is
	float left = -2.55 - at.x - 0.55 * at.z + 0.10 * step(0.5, fract(at.z * 0.45));
	float right = at.x - 3.10 + 0.62 * at.z;
	float in_shade = max(cut(left), cut(right));
	col = mix(col, shade.rgb * mix(1.0, 0.965, step(0.58, tone)), in_shade);
	// the ring
	float far = abs(length(at.xz * vec2(1.0, 1.12)) - 2.75) - 0.050;
	float worn = grain2(at.xz * 7.0) * 0.6 + grain2(at.xz * 23.0) * 0.4;
	col = mix(col, ring_colour.rgb * mix(1.0, 0.80, in_shade), cut(-far) * cut(worn - 0.36));
	// joints: a pen that lifts now and then
	float dz = min(fract(at.z / deep), 1.0 - fract(at.z / deep)) * deep;
	float dx = min(fract(x / wide), 1.0 - fract(x / wide)) * wide;
	float w1 = 0.0085 * (grain1(at.x * 1.9 + r * 13.0) * 1.7 - 0.42);
	float w2 = 0.0085 * (grain1(at.z * 2.7 + c * 11.0) * 1.7 - 0.42);
	float l = max(cut(w1 - dz), cut(w2 - dx));
	// short strokes on the stone
	vec2 q = vec2(at.x * 1.7, at.z * 5.0);
	vec2 cell = floor(q);
	float h = hash1(cell.x * 5.3 + cell.y * 17.7);
	vec2 f = fract(q) - vec2(0.5, 0.2 + 0.6 * hash1(h * 91.0));
	float stroke = 0.016 * (1.0 - pow(abs(f.x) / (0.12 + 0.25 * hash1(h * 33.0)), 2.0)) - abs(f.y + f.x * 0.12);
	l = max(l, cut(stroke) * step(0.80, h));
	col = mix(col, line_colour.rgb * mix(1.0, 0.85, in_shade), l);
	ALBEDO = mix(col, swap_colour.rgb * 0.82, swap);
}
