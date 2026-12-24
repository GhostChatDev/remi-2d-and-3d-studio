shader_type spatial;
// The light of two head lamps on the road before a car: one flat card for each car, all in one call. UV.y 1 = at the bumper.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() {
	float y = 1.0 - UV.y;                                 // metres ahead / 11
	float x = (UV.x * 2.0 - 1.0) * 2.7;
	float wide = 0.45 + y * 2.0;
	float a = 0.0;
	for (int i = 0; i < 2; i++) {
		float q = (x - (i == 0 ? -0.62 : 0.62) * (1.0 + y * 0.35)) / wide;
		a += exp(-q * q * 3.2);
	}
	a *= smoothstep(0.0, 0.10, y) * pow(max(1.0 - y, 0.0), 1.4) * smoothstep(2.7, 1.7, abs(x));
	ALBEDO = tint.rgb * tint.a * a * 0.55;
}
