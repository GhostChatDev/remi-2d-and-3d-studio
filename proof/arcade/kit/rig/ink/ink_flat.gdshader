shader_type spatial;
// A painted sheet far behind: flat tones, some haze, up to three drawings one below the other.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float rows = 1.0;
uniform float row = 0.0;
uniform vec4 haze : source_color = vec4(0.72, 0.85, 0.78, 1.0);
uniform float haze_much = 0.0;
uniform float swap = 0.0;
uniform vec4 swap_colour : source_color = vec4(0.80, 0.16, 0.13, 1.0);

void fragment() {
	vec4 c = texture(sheet, vec2(UV.x, (clamp(UV.y, 0.002, 0.998) + row) / rows));
	ALBEDO = mix(mix(c.rgb, haze.rgb, haze_much), swap_colour.rgb, swap);
	ALPHA = c.a;
}
