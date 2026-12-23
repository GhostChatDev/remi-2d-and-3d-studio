shader_type spatial;
// The floor of the three stages. A mirror picture (a second camera under the floor) shows in puddles and thin water.

#include "res://kit/light/lgt_sum.gdshaderinc"

uniform int kind = 0;                                  // 0 wet roof, 1 iron over fire, 2 marble under a film of sea
uniform sampler2D mirror : source_color, filter_linear, repeat_disable;
uniform float mirror_on : hint_range(0.0, 1.0) = 0.0;
uniform float clock = 0.0;
uniform float dim : hint_range(0.0, 1.0) = 0.0;
uniform float half_size = 5.35;

varying vec3 at;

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

float cloud(vec2 p) {
	return noise(p) * 0.55 + noise(p * 2.1 + 3.1) * 0.3 + noise(p * 4.3 + 9.7) * 0.15;
}

// rings of rain drops: height gives how strong, direction where to
vec3 rings(vec2 p, float t) {
	vec3 sum = vec3(0.0);
	for (int k = 0; k < 2; k++) {
		vec2 q = p * (2.2 + float(k) * 1.1) + float(k) * 7.3;
		vec2 cell = floor(q);
		float turn = t * 1.15 + hash(cell + float(k)) * 5.0;
		float age = fract(turn);
		vec2 mid = vec2(hash(cell + floor(turn)), hash(cell + floor(turn) + 11.0)) * 0.5 + 0.25;
		vec2 d = fract(q) - mid;
		float r = length(d);
		float ring = smoothstep(0.05, 0.0, abs(r - age * 0.42)) * (1.0 - age);
		sum += vec3(d / max(r, 0.001) * ring, ring);
	}
	return sum;
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = at.xz;
	vec3 c;
	vec3 shine = vec3(0.0);
	float water = 0.0;
	float rough = 0.8;
	vec2 bend = vec2(0.0);
	float big = cloud(p * 0.7);
	if (kind == 0) {
		vec2 b = p / 1.07;
		vec2 f = abs(fract(b) - 0.5);
		float joint = smoothstep(0.5, 0.475, max(f.x, f.y));
		c = mix(vec3(0.040, 0.060, 0.055), vec3(0.135, 0.155, 0.172) * (0.75 + 0.5 * hash(floor(b))), joint);
		c *= 0.75 + 0.6 * noise(p * 9.0);
		// a round pattern in the middle: a lantern in a ring
		float r = length(p);
		float line = smoothstep(0.05, 0.02, abs(r - 2.35)) + smoothstep(0.035, 0.015, abs(r - 2.15));
		line += smoothstep(0.03, 0.01, abs(r - 0.8)) + step(r, 2.15) * step(0.8, r) * smoothstep(0.03, 0.01, abs(fract(atan(p.y, p.x) / 6.28318 * 12.0) - 0.5) * r * 0.52);
		c = mix(c, vec3(0.20, 0.135, 0.05), clamp(line, 0.0, 1.0) * 0.75);
		water = 0.30 + 0.62 * smoothstep(0.44, 0.60, big);
		vec3 ring = rings(p, clock);
		bend = ring.xy * 0.035 + (vec2(noise(p * 6.0 + clock * 0.6), noise(p * 6.0 - clock * 0.5)) - 0.5) * 0.012;
		shine += vec3(0.10, 0.14, 0.18) * ring.z * water;
		rough = mix(0.55, 0.12, water);
	} else if (kind == 1) {
		vec2 b = p / 1.337;
		vec2 f = fract(b) - 0.5;
		vec2 cell = floor(b);
		float edge = max(abs(f.x), abs(f.y));
		float grate = step(0.62, hash(cell * 3.7 + 1.0)) * step(abs(cell.x + 0.5), 3.0) * step(abs(cell.y + 0.5), 3.0);
		c = vec3(0.105, 0.098, 0.096) * (0.7 + 0.6 * hash(cell)) * (0.7 + 0.6 * noise(p * 11.0));
		c *= 0.8 + 0.4 * step(0.5, fract((p.x + p.y) * 7.0)) * step(0.5, fract((p.x - p.y) * 7.0));
		float hole = grate * step(edge, 0.42) * step(0.45, fract(f.x * 14.0));
		float seam = smoothstep(0.485, 0.499, edge);
		float fire = 0.45 + 0.55 * cloud(p * 1.6 + vec2(clock * 0.25, -clock * 0.17));
		c *= (1.0 - hole) * (1.0 - seam * 0.8);
		shine += vec3(1.0, 0.27, 0.04) * (hole * 1.5 + seam * 0.10) * fire * fire * 1.7;
		shine += vec3(0.42, 0.09, 0.015) * grate * (1.0 - hole) * fire * 0.16;
		water = 0.10;
		rough = 0.42;
	} else {
		vec2 b = p / 1.34;
		vec2 f = abs(fract(b) - 0.5);
		float joint = smoothstep(0.5, 0.485, max(f.x, f.y));
		float vein = smoothstep(0.03, 0.0, abs(cloud(p * 1.3 + 4.0) - 0.5));
		float light = mod(floor(b.x) + floor(b.y), 2.0);
		c = mix(vec3(0.23, 0.19, 0.20), vec3(0.36, 0.31, 0.29), light) * (0.8 + 0.4 * big);
		c = mix(c, vec3(0.13, 0.16, 0.18), vein * 0.5) * mix(0.35, 1.0, joint);
		float r = length(p);
		float a = atan(p.y, p.x);
		float wave = smoothstep(0.07, 0.03, abs(r - 2.4 - 0.12 * sin(a * 16.0))) + smoothstep(0.05, 0.02, abs(r - 1.9)) + smoothstep(0.04, 0.02, abs(r - 0.55 - 0.25 * abs(sin(a * 4.0))));
		c = mix(c, vec3(0.05, 0.16, 0.20), clamp(wave, 0.0, 1.0) * 0.8);
		vec2 drift = vec2(clock * 0.10, clock * 0.06);
		float w1 = noise(p * 3.0 + drift * 5.0);
		float w2 = noise(p * 5.0 - drift * 7.0 + 5.0);
		bend = vec2(w1 - 0.5, w2 - 0.5) * 0.045;
		float caustic = pow(1.0 - abs(w1 + noise(p * 3.4 - drift * 6.0) - 1.0), 9.0);
		c += vec3(0.30, 0.24, 0.17) * caustic * 0.42;
		water = 0.55 + 0.25 * smoothstep(0.35, 0.7, big);
		rough = 0.16;
	}
	float rim = 1.0 - clamp(dot(normalize(VIEW), normalize(NORMAL)), 0.0, 1.0);
	float seen = water * mix(0.22, 1.0, rim * rim) * mirror_on;
	vec2 uv = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + bend * vec2(1.0, 2.2);
	vec3 back = texture(mirror, clamp(uv, vec2(0.002), vec2(0.998))).rgb;
	float shade = smoothstep(half_size, half_size - 0.9, max(abs(p.x), abs(p.y)));
	c *= mix(0.45, 1.0, shade);
	// the paint above is written as light, so it is turned into a screen colour here; the mirror is light of its own
	LGT(sqrt(c * (1.0 - seen * 0.75)) * (1.0 - dim * 0.55), (shine + back * seen) * (1.0 - dim * 0.8), max(rough, 0.3), 0.0, 1.0);
}
