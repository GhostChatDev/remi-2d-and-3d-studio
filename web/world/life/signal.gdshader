shader_type spatial;
// One lens of a traffic light on a small card. INSTANCE colour: its colour, alpha = lit. INSTANCE_CUSTOM.x: 0 a round lens, else a sign for people: 1 dark, 2 a man who stands, 3 one who walks.
render_mode cull_back;
uniform float bright = 2.2;
varying flat vec4 tint;
varying flat float kind;

void vertex() {
	tint = COLOR;
	kind = INSTANCE_CUSTOM.x;
}

float bar(vec2 p, vec2 a, vec2 b, float r) {            // distance to a rounded stroke
	vec2 d = b - a;
	return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0)) - r;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	p.y = -p.y;
	float soft = fwidth(p.x) * 1.2;
	if (kind < 0.5) {
		float d = length(p);
		if (d > 1.0) discard;
		vec2 g = abs(fract(p * 4.5) - 0.5);                // the small ribs of the glass
		float rib = 0.86 + 0.28 * smoothstep(0.5, 0.0, max(g.x, g.y)) * (1.0 - smoothstep(0.1, 0.4, fwidth(p.x * 4.5)));
		float mid = 1.0 - 0.45 * d * d;
		ALBEDO = mix(tint.rgb * 0.10 + 0.01, tint.rgb * 0.4, tint.a);
		EMISSION = tint.rgb * tint.a * bright * mid * rib;
	} else {
		bool walks = kind > 2.5;
		float d = length(p - vec2(walks ? 0.05 : 0.0, 0.66)) - 0.16;
		if (walks) {
			d = min(d, bar(p, vec2(0.04, 0.32), vec2(-0.04, -0.12), 0.13));
			d = min(d, bar(p, vec2(0.0, -0.12), vec2(0.30, -0.44), 0.085));
			d = min(d, bar(p, vec2(0.30, -0.44), vec2(0.28, -0.80), 0.075));
			d = min(d, bar(p, vec2(-0.05, -0.12), vec2(-0.20, -0.48), 0.085));
			d = min(d, bar(p, vec2(-0.20, -0.48), vec2(-0.46, -0.74), 0.075));
			d = min(d, bar(p, vec2(0.08, 0.34), vec2(0.36, 0.02), 0.065));
			d = min(d, bar(p, vec2(0.0, 0.34), vec2(-0.32, 0.04), 0.065));
		} else {
			d = min(d, bar(p, vec2(0.0, 0.30), vec2(0.0, -0.10), 0.19));
			for (int i = 0; i < 2; i++) {
				float s = i == 0 ? 1.0 : -1.0;
				d = min(d, bar(p, vec2(0.09 * s, -0.12), vec2(0.10 * s, -0.80), 0.08));
				d = min(d, bar(p, vec2(0.25 * s, 0.36), vec2(0.29 * s, -0.10), 0.06));
			}
		}
		float on = (1.0 - smoothstep(-soft, soft, d)) * tint.a;
		ALBEDO = vec3(0.012);
		EMISSION = tint.rgb * on * bright * (walks ? 0.55 : 0.9);
	}
	ROUGHNESS = 0.3;
}
