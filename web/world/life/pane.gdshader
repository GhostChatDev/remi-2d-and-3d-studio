shader_type spatial;
// The glass of a car. It leans with the body, as in car.gdshader.
render_mode cull_back, depth_draw_never;
varying vec4 own;

void vertex() {
	own = CUSTOM0;
	float lean = (float(int(INSTANCE_CUSTOM.z + 0.5) / 16) - 31.0) * 0.002;
	float dive = INSTANCE_CUSTOM.w;
	float up = VERTEX.y - 0.33;
	VERTEX += vec3(-lean * up, VERTEX.x * lean + VERTEX.z * dive, -dive * up);
}

void fragment() {
	vec3 a = dFdx(NORMAL);
	vec3 b = dFdy(NORMAL);
	ALBEDO = pow(own.rgb, vec3(2.2));
	ROUGHNESS = sqrt(min(0.0036 + min((dot(a, a) + dot(b, b)) * 0.5, 0.30), 1.0));
	SPECULAR = 0.6;
	ALPHA = clamp(own.a + pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0) * 0.6, 0.0, 1.0);
}
