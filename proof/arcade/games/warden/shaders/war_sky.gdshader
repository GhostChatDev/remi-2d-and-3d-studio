shader_type spatial;
// A dome around the camera: two colours, a band of light at the sea, drawn clouds, the sun. Cheaper than a baked sky and the same in every renderer.
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, depth_draw_never;

uniform vec3 top : source_color = vec3(0.5, 0.6, 0.8);
uniform vec3 low : source_color = vec3(0.9, 0.8, 0.7);
uniform vec3 cloud_color : source_color = vec3(1.0);
uniform float clouds : hint_range(0.0, 1.0) = 0.4;
uniform vec3 sun_way = vec3(0.5, 0.3, 0.2);
uniform vec3 sun_color : source_color = vec3(1.0, 0.9, 0.7);
uniform float sun_size = 1.0;
uniform float spark : hint_range(0.0, 1.0) = 0.0;     // lightning

varying vec3 way;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 9458.5453);
}

float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	way = VERTEX;
}

void fragment() {
	vec3 d = normalize(way);
	float h = clamp(d.y, 0.0, 1.0);
	vec3 c = mix(low, top, smoothstep(0.0, 0.55, h));
	vec2 p = d.xz / (h + 0.18) * 1.6 + vec2(TIME * 0.012, 0.0);
	float n = cloud(p) * 0.55 + cloud(p * 2.3 + 7.0) * 0.3 + cloud(p * 5.1) * 0.15;
	float thick = smoothstep(1.0 - clouds * 0.75, 1.12 - clouds * 0.75, n);
	float inner = smoothstep(1.06 - clouds * 0.75, 1.25 - clouds * 0.75, n);
	c = mix(c, cloud_color * mix(1.0, 0.72, inner), thick * smoothstep(0.02, 0.2, d.y) * 0.85);
	float s = max(dot(d, normalize(sun_way)), 0.0);
	c += sun_color * (smoothstep(0.9985, 0.9990, s) * 1.5 + pow(s, 90.0) * 0.45 + pow(s, 8.0) * 0.16) * sun_size * (1.0 - thick * 0.7);
	c += vec3(0.55, 0.65, 0.95) * spark * (0.35 + n);
	ALBEDO = c;
}
