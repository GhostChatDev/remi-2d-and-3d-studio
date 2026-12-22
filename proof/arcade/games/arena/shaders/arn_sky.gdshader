shader_type spatial;
// The dome behind everything: 0 night over a wet city, 1 the smoke of the foundry hall, 2 the sea at dusk, 3 the same sea at night.
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;

uniform int kind = 0;
uniform vec4 low : source_color;
uniform vec4 high : source_color;
uniform vec4 glow : source_color;
uniform float clock = 0.0;
uniform float dim = 0.0;

varying vec3 way;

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

float cloud(vec2 p) {
	return noise(p) * 0.5 + noise(p * 2.03 + 3.1) * 0.27 + noise(p * 4.1 + 9.7) * 0.15 + noise(p * 8.3) * 0.08;
}

void vertex() {
	way = VERTEX;
}

void fragment() {
	vec3 d = normalize(way);
	float up = clamp(d.y, 0.0, 1.0);
	vec3 c = mix(low.rgb, high.rgb, pow(up, 0.55));
	vec2 p = d.xz / (0.22 + up) + vec2(clock * 0.006, clock * 0.002);
	float puff = cloud(p * 1.6);
	if (kind == 0) {
		c += glow.rgb * smoothstep(0.42, 0.75, puff) * (1.0 - up) * 0.7;
		c += glow.rgb * pow(1.0 - up, 9.0) * 0.8;
	} else if (kind == 1) {
		c += glow.rgb * smoothstep(0.35, 0.8, cloud(p * 1.2 + vec2(0.0, -clock * 0.03))) * pow(1.0 - up, 2.5) * 0.9;
	} else {
		vec3 sun = normalize(vec3(0.42, 0.075, -0.90));
		float near = max(dot(d, sun), 0.0);
		float bank = smoothstep(0.45, 0.72, cloud(vec2(atan(d.x, d.z) * 4.0 + clock * 0.004, d.y * 13.0)));
		vec3 lit = mix(glow.rgb, high.rgb * 0.5, smoothstep(0.0, 0.5, up));
		c = mix(c, lit * (0.55 + 0.8 * pow(near, 6.0)), bank * smoothstep(0.75, 0.12, up) * 0.75);
		if (kind == 2) {
			c += glow.rgb * pow(near, 8.0) * 0.45 + vec3(1.0, 0.72, 0.42) * smoothstep(0.9975, 0.9985, near) * (1.0 - bank * 0.5) * 1.6 + glow.rgb * pow(near, 90.0) * 0.7;
		} else {
			c += vec3(0.75, 0.85, 1.0) * smoothstep(0.9982, 0.9988, near) + glow.rgb * pow(near, 60.0) * 0.6;
		}
		vec2 s = vec2(atan(d.x, d.z) * 40.0, d.y * 60.0);
		float star = step(0.985, hash(floor(s))) * smoothstep(0.35, 0.0, length(fract(s) - 0.5));
		c += vec3(0.8, 0.85, 1.0) * star * smoothstep(0.12, 0.5, up) * (1.0 - bank) * (kind == 2 ? 0.5 : 1.1);
	}
	ALBEDO = c * (1.0 - dim * 0.9);
}
