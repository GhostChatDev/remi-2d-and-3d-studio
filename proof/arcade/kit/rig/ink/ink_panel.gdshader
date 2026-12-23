shader_type spatial;
// The ground of a close picture: one flat colour, or rays that run to the face.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 one : source_color = vec4(0.45, 0.70, 0.68, 1.0);
uniform vec4 two : source_color = vec4(0.36, 0.60, 0.60, 1.0);
uniform float rays = 0.0;
uniform vec2 middle = vec2(0.5, 0.5);

float hash1(float p) {
	return fract(sin(p * 127.1) * 43758.5453);
}
float cut(float v) {
	return clamp(v / clamp(fwidth(v), 1e-5, 0.30) + 0.5, 0.0, 1.0);
}

void fragment() {
	vec2 p = (UV - middle) * 2.4;
	float r = length(p);
	float a = (atan(p.y, p.x) + 3.14159) / 6.28318 * 54.0;
	float i = mod(floor(a), 54.0);
	float f = abs(fract(a) - 0.5) * 2.0;
	float from = 0.16 + 0.16 * hash1(i);
	float w = clamp((r - from) * 2.6, 0.0, 0.9) * (0.35 + 0.65 * hash1(i + 7.0));
	float lines = cut(w - f) * step(0.001, rays);
	// without rays: broad soft bands from the upper left, hard edged
	float band = cut(sin((UV.x * 0.8 + UV.y) * 7.0) * 0.5 - 0.18) * (1.0 - step(0.001, rays));
	ALBEDO = mix(one.rgb, two.rgb, max(lines, band));
}
