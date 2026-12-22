shader_type spatial;
// Everything of a stage that stands still or turns: colour from the points, patterns worked out from the place in the world.
render_mode diffuse_burley;

uniform float dim : hint_range(0.0, 1.0) = 0.0;       // 1 = the world goes dark behind a super
uniform float clock = 0.0;
uniform float wet : hint_range(0.0, 1.0) = 0.0;
uniform float sway = 0.0;                              // metres, leaves and cloth only
uniform vec4 bounce : source_color = vec4(0.0);        // light that comes up from the floor
uniform float bounce_high = 1.6;                       // metres it reaches

varying vec3 at;
varying vec3 facing;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	int kind = int(UV.x + 0.5);
	if (kind == 5 || kind == 7) {
		float move = sin(clock * 1.7 + at.x * 1.3 + at.z * 0.9) + 0.5 * sin(clock * 3.1 + at.y * 4.0 + at.x * 2.0);
		VERTEX += (inverse(mat3(MODEL_MATRIX)) * vec3(0.7, 0.1, 0.4)) * move * sway;
	}
}

void fragment() {
	int kind = int(UV.x + 0.5);
	vec3 way = abs(facing);
	vec2 p = way.y > way.x && way.y > way.z ? at.xz : (way.x > way.z ? at.zy : at.xy);
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	float rough = 0.85;
	float glow = UV.y;
	float cloud = noise(p * 0.9) * 0.6 + noise(p * 3.7) * 0.4;
	c *= 0.72 + 0.5 * cloud;
	if (kind == 1) {                                    // planks, upright
		float n = floor(p.x / 0.17);
		float gap = smoothstep(0.0, 0.10, abs(fract(p.x / 0.17) - 0.5) * -1.0 + 0.5);
		c *= (0.70 + 0.5 * hash(vec2(n, 3.0))) * mix(0.25, 1.0, gap) * (0.85 + 0.3 * noise(vec2(p.x * 40.0, p.y * 2.0)));
	} else if (kind == 2) {                             // bricks
		vec2 b = p / vec2(0.46, 0.17);
		b.x += 0.5 * mod(floor(b.y), 2.0);
		vec2 f = fract(b);
		float joint = smoothstep(0.0, 0.05, f.x) * smoothstep(1.0, 0.95, f.x) * smoothstep(0.0, 0.12, f.y) * smoothstep(1.0, 0.88, f.y);
		c *= mix(0.32, 0.75 + 0.5 * hash(floor(b)), joint);
	} else if (kind == 3) {                             // big worn stones
		vec2 b = p / vec2(1.15, 0.62);
		b.x += 0.43 * mod(floor(b.y), 2.0);
		vec2 f = fract(b);
		float joint = smoothstep(0.0, 0.025, f.x) * smoothstep(1.0, 0.975, f.x) * smoothstep(0.0, 0.045, f.y) * smoothstep(1.0, 0.955, f.y);
		c *= mix(0.40, 0.82 + 0.35 * hash(floor(b)), joint);
		c = mix(c, c * vec3(0.55, 0.75, 0.55), smoothstep(0.55, 0.8, noise(p * 2.3)) * 0.6);
	} else if (kind == 4) {                             // iron plates with rivets
		vec2 b = p / vec2(1.0, 0.8);
		vec2 f = fract(b);
		float joint = smoothstep(0.0, 0.02, f.x) * smoothstep(1.0, 0.98, f.x) * smoothstep(0.0, 0.025, f.y) * smoothstep(1.0, 0.975, f.y);
		vec2 r = abs(fract(b * vec2(5.0, 4.0)) - 0.5);
		vec2 edge = min(f, 1.0 - f);
		float rivet = smoothstep(0.17, 0.10, length(r)) * step(min(edge.x * 1.0, edge.y * 0.8), 0.11);
		c *= mix(0.30, 0.8 + 0.35 * hash(floor(b)), joint) * (1.0 + rivet * 0.9);
		c = mix(c, vec3(0.16, 0.06, 0.02), smoothstep(0.52, 0.85, noise(p * 3.1 + 7.0)) * 0.55);
		rough = 0.55;
	} else if (kind == 5) {                             // leaves
		c *= 0.55 + 0.9 * noise(p * 14.0);
	} else if (kind == 6) {                             // far houses with lit windows
		vec2 b = p / vec2(1.25, 1.9);
		vec2 f = fract(b);
		float pane = step(0.2, f.x) * step(f.x, 0.8) * step(0.28, f.y) * step(f.y, 0.78);
		float lit = step(0.60, hash(floor(b) + floor(at.xz * 0.02))) * step(way.y, 0.5);
		vec3 lamp = mix(vec3(1.0, 0.62, 0.26), vec3(0.45, 0.80, 1.0), step(0.78, hash(floor(b) * 1.7)));
		EMISSION += lamp * pane * lit * (0.25 + 0.7 * hash(floor(b) + 5.0)) * (1.0 - dim);
	} else if (kind == 7) {
		c *= 0.8 + 0.4 * sin(p.x * 26.0) * 0.3;
	}
	c *= mix(0.55, 1.0, smoothstep(-0.05, 0.55, abs(at.y)));       // darker where it meets the floor
	ALBEDO = c * (1.0 - dim * 0.85) * mix(1.0, 0.62, wet);
	ROUGHNESS = mix(rough, 0.28, wet);
	SPECULAR = mix(0.25, 0.6, max(wet, kind == 4 ? 0.7 : 0.0));
	EMISSION += (pow(COLOR.rgb, vec3(2.2)) * glow + bounce.rgb * c * 3.0 * smoothstep(bounce_high, 0.0, at.y) * step(-0.2, at.y)) * (1.0 - dim * 0.9);
}
