// The light of the yard behind the ring: three fires in the arches, the evening sky, the haze between.
#include "res://kit/rig/flesh/flesh_common.gdshaderinc"
uniform float clock = 0.0;
uniform vec3 haze_low = vec3(2.3, 1.45, 0.95);
uniform vec3 haze_high = vec3(1.10, 1.30, 1.65);
const vec3 FIRE[3] = vec3[3](vec3(-4.6, 0.9, -7.1), vec3(0.4, 0.9, -7.1), vec3(5.4, 0.9, -7.1));

float flicker(int i) {
	float t = clock * 7.0 + float(i) * 13.7;
	return 0.82 + 0.28 * grain(vec2(t, float(i) * 3.1)) + 0.10 * grain(vec2(t * 2.7, 9.0));
}

vec3 fires(vec3 at, vec3 n) {
	vec3 c = vec3(0.0);
	for (int i = 0; i < 3; i++) {
		vec3 d = FIRE[i] - at;
		float far = length(d);
		c += vec3(3.6, 1.25, 0.32) * flicker(i) * clamp(dot(n, d) / far * 0.75 + 0.25, 0.0, 1.0) / (0.35 + far * far * 0.9);
	}
	return c;
}

vec3 veiled(vec3 c, vec3 at, vec3 eye) {
	float far = length(at - eye);
	vec3 h = mix(haze_low, haze_high, smoothstep(0.0, 3.2, at.y));
	for (int i = 0; i < 3; i++) {                         // the air glows before the fires
		vec2 d = (at.xy - FIRE[i].xy) / vec2(1.9, 2.2);
		h += vec3(4.2, 1.60, 0.50) * flicker(i) * exp(-dot(d, d)) * smoothstep(-2.0, -7.0, at.z);
	}
	return mix(c, h, 1.0 - exp(-max(far - 7.0, 0.0) * 0.075));
}
