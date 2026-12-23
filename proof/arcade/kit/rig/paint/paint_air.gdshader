shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Light in the dust: a card with a soft border, drawn on top of what is behind it.
uniform vec4 colour : source_color = vec4(1.0, 0.8, 0.6, 1.0);
uniform float much = 0.3;
uniform float shaft = 0.0;           // 0 a round glow, 1 a beam from above
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float round_ = smoothstep(1.0, 0.0, length(p));
	float beam = smoothstep(1.0, 0.2, abs(p.x)) * (0.75 + 0.25 * sin(p.x * 9.0 + 1.0)) * smoothstep(1.0, 0.1, UV.y) * smoothstep(0.0, 0.08, UV.y);
	ALBEDO = colour.rgb * much * mix(round_ * round_, beam, shaft);
}
