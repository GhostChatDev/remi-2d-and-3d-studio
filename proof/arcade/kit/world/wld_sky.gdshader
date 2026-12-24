shader_type canvas_item;
// The sky: one gray picture with three bands (light on the clouds, their cover, the brush), coloured by the hour. The same sums: tools/pictures/wld_sky.py, coloured().

uniform sampler2D bands : filter_linear, repeat_enable;
uniform vec2 size = vec2(2294.0, 717.0);
uniform vec2 scroll = vec2(0.0);
uniform vec2 view = vec2(1920.0, 1080.0);
uniform vec3 sky; uniform vec3 middle; uniform vec3 low; uniform vec3 glow; uniform vec3 cloud; uniform vec3 cloud_shade;
uniform vec2 sun = vec2(600.0, 500.0);      // px on the picture
uniform float disc = 34.0;
uniform float moon = 0.0;
uniform float face_of_moon = 0.0;           // which disc is drawn: they change places while both are under the horizon
uniform float stars = 0.0;
uniform float clock = 0.0;
uniform float side = 1.0;
uniform float cover_up = 0.0;               // 1: bad weather, the sky closes
varying vec2 px;

void vertex() {
	px = VERTEX;
}

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

void fragment() {
	vec2 at = (px + scroll) / size;
	float y = clamp(at.y, 0.002, 0.998);
	vec2 uv = vec2(at.x * side, y);
	float light = texture(bands, vec2(uv.x, y / 3.0)).r;
	float cover = texture(bands, vec2(uv.x, (1.0 + y) / 3.0)).r;
	float tone = texture(bands, vec2(uv.x, (2.0 + y) / 3.0)).r;
	tone = (tone + texture(bands, vec2(uv.x + 0.006, (2.0 + y) / 3.0 + 0.002)).r + texture(bands, vec2(uv.x - 0.004, (2.0 + y) / 3.0 - 0.003)).r) / 3.0;      // no single stroke stands out
	float t = clamp(y + (tone - 0.5) * 0.16, 0.0, 1.0);
	vec3 c = mix(mix(sky, middle, smoothstep(0.10, 0.72, t)), low, smoothstep(0.55, 1.0, t));
	vec2 to = (px - sun) / size.y;
	float d = length(to * vec2(1.0, 1.25));
	float shine = 0.80 * exp(-d * d / 0.010) + 0.42 * exp(-d * d / 0.176) + 0.16 * exp(-d * d / 0.81);
	shine *= mix(1.0, 0.55, moon) * (1.0 - cover_up * 0.8);
	c = 1.0 - (1.0 - c) * (1.0 - clamp(shine * (0.92 + 0.3 * (tone - 0.5)), 0.0, 1.0) * glow);
	if (stars > 0.01) {
		vec2 cell = floor(px / 26.0);
		float h = hash(cell);
		vec2 spot = (vec2(hash(cell + 7.0), hash(cell + 19.0)) * 0.7 + 0.15) * 26.0;
		float r = mix(0.7, 1.9, pow(hash(cell + 3.0), 6.0));
		float s = step(0.80, h) * (1.0 - smoothstep(r * 0.5, r + 0.9, length(px - cell * 26.0 - spot)));
		c += s * stars * (0.55 + 0.35 * sin(clock * (0.6 + h) + h * 90.0)) * (1.0 - smoothstep(0.45, 0.95, y)) * vec3(0.86, 0.92, 1.0);
	}
	float r = length(px - sun);
	float wobble = (tone - 0.5) * 3.0;
	vec3 face = mix(glow * 1.05, vec3(0.93, 0.95, 0.90) - 0.08 * smoothstep(0.42, 0.66, texture(bands, vec2(0.31 + (px.x - sun.x) / 1500.0, 0.83 + (px.y - sun.y) / 1400.0)).r), face_of_moon);
	c = mix(c, face, (1.0 - smoothstep(disc - 2.0, disc + 1.5, r + wobble)) * (1.0 - smoothstep(0.10, 0.45, cover)) * (1.0 - smoothstep(0.3, 0.7, cover_up)));      // behind the clouds, never on them
	float l = clamp(light + 0.16 * exp(-d * d / 0.25) - 0.04, 0.0, 1.0);
	l = mix(max(l, 0.46), l, smoothstep(0.45, 0.95, cover));               // thin cloud is never in the shade: a dark seam would look like a shadow on the sky
	vec3 half_ = (cloud + cloud_shade) * 0.5 * vec3(1.08, 0.97, 0.99);
	vec3 body = mix(mix(cloud_shade, half_, smoothstep(0.14, 0.48, l)), cloud, smoothstep(0.42, 0.80, l));
	body = mix(body, low, smoothstep(0.55, 1.05, y) * 0.55);
	float thin = cover * (1.0 - cover) * 4.0;                              // the thin rim of a cloud lets the light through
	body += glow * (0.55 * thin + 0.10) * exp(-d * d / 0.022) * (1.0 - cover_up) * mix(0.55, 1.0, moon);
	c = mix(c, body, cover * 0.96);
	vec3 gray = mix(cloud_shade, middle, 0.35) * (0.86 + 0.34 * tone);
	gray = mix(gray, vec3(dot(gray, vec3(0.3, 0.6, 0.1))) * vec3(0.96, 1.0, 1.06), 0.55) * mix(0.82, 1.06, smoothstep(0.2, 1.0, y));
	c = mix(c, gray, cover_up * 0.92 * (1.0 - 0.28 * cover));
	COLOR = vec4(c, 1.0);
}
