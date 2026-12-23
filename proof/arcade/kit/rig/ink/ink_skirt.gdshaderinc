// A skirt that hangs over two legs. Nothing is simulated: each ring is the tightest band around both legs at that place, so no leg ever comes through; what is loose falls in folds.
uniform vec3 hang_waist;                  // all in the space of the body
uniform mat3 hang_turn = mat3(1.0);       // of the hips
uniform vec3 hip_l;
uniform vec3 hip_r;
uniform vec3 knee_l;
uniform vec3 knee_r;
uniform vec3 foot_l;
uniform vec3 foot_r;
uniform vec4 leg_size = vec4(0.09, 0.065, 0.05, 0.0);     // thigh, knee, ankle
uniform vec3 waist_size = vec3(0.19, 0.16, 0.13);          // side, front, back
uniform vec3 hip_size = vec3(0.21, 0.16, 0.17);
uniform float hang_long = 0.62;
uniform vec3 sway;                        // where the hem lags behind
uniform float fold_deep = 0.030;
uniform float band = 0.0;                  // metres: a waist band in the second colour, part of the skirt itself

vec3 along_leg(vec3 a, vec3 b, vec3 c, vec3 d, float s, out vec3 way) {
	float l0 = distance(a, b);
	float l1 = distance(b, c);
	// cloth bends round at the knee, not sharp
	float soft = min(0.09, l1 * 0.45);
	float k0 = l0 + l1;
	if (abs(s - k0) < soft && l1 > 0.05) {
		vec3 u = (c - b) / l1;
		vec3 v = normalize(d - c);
		float t = (s - k0 + soft) / (2.0 * soft);
		vec3 p0 = c - u * soft;
		vec3 p2 = c + v * soft;
		way = normalize(mix(u, v, t));
		return mix(mix(p0, c, t), mix(c, p2, t), t);
	}
	if (s < l0) {
		way = (b - a) / l0;
		return a + way * s;
	}
	if (s < l0 + l1) {
		way = (c - b) / l1;
		return b + way * (s - l0);
	}
	way = normalize(d - c);
	return c + way * (s - l0 - l1);
}

float phase_of(float a) {
	return a * 7.0 + 1.1 * sin(a * 3.0 + 0.6);
}

float pleat(float a) {
	float x = phase_of(a);
	return pow(0.5 + 0.5 * cos(x), 1.6);
}

vec3 hang_deep(float a, float t, float deep) {
	float s = t * hang_long;
	vec3 right = hang_turn[0];
	vec3 wl;
	vec3 wr;
	vec3 up = hang_turn[1];
	float x0 = abs(dot(hip_r - hip_l, right)) * 0.5;
	vec3 l = along_leg(hang_waist - right * x0 * 0.6, hip_l, knee_l, foot_l, s, wl);
	vec3 r = along_leg(hang_waist + right * x0 * 0.6, hip_r, knee_r, foot_r, s, wr);
	vec3 c = (l + r) * 0.5;
	vec3 down = normalize(mix(-up, normalize(wl + wr + vec3(0.0, -0.35, 0.0)), smoothstep(0.0, 0.35, t)));
	vec3 x = normalize(right - down * dot(right, down));
	vec3 f = cross(down, x);
	vec3 d = x * sin(a) + f * cos(a);
	float thick = mix(mix(leg_size.x, leg_size.y, smoothstep(0.15, 0.85, t)), leg_size.z, smoothstep(0.9, 1.3, t)) + 0.022;
	// a leg that lies across the ring fills more of it there: the cut through a slanting cylinder
	float sl = dot(d, wl);
	float sr = dot(d, wr);
	float right_side = clamp(0.5 + 2.0 * dot(d, r - l) / max(distance(l, r), 0.05), 0.0, 1.0);
	thick *= mix(1.0, mix(1.0 / sqrt(1.0 - min(sl * sl, 0.78)), 1.0 / sqrt(1.0 - min(sr * sr, 0.78)), right_side), smoothstep(0.10, 0.45, t));
	thick *= mix(0.55, 1.0, smoothstep(0.05, 0.40, t));
	thick += 0.016 * (1.0 - smoothstep(0.02, 0.16, min(abs(s - distance(hang_waist - right * x0 * 0.6, hip_l) - distance(hip_l, knee_l)), abs(s - distance(hang_waist + right * x0 * 0.6, hip_r) - distance(hip_r, knee_r)))));
	// from the middle between the legs outward to the band that is tight around both: straight from leg to leg, never in between them
	vec2 half_ = vec2(dot(r - l, x), dot(r - l, f)) * 0.5;
	float apart = length(half_);
	vec2 e2 = apart > 0.002 ? half_ / apart : vec2(1.0, 0.0);
	vec2 ray = vec2(sin(a), cos(a));
	float b_ = abs(dot(ray, e2));
	float over = abs(ray.x * e2.y - ray.y * e2.x);
	float flat_ = thick / max(over, 1e-4);
	float round_ = b_ * apart + sqrt(max(thick * thick - apart * apart * (1.0 - b_ * b_), 0.0));
	float legs = flat_ * b_ <= apart ? flat_ : round_;
	float k = 0.05;
	vec3 e = mix(waist_size, hip_size, smoothstep(0.0, 0.30, t)) + vec3(0.012, 0.020, 0.012);
	float z = cos(a) > 0.0 ? e.y : e.z;
	float body = 1.0 / sqrt(pow(sin(a) / e.x, 2.0) + pow(cos(a) / z, 2.0));
	body *= mix(1.0, 0.92, smoothstep(0.4, 1.0, t));
	float m = clamp(0.5 + 0.5 * (legs - body) / k, 0.0, 1.0);
	float big = mix(body, legs, m) + k * m * (1.0 - m);
	// where a leg pushes, the cloth is tight; elsewhere it falls in folds
	big += band > 0.0 ? 0.011 * smoothstep(1.12, 0.92, s / band) : 0.0;
	float push = smoothstep(0.6, 3.0, apart / thick) * mix(0.45, 0.75, over);
	big += deep * smoothstep(0.08, 1.0, t) * (1.0 - push) * (pleat(a) * 1.5 - 0.1) * smoothstep(0.7, 2.2, band > 0.0 ? s / band : 9.0);
	// the ring is not flat: at each side it lies as high as the leg there
	float whose = clamp(dot(ray, e2) * legs / max(apart, 0.05), -1.0, 1.0) * smoothstep(0.02, 0.10, apart);
	vec3 p = c + d * big + down * dot(r - l, down) * 0.5 * whose * smoothstep(0.2, 0.7, t);
	// cloth can lag behind a leg but not go through it
	p += sway * t * t * mix(0.12, 1.0, smoothstep(-0.2, 0.5, dot(d, sway) / max(length(sway), 1e-4)));
	p.y -= 0.02 * t * pleat(a + 0.4);
	// between two spread legs the cloth hangs through
	float free = 1.0 - smoothstep(0.1, 1.0, legs * b_ / max(apart, 0.03));
	p.y -= free * t * t * clamp(c.y - (hang_waist.y - s * 0.97), 0.0, 0.07);
	return p;
}

vec3 hang(float a, float t) {
	return hang_deep(a, t, fold_deep);
}

// The place with its folds, but the light sees them half as deep: big tones stay big.
void hang_all(float a, float t, float lap, out vec3 p, out vec3 n) {
	p = hang(a, t);
	float half_deep = fold_deep * 0.45;
	vec3 da = hang_deep(a + 0.03, t, half_deep) - hang_deep(a - 0.03, t, half_deep);
	vec3 dt = hang_deep(a, t + 0.02, half_deep) - hang_deep(a, t - 0.02, half_deep);
	n = normalize(cross(dt, da));
	p -= n * lap * 0.012;
}
