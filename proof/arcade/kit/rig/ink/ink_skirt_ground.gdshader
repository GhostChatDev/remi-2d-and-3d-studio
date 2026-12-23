shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://kit/rig/ink/ink_skirt.gdshaderinc"
uniform vec3 key = vec3(-0.45, 0.72, 0.52);
uniform float floor_at = 0.0;
uniform vec4 shadow_colour : source_color = vec4(0.16, 0.20, 0.30, 1.0);

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(hang(UV2.x, UV.y), 1.0)).xyz;
	w -= key / max(key.y, 0.2) * max(w.y - floor_at, 0.0);
	w.y = floor_at + 0.004;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}

void fragment() {
	ALBEDO = shadow_colour.rgb;
}
