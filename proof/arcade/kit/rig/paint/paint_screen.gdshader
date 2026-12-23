shader_type canvas_item;
// Varnish: every place takes the mean of the calmest patches around it, as a flat brush would. 25 looks at the picture.
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float much = 0.85;
uniform float wide = 1.2;          // pixels at 1080 lines between two looks
uniform float broken = 1.3;         // how far edges are pulled about, in pixels at 1080 lines
uniform float corners = 0.34;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * (1.0 / SCREEN_PIXEL_SIZE.y) / 1080.0;
	vec2 at = SCREEN_UV / px;                                   // in pixels of a picture with 1080 lines
	vec2 pull = vec2(noise(at * vec2(0.11, 0.045)), noise(at * vec2(0.045, 0.11) + 71.0)) - 0.5;
	vec2 uv = SCREEN_UV + pull * 2.0 * broken * px;
	vec3 c[25];
	for (int y = 0; y < 5; y++) {
		for (int x = 0; x < 5; x++) {
			c[y * 5 + x] = textureLod(screen, uv + vec2(float(x - 2), float(y - 2)) * wide * px, 0.0).rgb;
		}
	}
	vec3 best = vec3(0.0);
	float all = 0.0;
	for (int q = 0; q < 4; q++) {
		int x0 = (q & 1) * 2, y0 = (q >> 1) * 2;
		vec3 s = vec3(0.0), s2 = vec3(0.0);
		for (int y = 0; y < 3; y++) {
			for (int x = 0; x < 3; x++) {
				vec3 v = c[(y0 + y) * 5 + x0 + x];
				s += v;
				s2 += v * v;
			}
		}
		s /= 9.0;
		vec3 d = abs(s2 / 9.0 - s * s);
		float e = d.r + d.g + d.b;
		float w = 1.0 / (0.0006 + e);
		w *= w * w;
		best += s * w;
		all += w;
	}
	best /= all;
	vec3 o = mix(c[12], best, much);
	vec2 p = (SCREEN_UV - 0.5) * vec2(1.0, 0.9);
	float dark = smoothstep(0.30, 0.72, length(p)) * corners;
	o = mix(o, o * vec3(0.42, 0.42, 0.58), dark);
	COLOR = vec4(o, 1.0);
}
