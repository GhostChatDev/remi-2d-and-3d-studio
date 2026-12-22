shader_type spatial;
// The light of a burning lantern: tongues of flame that rise behind the body.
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
	vec2 q = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float n = noise(vec2(q.x * 3.6, q.y * 2.6 - clock * 2.6)) * 0.6 + noise(vec2(q.x * 8.0, q.y * 5.0 - clock * 4.4)) * 0.4;
	float wide = 0.62 * (1.0 - 0.55 * q.y) + (n - 0.5) * 0.55 * (0.3 + q.y);
	float edge = smoothstep(wide, wide - 0.38, abs(q.x));
	float flame = edge * smoothstep(0.0, 0.12, q.y) * smoothstep(1.0, 0.35, q.y + (n - 0.5) * 0.7);
	float line = edge * (1.0 - smoothstep(0.0, 0.30, wide - abs(q.x)));
	ALBEDO = mix(tone.rgb, vec3(1.0, 0.92, 0.7), flame * 0.5);
	ALPHA = clamp((flame * 0.34 + line * flame * 0.75) * strength, 0.0, 1.0);
}
