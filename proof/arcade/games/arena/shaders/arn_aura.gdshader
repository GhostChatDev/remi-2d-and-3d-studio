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
	float n = noise(vec2(q.x * 5.0 + 3.0, q.y * 2.6 - clock * 2.4)) * 0.62 + noise(vec2(q.x * 11.0, q.y * 5.6 - clock * 4.6)) * 0.38;
	float shape = 1.0 - abs(q.x) / (0.80 - 0.40 * q.y) - q.y * 0.42;
	float flame = smoothstep(0.02, 0.42, shape + (n - 0.5) * 1.5);
	float rim = smoothstep(0.06, 0.40, q.y) * smoothstep(1.0, 0.72, q.y) * smoothstep(1.0, 0.70, abs(q.x));
	float line = flame * (1.0 - flame) * 4.0;                       // the edge of a tongue is what one sees
	ALBEDO = mix(tone.rgb, vec3(1.0, 0.90, 0.62), flame * flame * 0.6);
	ALPHA = clamp((flame * 0.22 + line * 0.62) * rim * strength, 0.0, 1.0);
}
