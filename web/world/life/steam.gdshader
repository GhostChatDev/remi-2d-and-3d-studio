shader_type spatial;
// Steam of CityDrift: soft cards that always look at the eye, rise, grow and thin out. INSTANCE_CUSTOM: x = when it begins, y = its own number, z = size.
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
uniform float clock = 0.0;
uniform vec3 wind = vec3(0.0);
uniform vec3 light : source_color = vec3(0.75);
varying float age;
varying float seed;
void vertex() {
	float turn = clock / 5.2 + INSTANCE_CUSTOM.x;
	age = fract(turn);
	seed = fract(INSTANCE_CUSTOM.y * 7.3 + floor(turn) * 0.618);
	float s = INSTANCE_CUSTOM.z;
	float a = seed * 6.28;
	vec3 at = MODEL_MATRIX[3].xyz + vec3(cos(a), 0.0, sin(a)) * 0.13 * s;
	at.y += (3.1 * age - 0.7 * age * age) * s;
	at += wind * age * age * 1.5 + vec3(sin(clock * 0.7 + a), 0.0, cos(clock * 0.6 + a)) * 0.14 * age * s;
	float big = mix(0.34, 1.75, sqrt(age)) * s;
	float r = a + clock * 0.1 * (seed - 0.5);
	vec2 q = mat2(vec2(cos(r), sin(r)), vec2(-sin(r), cos(r))) * VERTEX.xy * big;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at + INV_VIEW_MATRIX[0].xyz * q.x + INV_VIEW_MATRIX[1].xyz * q.y, 1.0)).xyz;
}
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float soft(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float n = soft(p * 2.2 + seed * 40.0) * 0.65 + soft(p * 4.9 + seed * 90.0) * 0.35;
	float a = smoothstep(1.0, 0.1, length(p) + (n - 0.5) * 1.0);
	ALBEDO = light * (0.86 + 0.22 * n);
	ALPHA = a * smoothstep(0.0, 0.14, age) * (1.0 - smoothstep(0.35, 1.0, age)) * 0.22;
}
