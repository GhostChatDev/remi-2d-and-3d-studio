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
uniform float grain_strength : hint_range(0.0, 2.0) = 0.40; // the small grain of leather
uniform float soft : hint_range(0.0, 0.5) = 0.16; // how far light reaches round a thread or a crease, so that shadow edges are not torn

varying float v_shade;
varying vec3 v_plain;
varying float v_kind;
varying float v_fuzz;

void vertex() {
	v_shade = COLOR.r;
	v_kind = COLOR.g;
	v_fuzz = COLOR.b;
}

void fragment() {
	v_plain = NORMAL;
	vec3 c = texture(cloth, UV).rgb;
	vec3 o = texture(orm, UV).rgb;
	vec2 b = texture(bumps, UV).rg * 2.0 - 1.0;
	float near = 1.0 - smoothstep(1.5, 6.0, -VERTEX.z);
	if (near > 0.0) {
		vec2 m = UV / per_metre; // metres on the cloth
		vec3 l = texture(fine_leather, m * 16.0).rgb;
		vec3 w = texture(fine_weave, m * mix(26.0, 9.0, smoothstep(0.5, 1.0, v_kind))).rgb;
		vec3 f = mix(l, w, smoothstep(0.1, 0.4, v_kind));
		float woven = smoothstep(0.1, 0.4, v_kind);
		b += (f.rg * 2.0 - 1.0) * mix(grain_strength, fine_strength, woven) * near;
		c *= mix(1.0, 0.72 + 0.56 * f.b, near * mix(0.35, 0.6, woven));
	}
	if (!FRONT_FACING) {
		c *= mix(0.34, 0.60, smoothstep(0.1, 0.4, v_kind)); // the lining: nobody looks into a bright hollow coat
	}
	NORMAL_MAP = vec3(b * 0.5 + 0.5, 1.0);
	NORMAL_MAP_DEPTH = 1.0;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = c * mix(0.62, 1.0, v_shade) * (1.0 + rim * v_fuzz * 0.9);
	ROUGHNESS = o.g;
	METALLIC = o.b;
	SPECULAR = mix(0.36, 0.22, smoothstep(0.1, 0.4, v_kind));
	AO = v_shade * o.r;
	AO_LIGHT_AFFECT = 0.25;
}

void light() {
	vec3 h = normalize(LIGHT + VIEW);
	float raw = dot(NORMAL, LIGHT);
	float nl = clamp(raw, 0.0, 1.0);
	float low = dot(normalize(mix(v_plain, NORMAL, 0.7)), LIGHT);
	DIFFUSE_LIGHT += clamp((low + soft) / ((1.0 + soft) * (1.0 + soft)), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI * (1.0 - METALLIC);
	float nv = max(dot(NORMAL, VIEW), 0.05);
	float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float lh = clamp(dot(LIGHT, h), 0.0, 1.0);
	float a = ROUGHNESS * ROUGHNESS;
	float a2 = a * a;
	float d = nh * nh * (a2 - 1.0) + 1.0;
	float k = a * 0.5 + 0.0001;
	float vis = 0.25 / ((nl * (1.0 - k) + k) * (nv * (1.0 - k) + k));
	vec3 f0 = mix(vec3(0.08 * SPECULAR_AMOUNT), ALBEDO, METALLIC);
	vec3 f = f0 + (1.0 - f0) * pow(1.0 - lh, 5.0) * (1.0 - ROUGHNESS * 0.7);
	SPECULAR_LIGHT += min(a2 / (d * d) * vis, 30.0) * f * nl * ATTENUATION * LIGHT_COLOR / PI;
}
