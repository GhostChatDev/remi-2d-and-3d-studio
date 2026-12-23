shader_type spatial;
render_mode unshaded, cull_front;
#include "res://kit/rig/ink/ink_line.gdshaderinc"
#include "res://kit/rig/ink/ink_skirt.gdshaderinc"

void vertex() {
	vec3 p;
	vec3 n;
	hang_all(UV2.x, UV.y, UV2.y, p, n);
	draw_line(POSITION, p, n, COLOR.g, MODEL_MATRIX, VIEW_MATRIX, PROJECTION_MATRIX, VIEWPORT_SIZE);
}

void fragment() {
	ALBEDO = finish(line_colour.rgb);
}
