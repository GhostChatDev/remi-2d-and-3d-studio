shader_type spatial;
// All the clothes of a person in one material. Colour of a point: red = soft shade, green = fine pattern
// (0 leather, 0.5 woven, 1 knitted), blue = fuzz of wool at the edge.
render_mode cull_disabled, depth_draw_opaque;

uniform sampler2D cloth : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap, repeat_disable; // shade, roughness, metal
uniform sampler2D fine_leather : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fine_weave : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float per_metre = 400.0; // dots of the atlas for one metre, divided by its side: makes the fine pattern the same size on all
uniform float fine_strength : hint_range(0.0, 2.0) = 0.7;

varying float v_shade;
varying float v_kind;
varying float v_fuzz;

void vertex() {
	v_shade = COLOR.r;
	v_kind = COLOR.g;
	v_fuzz = COLOR.b;
}

void fragment() {
	vec3 c = texture(cloth, UV).rgb;
	vec3 o = texture(orm, UV).rgb;
	vec2 b = texture(bumps, UV).rg * 2.0 - 1.0;
	float near = 1.0 - smoothstep(1.5, 6.0, -VERTEX.z);
	if (near > 0.0) {
		vec2 m = UV / per_metre; // metres on the cloth
		vec3 l = texture(fine_leather, m * 5.0).rgb;
		vec3 w = texture(fine_weave, m * mix(26.0, 9.0, smoothstep(0.5, 1.0, v_kind))).rgb;
		vec3 f = mix(l, w, smoothstep(0.1, 0.4, v_kind));
		b += (f.rg * 2.0 - 1.0) * fine_strength * near;
		c *= mix(1.0, 0.72 + 0.56 * f.b, near * 0.6);
	}
	NORMAL_MAP = vec3(b * 0.5 + 0.5, 1.0);
	NORMAL_MAP_DEPTH = 1.0;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = c * mix(0.62, 1.0, v_shade) * (1.0 + rim * v_fuzz * 0.9);
	ROUGHNESS = o.g;
	METALLIC = o.b;
	SPECULAR = mix(0.5, 0.22, smoothstep(0.1, 0.4, v_kind));
	AO = v_shade * o.r;
	AO_LIGHT_AFFECT = 0.25;
}
