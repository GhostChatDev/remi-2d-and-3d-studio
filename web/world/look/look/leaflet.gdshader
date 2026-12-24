shader_type spatial;
// One fallen leaf or a scrap of paper on a small card; its shape is worked out, no picture. INSTANCE colour: tint, alpha 0 = paper.
render_mode cull_disabled;
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float a = 1.0; vec3 c = tint.rgb;
	if (tint.a > 0.5) { float w = 0.46 * pow(max(1.0 - p.y * p.y, 0.0), 0.8) * (1.15 - 0.45 * p.y) * (1.0 + 0.12 * sin(p.y * 26.0)); a = step(abs(p.x), w) + step(abs(p.x), 0.035) * step(p.y, 0.0); c *= 0.75 + 0.35 * step(0.03, abs(p.x)) + 0.1 * sin(p.y * 30.0 + abs(p.x) * 20.0); }
	else c *= 0.86 + 0.14 * step(0.2, fract(p.y * 5.0));
	if (a < 0.5) discard; ALBEDO = c; ROUGHNESS = 0.85; SPECULAR = 0.2; BACKLIGHT = c * 0.4 * tint.a;
}
