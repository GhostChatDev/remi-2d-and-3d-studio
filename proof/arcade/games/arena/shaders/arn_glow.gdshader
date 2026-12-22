shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "arn_fx.gdshaderinc"

void fragment() {
	float white;
	float s = shape_of(UV * 2.0 - 1.0, white);
	ALBEDO = mix(tint.rgb, vec3(1.0), clamp(white, 0.0, 1.0) * 0.75) * 1.05;
	ALPHA = clamp(s * tint.a, 0.0, 1.0);
}
