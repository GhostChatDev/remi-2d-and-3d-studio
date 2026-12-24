shader_type spatial;
// Lines that run out from the place where a body struck, with a pale broken heart.
render_mode unshaded, depth_draw_never, shadows_disabled;

uniform float number = 0.0;
uniform float fire : hint_range(0.0, 1.0) = 0.0;

float hash(float n) {
	return fract(sin(n * 12.9898 + number * 78.233) * 43758.5453);
}

float noise(float x, float row) {
	float i = floor(x);
	float f = fract(x);
	return mix(hash(i + row * 57.0), hash(i + 1.0 + row * 57.0), f * f * (3.0 - 2.0 * f));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float turn = atan(p.y, p.x) / 6.28318 + 0.5;
	float rays = 11.0;
	float dark = 0.0;
	for (int i = 0; i < 11; i++) {
		float want = (float(i) + 0.3 + 0.4 * hash(float(i))) / rays + (noise(r * 9.0, float(i)) - 0.5) * 0.06;
		float reach = 0.45 + 0.5 * hash(float(i) + 20.0);
		float away = abs(fract(turn - want + 0.5) - 0.5) * 6.28318 * r;
		dark = max(dark, smoothstep(0.034 * (1.0 - r / reach), 0.0, away) * step(r, reach));
	}
	float web = abs(r - 0.26 - 0.10 * noise(turn * 22.0, 3.0));
	web = min(web, abs(r - 0.52 - 0.14 * noise(turn * 26.0, 5.0)) + step(0.55, noise(turn * 9.0, 8.0)));
	dark = max(dark, smoothstep(0.016, 0.0, web) * 0.9);
	float heart = smoothstep(0.20, 0.05, r + 0.08 * noise(turn * 18.0, 9.0));
	vec3 c = mix(vec3(0.004), vec3(0.22, 0.20, 0.19), heart * 0.55);
	ALBEDO = mix(c, vec3(1.6, 0.42, 0.06), fire * max(0.0, dark - heart) * smoothstep(0.7, 0.1, r));
	ALPHA = clamp(max(dark, heart * 0.75), 0.0, 1.0) * 0.92;
}
