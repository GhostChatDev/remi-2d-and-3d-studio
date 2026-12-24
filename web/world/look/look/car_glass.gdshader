shader_type spatial;
render_mode cull_back, depth_draw_never;
#include "calm.gdshaderinc"
void fragment() { vec3 c = pow(COLOR.rgb, vec3(2.2)); float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0); ALBEDO = c; ROUGHNESS = calm(NORMAL, 0.06); SPECULAR = 0.6; ALPHA = clamp(COLOR.a + f * 0.6, 0.0, 1.0); }
