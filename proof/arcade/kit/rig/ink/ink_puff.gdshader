shader_type spatial;
// Dust from a foot, drawn four times: round lobes that grow, hollow out and break.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float age = 0.0;
uniform float seed = 1.0;
uniform vec4 light : source_color = vec4(0.97, 0.94, 0.83, 1.0);
uniform vec4 shade : source_color = vec4(0.80, 0.76, 0.62, 1.0);
uniform vec4 ink : source_color = vec4(0.055, 0.035, 0.075, 1.0);

float hash1(float p) {
	return fract(sin(p * 127.1 + seed * 3.7) * 43758.5453);
}
float cut(float v) {
	return clamp(v / clamp(fwidth(v), 1e-5, 0.30) + 0.5, 0.0, 1.0);
}
float lobes(vec2 p, float grow) {
	float d = -9.0;
	for (int i = 0; i < 6; i++) {
		float f = float(i);
		vec2 c = vec2((f / 5.0 - 0.5) * 1.25, -0.42 + 0.36 * hash1(f + 3.0) * (1.0 - abs(f / 5.0 - 0.5)));
		c = mix(vec2(0.0, -0.5), c, 0.45 + 0.55 * grow);
		float r = (0.17 + 0.15 * hash1(f + 9.0)) * (0.55 + 0.45 * grow);
		d = max(d, r - length(p - c));
	}
	return d;
}

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], vec4(0.0, 1.0, 0.0, 0.0), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);
	float g = clamp(age / 2.0, 0.0, 1.0);
	float d = lobes(p, g);
	float inner = lobes(p + vec2(0.05, -0.05), g);
	vec3 c = mix(shade.rgb, light.rgb, cut(inner - 0.045));
	c = mix(ink.rgb, c, cut(d - 0.020));
	float a = cut(d);
	if (age > 1.5) {
		float hole = lobes(p * (age < 2.5 ? 1.35 : 1.10) + vec2(0.0, 0.12), g);
		a *= 1.0 - cut(hole);
		c = mix(c, ink.rgb, cut(hole + 0.02));
	}
	a *= step(-0.93, p.y);
	ALBEDO = c;
	ALPHA = a;
}
