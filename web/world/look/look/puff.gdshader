shader_type spatial;
// Steam: soft cards that always look at the eye; thin at its edge, torn by the dirt picture, and fading where the wall or the road comes near is not needed here.
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2DArray surf_d : filter_linear_mipmap, repeat_enable; uniform vec3 light = vec3(0.7);
varying float seed;
void vertex() { seed = INSTANCE_CUSTOM.y * 7.0 + INSTANCE_CUSTOM.z; float s = length(MODEL_MATRIX[0].xyz); mat4 m = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); float a = seed * 6.0 + TIME * 0.12; mat2 r = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))); VERTEX.xy = r * VERTEX.xy * s; MODELVIEW_MATRIX = VIEW_MATRIX * m; }
void fragment() { vec2 p = UV * 2.0 - 1.0; float n = texture(surf_d, vec3(UV * 0.30 + seed, 15.0)).r; float a = smoothstep(1.0, 0.15, length(p) + (n - 0.5) * 0.9); ALBEDO = light * COLOR.rgb * (0.8 + 0.3 * n); ALPHA = a * COLOR.a; }
