shader_type spatial;
// The path of a fist: one crescent of paper white that ends in the fist, its inside edge in the colour of the fist, torn at the tail by two dry gaps. UV.x along (0 old, 1 now), UV.y across (0 above).
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 colour : source_color = vec4(0.85, 0.21, 0.17, 1.0);
uniform vec4 pale : source_color = vec4(0.985, 0.945, 0.82, 1.0);
uniform vec4 ink : source_color = vec4(0.055, 0.035, 0.075, 1.0);
uniform float seed = 0.0;

float hash1(float p) {
	return fract(sin(p * 127.1 + seed) * 43758.5453);
}
float cut(float v) {
	return clamp(v / clamp(fwidth(v), 1e-5, 0.30) + 0.5, 0.0, 1.0);
}
// A wedge: thin at its beginning, widest at the fist.
float wedge(vec2 p, float mid, float wide, float from, float round_) {
	float t = clamp((p.x - from) / (1.0 - from), 0.0, 1.0);
	return p.x < from ? -0.5 : wide * pow(t, round_) - abs(p.y - mid);
}

void fragment() {
	vec2 p = UV;
	float body = wedge(p, 0.50, 0.40, 0.0, 0.75);
	// dry gaps that open towards the tail
	for (int i = 0; i < 3; i++) {
		float k = 0.30 + 0.20 * float(i) + 0.10 * (hash1(float(i) + 3.0) - 0.5);
		float to = 0.45 + 0.35 * hash1(float(i) + 7.0);
		body = min(body, abs(p.y - k) - 0.045 * clamp((to - p.x) / to, 0.0, 1.0) * step(p.x, to));
	}
	float edge = 0.40 * pow(p.x, 0.75) + 0.50 - p.y;                      // from the lower rim inward
	vec3 c = mix(colour.rgb, pale.rgb, cut(edge - 0.30 * p.x));
	c = mix(c, ink.rgb, cut(0.05 - edge) * step(0.25, p.x));
	float stroke = max(wedge(p, 0.03, 0.016, 0.35, 0.5), wedge(p, 0.985, 0.014, 0.20, 0.5)) * step(p.x, 0.93);
	float l = cut(stroke);
	ALBEDO = mix(c, ink.rgb, l * (1.0 - cut(body)));
	ALPHA = max(cut(body), l);
}
