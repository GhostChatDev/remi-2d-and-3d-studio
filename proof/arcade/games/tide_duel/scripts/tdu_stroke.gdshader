shader_type canvas_item;
// One stroke of a broad brush, for everything the five throw at each other. UV.x: along it, 0 begins and 1 is its head; UV.y: across it. COLOR: its paint; COLOR.a: how much of it is still there.
uniform float glow : hint_range(0.0, 1.0) = 0.0;      // 0: paint, 1: light

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float across = abs(UV.y - 0.5) * 2.0;
	float hair = noise(vec2(UV.x * 7.0, UV.y * 34.0));                 // the hairs of the brush run along it
	float fine = noise(vec2(UV.x * 22.0, UV.y * 90.0));
	float dry = mix(0.62, 0.06, smoothstep(0.0, 0.55, UV.x));          // where it began the brush runs dry
	float left = COLOR.a;
	float edge = 1.0 - across - 0.20 * noise(vec2(UV.x * 16.0, UV.y * 3.0)) + 0.05;
	float body = smoothstep(0.0, 0.09, edge) * smoothstep(dry + (1.0 - left) * 0.95 - 0.10, dry + (1.0 - left) * 0.95 + 0.10, hair * 0.72 + fine * 0.28 + 0.24);
	vec3 paint = COLOR.rgb;
	vec3 deep = paint * vec3(0.30, 0.34, 0.46);
	vec3 pale = mix(paint, vec3(1.0, 0.985, 0.94), 0.74);
	float line = smoothstep(0.30, 0.16, edge);                         // a dark rim, so that it reads before any sky
	float core = smoothstep(0.52, 0.86, edge + 0.22 * (hair - 0.5));
	vec3 c = mix(mix(paint * (0.80 + 0.42 * hair), pale, core * 0.85), deep, line * (1.0 - glow));
	COLOR = vec4(c * (1.0 + 0.35 * glow), body * mix(1.0, 0.78, glow));
}
