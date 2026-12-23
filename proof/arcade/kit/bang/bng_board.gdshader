shader_type spatial;
// A painted blast that always turns to the camera, in 3D. See bng_paint.gdshaderinc.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
#include "bng_paint.gdshaderinc"
uniform float foot = 2.0;     // where the floor is, in parts of the picture
uniform float near = 0.0;     // metres: it hides what is not this far before its middle, for it is a ball and no board; so the floor does not cut it

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION = PROJECTION_MATRIX * v;
	vec4 before = PROJECTION_MATRIX * (v + vec4(0.0, 0.0, min(near, -v.z * 0.5), 0.0));
	POSITION.z = before.z / before.w * POSITION.w;
}

void fragment() {
	vec4 c = bang(UV);
	ALBEDO = c.rgb;
	float x = UV.x * 2.0 - 1.0;                      // it stands on the floor on a round foot, not on a cut line
	float low = foot - 0.13 * x * x + (texture(grain, vec2(UV.x * 1.7, at.y * 0.3)).g - 0.5) * 0.07;
	ALPHA = c.a * (1.0 - smoothstep(low - 0.03, low, UV.y));
}
