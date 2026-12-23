shader_type spatial;
// The shadow on the ground: the shape laid flat along the light. A clean edge, no shadow map.
render_mode unshaded, cull_disabled;
uniform vec3 key = vec3(-0.45, 0.72, 0.52);
uniform float floor_at = 0.0;
uniform vec4 shadow_colour : source_color = vec4(0.16, 0.20, 0.30, 1.0);

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float up = max(w.y - floor_at, 0.0);
	w -= key / max(key.y, 0.2) * up;
	w.y = floor_at + 0.004;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}

void fragment() {
	ALBEDO = shadow_colour.rgb;
}
