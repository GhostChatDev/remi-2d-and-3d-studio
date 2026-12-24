shader_type spatial;
// The light of a burning lantern behind the body: a warm glow all round it, with broad soft flames that rise out of it.
// The bright edge along the body itself is arn_edge.gdshader.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float strength = 0.0;
uniform float clock = 0.0;
uniform vec4 tone : source_color = vec4(1.0, 0.62, 0.2, 1.0);

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 q = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);                       // x -1..1, y 0 at the floor, 1 at the top
	float sway = (noise(vec2(q.y * 2.2 - clock * 1.1, 7.0)) - 0.5) * 0.28 * q.y;
	float x = abs(q.x + sway);
	float n = noise(vec2((q.x + sway) * 3.2 + 3.0, q.y * 2.0 - clock * 1.7)) * 0.66 + noise(vec2(q.x * 6.5, q.y * 3.8 - clock * 3.1)) * 0.34;
	float wide = 0.92 * sqrt(clamp(q.y * 5.0, 0.0, 1.0)) * (1.0 - 0.62 * q.y * q.y);
	float body = 1.0 - x / max(wide, 0.05);                            // 1 in the middle, 0 at the side
	float flame = smoothstep(0.0, 0.85, body + (n - 0.62) * (0.9 + 1.5 * q.y));
	float glow = clamp(1.0 - length(vec2(q.x, (q.y - 0.46) * 1.9)), 0.0, 1.0);
	float edge = smoothstep(0.0, 0.14, q.y) * smoothstep(1.0, 0.66, q.y) * smoothstep(0.92, 0.18, abs(q.x));
	ALBEDO = mix(tone.rgb * vec3(1.0, 0.72, 0.55), mix(tone.rgb, vec3(1.0, 0.86, 0.55), 0.5), flame);
	ALPHA = clamp((flame * 0.42 + glow * glow * 0.22) * edge * strength, 0.0, 1.0);
}
