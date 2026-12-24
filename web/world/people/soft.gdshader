shader_type spatial;
// Brows, lashes and the panes of glasses: thin things that are truly see-through, drawn after the head.
// Green of a point: 0.5 brow, 0.75 glass, 1 lash.
render_mode cull_disabled, depth_draw_never;

uniform sampler2D hair : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

varying float v_glass;

void vertex() {
	v_glass = (1.0 - smoothstep(0.05, 0.12, abs(COLOR.g - 0.75)));
}

void fragment() {
	vec4 c = texture(hair, UV);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = mix(c.rgb, vec3(0.03, 0.04, 0.045), v_glass);
	ALPHA = clamp(mix(c.a * 0.94, 0.10 + 0.5 * edge, v_glass), 0.0, 1.0);
	ROUGHNESS = mix(0.8, 0.04, v_glass);
	SPECULAR = mix(0.1, 0.9, v_glass);
}
