shader_type spatial;
// Stone, earth and wood of the yard: the colour lies in the corners, light comes in two steps, the shade is blue. No textures.
render_mode diffuse_burley, cull_back;

uniform vec4 shade : source_color = vec4(0.36, 0.40, 0.56, 1.0);

void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = ALBEDO * UV.x;
}

void light() {
	float raw = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float lit = (smoothstep(0.46, 0.56, raw) * 0.7 + smoothstep(0.70, 0.92, raw) * 0.3) * ATTENUATION;
	DIFFUSE_LIGHT += mix(shade.rgb * 0.5 * ATTENUATION, vec3(1.0), lit) * LIGHT_COLOR / PI;
}
