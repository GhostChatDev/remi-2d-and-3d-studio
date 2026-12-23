shader_type spatial;
// The yard behind the ring as a long lens sees it: a picture of half size, out of focus. Bright points become discs.
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never;
uniform sampler2D far_view : filter_linear, repeat_disable;
uniform float soft = 0.0062;                              // radius against the height of the picture
vec3 line_(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c)); }
void fragment() {
	vec2 r = soft * vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0);
	vec3 sum = vec3(0.0);
	float all = 0.0;
	for (int i = 0; i < 28; i++) {
		float a = float(i) * 2.39996;
		float d = sqrt((float(i) + 0.5) / 28.0);
		vec3 c = line_(texture(far_view, clamp(SCREEN_UV + vec2(cos(a), sin(a)) * d * r, vec2(0.002), vec2(0.998))).rgb);
		float w = 0.10 + pow(max(c.r, max(c.g, c.b)), 2.0) * 1.6;
		sum += c * w;
		all += w;
	}
	ALBEDO = sum / all;
}
