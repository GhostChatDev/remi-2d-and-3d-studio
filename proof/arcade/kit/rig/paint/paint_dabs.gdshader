shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// A dab of paint: it dries from its thin places on.
uniform sampler2D brush : filter_linear_mipmap;
varying float t;
void vertex() { t = UV2.x; }
void fragment() {
	vec2 p = texture(brush, UV).rg;
	float gone = mix(0.12, 0.95, t * t);
	ALPHA = smoothstep(gone, gone + 0.14, p.r * (0.75 + 0.5 * p.g)) * COLOR.a;
	ALBEDO = COLOR.rgb * (0.86 + 0.28 * p.g);
}
