shader_type spatial;
render_mode unshaded, cull_front;
#include "res://kit/rig/ink/ink_line.gdshaderinc"

void vertex() {
	draw_line(POSITION, VERTEX, NORMAL, COLOR.g, MODEL_MATRIX, VIEW_MATRIX, PROJECTION_MATRIX, VIEWPORT_SIZE);
}

void fragment() {
	ALBEDO = finish(line_colour.rgb);
}
