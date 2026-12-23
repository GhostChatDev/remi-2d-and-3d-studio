shader_type spatial;
// People of the street: cloth and skin in plain light; the weave and folds of the cloth lie on the body as it stands, so they move with it.
render_mode cull_disabled, specular_disabled;
uniform sampler2D cloth : filter_linear_mipmap, repeat_enable; uniform sampler2D cloth_n : filter_linear_mipmap, repeat_enable;
varying vec3 rest; varying float fold;
void vertex() { rest = CUSTOM0.xyz; fold = UV.y; }
void fragment() {
	vec3 n = normalize(NORMAL); if (!FRONT_FACING) n = -n;
	vec2 p = vec2(rest.x + rest.z, rest.y * 0.8) * 1.7; vec3 k = texture(cloth, p).rgb; vec3 b = texture(cloth_n, p).xyz * 2.0 - 1.0;
	NORMAL = normalize(n + vec3(b.x, b.y, 0.0) * 0.55);
	vec3 c = pow(COLOR.rgb, vec3(2.2)); ALBEDO = c * k * 1.45 * mix(0.5, 1.0, fold); ROUGHNESS = 1.0;
	float e = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 4.0); EMISSION = ALBEDO * (0.05 + e * 0.3);
}
void light() { float r = dot(NORMAL, LIGHT); DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATTENUATION * mix(vec3(1.0, 0.55, 0.38) * 0.10, vec3(1.0), smoothstep(-0.12, 0.85, r)) * smoothstep(-0.2, 0.05, r); }
