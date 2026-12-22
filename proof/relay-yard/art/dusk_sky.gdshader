shader_type sky;
uniform vec3 top : source_color;
uniform vec3 middle : source_color;
uniform vec3 horizon : source_color;
uniform vec3 sun : source_color;
uniform vec3 sun_dir = vec3(0.0, 0.1, -1.0);
uniform float sun_size = 0.05;
uniform float stars = 0.0;
uniform float clouds = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1,0)), f.x), mix(hash(i + vec2(0,1)), hash(i + vec2(1,1)), f.x), f.y);
}

void sky() {
	float h = max(EYEDIR.y, 0.0);
	vec3 c = mix(horizon, middle, smoothstep(0.0, 0.22, h));
	c = mix(c, top, smoothstep(0.18, 0.62, h));
	float d = acos(clamp(dot(EYEDIR, normalize(sun_dir)), -1.0, 1.0));
	c += sun * 0.45 * exp(-d * 5.0);
	vec2 p = vec2(atan(EYEDIR.x, -EYEDIR.z) * 3.0, h * 11.0);
	float n = noise(p * vec2(1.0, 1.6)) * 0.55 + noise(p * vec2(2.3, 3.7) + 3.0) * 0.3 + noise(p * vec2(5.0, 8.0)) * 0.15;
	c = mix(c, mix(middle, sun, 0.55), smoothstep(0.52, 0.72, n) * clouds * smoothstep(0.02, 0.12, h));
	c = mix(c, sun * 1.15, smoothstep(sun_size, sun_size * 0.92, d));
	vec2 cell = EYEDIR.xy / max(0.2, abs(EYEDIR.z)) * 60.0;
	c += stars * step(0.985, hash(floor(cell))) * smoothstep(0.45, 0.1, length(fract(cell) - 0.5)) * smoothstep(0.1, 0.4, h);
	COLOR = c;
}
