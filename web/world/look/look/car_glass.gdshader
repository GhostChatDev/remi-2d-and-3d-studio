shader_type spatial;
render_mode cull_back, depth_draw_never;
void fragment() { vec3 c = pow(COLOR.rgb, vec3(2.2)); float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0); ALBEDO = c; ROUGHNESS = 0.03; SPECULAR = 0.7; ALPHA = clamp(COLOR.a + f * 0.6, 0.0, 1.0); }
