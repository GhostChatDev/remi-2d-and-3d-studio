shader_type spatial;
// What does not shine: dust, drops, splinters, the soft shadow under a body.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

varying flat vec3 mark;
varying vec4 tint;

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

void vertex() {
	mark = INSTANCE_CUSTOM.xyz;
	tint = COLOR;
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	int kind = int(mark.x + 0.5);
	vec3 c = tint.rgb;
	float a = 0.0;
	if (kind == 4) {                                  // dust
		float n = noise(q * 2.2 + mark.y * 40.0) * 0.65 + noise(q * 5.0 + mark.y * 70.0) * 0.35;
		a = smoothstep(1.0, 0.25, r + (n - 0.5) * 0.9) * smoothstep(mark.z * 0.7 - 0.2, mark.z * 0.7 + 0.35, n);
		c *= 0.8 + 0.5 * n - q.y * 0.15;
	} else if (kind == 5) {                           // drop
		a = smoothstep(1.0, 0.7, r);
		c += 0.5 * smoothstep(0.5, 0.1, length(q - vec2(-0.25, -0.3)));
	} else if (kind == 8) {                           // splinter
		a = step(abs(q.x) + abs(q.y) * (0.7 + mark.y * 0.6), 0.9);
		c *= 0.7 + 0.6 * step(q.x, q.y * 0.4);
	} else {                                          // shadow
		a = pow(max(0.0, 1.0 - r), 1.5);
	}
	ALBEDO = c;
	ALPHA = clamp(a * tint.a, 0.0, 1.0);
}
