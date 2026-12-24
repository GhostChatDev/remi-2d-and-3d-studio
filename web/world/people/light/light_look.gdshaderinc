// What the light people look like. One picture for all sizes of a person; coat and trousers can be dyed.
// The "mix" picture: red = soft shade, green = roughness (1 = hair), blue = what can be dyed: 1 coat, 0 trousers, 0.5 all else;
// see-through (alpha) = 1 clothes, 0.5 skin and hair.
render_mode cull_disabled;

uniform sampler2D cloth : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D mixed : hint_default_white, filter_linear_mipmap, repeat_disable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap, repeat_disable;
uniform float bumpy : hint_range(0.0, 1.5) = 1.0;      // 0 for the far body, which has no picture of bumps
uniform float coat_grey = 0.2;                          // how light the coat of the file is, so that dyes come out right
uniform float legs_grey = 0.2;
instance uniform vec4 soft_light = vec4(0.0);           // light from all sides at this place, for streets with baked light; the last number 0 = the ambient light of the scene

varying vec4 v_coat;                                    // colour and strength of the dye
varying vec4 v_legs;
varying float v_shine;                                  // how much light glances off: cloth 0.08, skin 0.012, hair 0.01

void fragment() {
	vec3 c = texture(cloth, UV).rgb;
	vec4 o = texture(mixed, UV);
	float grey = dot(c, vec3(0.2126, 0.7152, 0.0722));
	c = mix(c, v_coat.rgb * min(grey / coat_grey, 2.2), v_coat.a * smoothstep(0.60, 0.90, o.b));
	c = mix(c, v_legs.rgb * min(grey / legs_grey, 2.2), v_legs.a * smoothstep(0.60, 0.90, 1.0 - o.b));
	if (bumpy > 0.0) {
		NORMAL_MAP = texture(bumps, UV).rgb;
		NORMAL_MAP_DEPTH = bumpy;
	}
	if (!FRONT_FACING) {                                // the inside of a coat
		NORMAL = -NORMAL;
		c *= 0.35;
	}
	ALBEDO = c;
	ROUGHNESS = o.g;
	float hair = smoothstep(0.955, 0.985, o.g);
	float clothes = clamp(o.a * 2.0 - 1.0, 0.0, 1.0);
	SPECULAR = mix(mix(0.36, 0.24, clothes * smoothstep(0.55, 0.80, o.g)), 0.12, hair);        // the sky must not make hair and wool grey
	v_shine = mix(mix(0.012, 0.08, clothes), 0.01, hair);
	// skin that faces down (under the jaw and nose) sees street and shirt, not the sky; the same as on the near people
	float up = smoothstep(-0.95, -0.05, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
	if (soft_light.a > 0.0) {
		IRRADIANCE = vec4(soft_light.rgb * mix(vec3(0.46, 0.43, 0.40), vec3(1.0), clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y * 0.5 + 0.5, 0.0, 1.0)), soft_light.a);
	}
	float skin = 1.0 - max(clothes, hair);
	AO = o.r * mix(1.0, mix(0.30, 1.0, up), skin);
	SPECULAR *= mix(1.0, up * smoothstep(0.25, 0.75, o.r), skin);
	AO_LIGHT_AFFECT = 0.25;
}

// The same light as on the near people: it reaches a little round the edge, so few triangles still look round.
void light() {
	vec3 h = normalize(LIGHT + VIEW);
	float raw = dot(NORMAL, LIGHT);
	float nl = clamp(raw, 0.0, 1.0);
	DIFFUSE_LIGHT += clamp((raw + 0.16) / 1.3456, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
	float nv = max(dot(NORMAL, VIEW), 0.05);
	float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float a = ROUGHNESS * ROUGHNESS;
	float a2 = a * a;
	float d = nh * nh * (a2 - 1.0) + 1.0;
	float k = a * 0.5 + 0.0001;
	float shine = a2 / (d * d) * 0.25 / ((nl * (1.0 - k) + k) * (nv * (1.0 - k) + k));
	float edge = (1.0 - ROUGHNESS * 0.7) * pow(1.0 - clamp(dot(LIGHT, h), 0.0, 1.0), 5.0);
	float glance = v_shine + edge * mix(0.4, 1.0, smoothstep(0.04, 0.07, v_shine));      // skin and hair have no bright rim against the sun
	SPECULAR_LIGHT += min(shine, 20.0) * glance * nl * ATTENUATION * LIGHT_COLOR / PI;
}
