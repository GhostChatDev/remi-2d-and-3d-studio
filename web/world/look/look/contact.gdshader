shader_type spatial;
// The soft dark under cars and shoes, so that nothing hovers. One card for each, all in one call. The colour's alpha says how dark.
render_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled;
varying float dark;
void vertex() { dark = COLOR.a; }
void fragment() { vec2 q = max(abs(UV * 2.0 - 1.0) - 0.45, 0.0) / 0.55; float d = clamp(1.0 - length(q), 0.0, 1.0); ALBEDO = vec3(0.004); ALPHA = d * d * (3.0 - 2.0 * d) * dark; }
