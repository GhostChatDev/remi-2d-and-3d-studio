shader_type canvas_item;
// Whole-picture effects. Everything at 0 does nothing.
uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform float pixel = 0.0;        // size of one fat pixel, px at 1080p
uniform float levels = 0.0;       // colour steps per channel
uniform float dither = 0.0;
uniform float paint = 0.0;        // brush size, px at 1080p
uniform float tilt = 0.0;         // blur above and below the middle (toy look), px at 1080p
uniform float focus_y = 0.62;
uniform float mono = 0.0;
uniform vec3 mono_dark : source_color = vec3(0.1);
uniform vec3 mono_light : source_color = vec3(1.0);
uniform float paper = 0.0;
uniform float contrast = 1.0;
uniform float saturation = 1.0;
uniform float vignette = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1,0)), f.x), mix(hash(i + vec2(0,1)), hash(i + vec2(1,1)), f.x), f.y);
}
float bayer(vec2 p) {
	ivec2 i = ivec2(p) % 4;
	float m[16] = {0.,8.,2.,10.,12.,4.,14.,6.,3.,11.,1.,9.,15.,7.,13.,5.};
	return m[i.y * 4 + i.x] / 16.0 - 0.47;
}

vec3 brush(vec2 uv, vec2 px, float r) {
	// Kuwahara: of four corners around the point, use the calmest one. Edges stay, detail melts.
	vec3 best = vec3(0.0); float least = 1e9;
	for (int q = 0; q < 4; q++) {
		vec2 s = vec2(q % 2 == 0 ? -1.0 : 1.0, q < 2 ? -1.0 : 1.0);
		vec3 m = vec3(0.0); vec3 m2 = vec3(0.0);
		for (int x = 0; x < 5; x++) for (int y = 0; y < 5; y++) {
			vec3 c = textureLod(screen, uv + s * vec2(float(x), float(y)) * px * r / 4.0, 0.0).rgb;
			m += c; m2 += c * c;
		}
		m /= 25.0;
		float v = dot(m2 / 25.0 - m * m, vec3(1.0));
		if (v < least) { least = v; best = m; }
	}
	return best;
}

void fragment() {
	vec2 res = 1.0 / SCREEN_PIXEL_SIZE;
	float unit = res.y / 1080.0;
	vec2 uv = SCREEN_UV;
	vec2 cell = floor(uv * res);
	if (pixel > 0.0) {
		cell = floor(uv * res / (pixel * unit));
		uv = (cell + 0.5) * pixel * unit / res;
	}
	vec3 c = textureLod(screen, uv, 0.0).rgb;
	if (paint > 0.0) {
		vec2 wobble = (vec2(noise(uv * 90.0), noise(uv * 90.0 + 40.0)) - 0.5) * paint * 0.7;
		c = brush(uv + wobble * SCREEN_PIXEL_SIZE * unit, SCREEN_PIXEL_SIZE * unit, paint);
	}
	if (tilt > 0.0) {
		float r = tilt * smoothstep(0.10, 0.5, abs(uv.y - focus_y));
		vec3 s = vec3(0.0);
		for (int i = 0; i < 40; i++) {
			float a = float(i) * 2.39996;
			s += textureLod(screen, uv + vec2(cos(a), sin(a)) * sqrt(float(i) / 40.0) * r * unit * SCREEN_PIXEL_SIZE, 0.0).rgb;
		}
		c = s / 40.0;
	}
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(vec3(l), c, saturation);
	c = clamp((c - 0.5) * contrast + 0.5, 0.0, 1.0);
	if (levels > 0.0) c = floor(clamp(c + bayer(cell) * dither / levels, 0.0, 1.0) * levels + 0.5) / levels;
	if (mono > 0.0) c = mix(c, mix(mono_dark, mono_light, clamp((l - 0.5) * contrast + 0.5, 0.0, 1.0)), mono);
	if (paper > 0.0) {
		vec2 p = uv * res / unit;
		c *= 1.0 - paper * (noise(p * 0.35) * 0.5 + noise(p * vec2(0.08, 0.6)) * 0.3 + noise(p * 0.02) * 0.4 - 0.3);
	}
	c *= 1.0 - vignette * smoothstep(0.35, 0.95, length((uv - 0.5) * vec2(1.15, 1.0)));
	COLOR = vec4(c, 1.0);
}
