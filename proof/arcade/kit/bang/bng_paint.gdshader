shader_type canvas_item;
// A painted blast in 2D. See bng_paint.gdshaderinc.
#include "bng_paint.gdshaderinc"
varying vec4 tint;      // modulate; COLOR in fragment() already holds the texture

void vertex() {
	tint = COLOR;
}

void fragment() {
	COLOR = bang(UV) * tint;
}
