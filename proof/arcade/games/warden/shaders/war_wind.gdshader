shader_type spatial;
// A column of wind: thin threads of light that run upwards on an open tube.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_add, fog_disabled;

uniform float high = 10.0;

float hash(float p) {
	return fract(sin(p * 91.7) * 4375.5);
}

void fragment() {
	float n = 18.0;
	float id = floor(UV.x * n);
	float r = hash(id);
	float x = abs(fract(UV.x * n) - 0.5);
	float y = fract(UV.y * high / 9.0 + TIME * (0.45 + 0.35 * r) + r * 7.0);
	float thread = smoothstep(0.10, 0.02, x) * smoothstep(0.0, 0.25, y) * smoothstep(0.55, 0.3, y);
	float ends = smoothstep(0.0, 0.12, UV.y) * smoothstep(1.0, 0.85, UV.y);
	ALBEDO = vec3(0.72, 0.90, 1.0);
	ALPHA = thread * ends * 0.55;
}
