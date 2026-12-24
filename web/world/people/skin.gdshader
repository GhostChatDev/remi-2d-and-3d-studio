shader_type spatial;
// Skin, eyes and teeth in one material. The colour of a point says which: green 0 = skin, 0.5 = teeth, 1 = eye;
// red = soft shade, blue = thin places (ears) that glow when the sun stands behind them.
render_mode cull_back, depth_draw_opaque;

uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D rough : hint_default_white, filter_linear_mipmap, repeat_disable; // green = roughness
uniform sampler2D pores : hint_default_white, filter_linear_mipmap, repeat_enable;  // small tilts, 0.5 = flat
uniform float bump_strength : hint_range(0.0, 2.0) = 1.0;
uniform float pore_strength : hint_range(0.0, 1.0) = 0.35;
uniform float pore_scale = 24.0;
uniform float level : hint_range(0.2, 1.5) = 0.72; // how much light the skin gives back: a hard sun must not burn it out
instance uniform float mouth_open : hint_range(0.0, 1.0) = 0.0; // person.gd sets it, so that light falls on the teeth
uniform vec3 blood : source_color = vec3(0.85, 0.24, 0.12);
uniform float warmth : hint_range(0.0, 1.0) = 0.16; // how far light creeps round the edge

varying float v_eye;
varying float v_skin;
varying float v_thin;
varying float v_shade;
varying vec3 v_plain; // the form without its small bumps

void vertex() {
	v_shade = COLOR.r;
	v_eye = smoothstep(0.7, 0.9, COLOR.g);
	v_skin = 1.0 - smoothstep(0.1, 0.4, COLOR.g);
	v_thin = COLOR.b;
}

void fragment() {
	v_plain = NORMAL;
	vec3 c = texture(skin, UV).rgb;
	vec2 b = texture(bumps, UV).rg * 2.0 - 1.0;
	float near = 1.0 - smoothstep(1.2, 4.0, -VERTEX.z);
	if (near > 0.0) {
		b += (texture(pores, UV * pore_scale).rg * 2.0 - 1.0) * pore_strength * near * v_skin;
	}
	NORMAL_MAP = vec3(b * 0.5 + 0.5, 1.0);
	NORMAL_MAP_DEPTH = bump_strength * (1.0 - v_eye);
	// shade in deep places is red-brown in skin, not grey
	vec3 deep = mix(vec3(v_shade), pow(vec3(max(v_shade, 0.02)), vec3(0.62, 1.0, 1.12)), v_skin);
	ALBEDO = c * mix(vec3(1.0), deep, 0.55) * mix(1.0, level, v_skin);
	float v_teeth = 1.0 - max(v_skin, v_eye);
	ALBEDO *= mix(1.0, mix(0.10, 1.15, mouth_open) * mix(0.35 + 0.35 * mouth_open, 1.0, v_shade), v_teeth);      // teeth stay dark in a closed mouth
	ROUGHNESS = mix(texture(rough, UV).g, 0.10, v_eye);
	SPECULAR = mix(0.42 * smoothstep(0.25, 0.75, v_shade) * mix(1.0, mouth_open, v_teeth), 0.32, v_eye);        // the sky must not veil the iris, nor shine between the lips
	AO = mix(v_shade, 1.0, v_teeth * mouth_open * 0.6) * mix(mix(0.15, 1.0, mouth_open), 1.0, max(v_eye, max(smoothstep(0.20, 0.34, v_shade), 0.0)) * (1.0 - v_teeth));
	// what faces down (under the lip, nose and jaw) sees street and shirt, not the blue sky
	float up = smoothstep(-0.95, -0.05, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
	AO *= mix(1.0, mix(0.30, 1.0, up), v_skin);
	SPECULAR *= mix(1.0, up, v_skin);
	AO_LIGHT_AFFECT = 0.15;
}

float shine(float nh, float nl, float nv, float lh, float r) {
	float a = r * r;
	float a2 = a * a;
	float d = nh * nh * (a2 - 1.0) + 1.0;
	float k = a * 0.5 + 0.0001;
	float vis = 0.25 / ((nl * (1.0 - k) + k) * (nv * (1.0 - k) + k));
	float f = 0.028 + 0.972 * pow(1.0 - lh, 5.0);
	return a2 / (d * d) * vis * f;
}

void light() {
	vec3 h = normalize(LIGHT + VIEW);
	float raw = dot(normalize(mix(v_plain, NORMAL, 0.45)), LIGHT); // light goes into skin: small bumps show in the shine, less in the shade
	float nl = clamp(raw, 0.0, 1.0);
	float nv = max(dot(NORMAL, VIEW), 0.02);
	float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float lh = clamp(dot(LIGHT, h), 0.0, 1.0);
	// red light wanders furthest under the skin, so the edge of the light turns warm
	float pale = smoothstep(0.015, 0.16, dot(ALBEDO, vec3(0.3, 0.6, 0.1))); // in dark skin less of it is seen
	vec3 w = vec3(0.34, 0.22, 0.17) * warmth * v_skin * mix(0.45, 1.0, pale);
	vec3 round_ = clamp((vec3(raw) + w) / ((1.0 + w) * (1.0 + w)), 0.0, 1.0);
	vec3 d = mix(vec3(nl), round_, v_skin);
	// a fuller edge for the eyeball, which is never quite dark
	d = mix(d, vec3(clamp(raw * 0.6 + 0.4, 0.0, 1.0)), v_eye * 0.6);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
	float behind = pow(clamp(dot(VIEW, -LIGHT) * 0.7 + 0.3, 0.0, 1.0), 2.0) * clamp(0.6 - raw, 0.0, 1.0);
	DIFFUSE_LIGHT += blood * behind * v_thin * 1.3 * mix(ATTENUATION, 1.0, 0.25) * LIGHT_COLOR / PI;
	float r = ROUGHNESS;
	float s = mix(shine(nh, nl, nv, lh, r) * 0.75 + shine(nh, nl, nv, lh, min(r * 1.7, 1.0)) * 0.35, shine(nh, nl, nv, lh, max(r, 0.09)), v_eye);
	SPECULAR_LIGHT += min(s, 40.0) * nl * ATTENUATION * LIGHT_COLOR / PI * SPECULAR_AMOUNT * mix(1.0, 3.6, v_eye);
}
