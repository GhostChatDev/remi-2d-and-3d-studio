shader_type spatial;
// Road, gutter, kerb and pavement. COLOR: tint (green = how much water stands here on the road), alpha = which surface.
#include "common.gdshaderinc"
uniform float wet = 0.0;              // 0 dry, 1 the rain is just over
uniform float puddles = 0.04;         // water left in the low places
uniform sampler2D mirror : filter_linear, repeat_disable; uniform sampler2D smeared : filter_linear, repeat_disable; uniform bool has_mirror = false; uniform bool paint = false; uniform float long_gain = 1.9;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float layer = floor(COLOR.a * 16.0); bool road = layer > 9.5 && layer < 10.5; bool slab = layer > 11.5; vec2 p = at.xz; vec3 c; vec4 n;
	vec3 big = texture(surf_d, vec3(p / 17.0, 15.0)).rgb; vec3 mid = texture(surf_d, vec3(p.yx / 5.3, 15.0)).rgb; vec4 fine = texture(surf_n, vec3(p / 1.9, 15.0)); float water = 0.0;
	if (road) {
		float low_place = paint ? 0.0 : COLOR.g;
		c = texture(surf_d, vec3(p / 4.0, 10.0)).rgb; n = texture(surf_n, vec3(p / 4.0, 10.0)); vec4 stones = texture(surf_n, vec3(p.yx / 1.5 + 0.37, 11.0)); n.rg = mix(n.rg, stones.rg, 0.6);
		vec3 old = texture(surf_d, vec3(p / 3.0, 11.0)).rgb * 1.05; float where = smoothstep(0.50, 0.66, big.r); c = mix(c, old, where); n = mix(n, texture(surf_n, vec3(p / 3.0, 11.0)), where);       // old, cracked pieces between newer ones
		vec2 cell = floor(vec2(p.x / 5.1 + 0.02, p.y / 7.3)); vec2 in_cell = fract(vec2(p.x / 5.1 + 0.02, p.y / 7.3)); float h = fract(sin(dot(cell, vec2(12.99, 78.23))) * 43758.5);
		if (h > 0.70) { vec2 s = vec2(0.30, 0.22) * (0.6 + h * 0.6); vec2 d = abs(in_cell - 0.5) - s; float e = max(d.x * 5.1, d.y * 7.3) + (mid.r - 0.5) * 0.10; float in_patch = 1.0 - smoothstep(-0.02, 0.02, e); c = mix(c, c * 0.80 + 0.004, in_patch); c *= 1.0 - 0.42 * (1.0 - smoothstep(0.02, 0.07, abs(e))); }   // mended pieces, sealed with tar
		float lane = abs(fract((p.x + 0.2) / 4.2 + 0.0) - 0.5) * 4.2; float main_road = step(-7.0, p.x) * step(p.x, 6.5); float tracks = exp(-pow((lane - 0.85) / 0.32, 2.0)) * main_road; float oil = exp(-pow(lane / 0.42, 2.0)) * main_road * smoothstep(0.25, 0.7, mid.r);
		c *= 0.92 * mix(0.80, 1.22, big.r) * (1.0 - 0.16 * tracks) * (1.0 - 0.42 * oil); c = mix(c, c * vec3(0.55, 0.50, 0.44), smoothstep(0.3, 1.0, low_place) * 0.6);
		water = smoothstep(0.95 - puddles, 1.08 - puddles * 0.75, low_place * 0.42 + big.r * 0.45 + mid.r * 0.24 - 0.06);
		if (paint) { float worn = smoothstep(0.40, 0.68, fine.r * 0.50 + mid.r * 0.40 + n.a * 0.18 + tracks * 0.10); c = mix(to_linear(COLOR.rgb) * 0.62 * (0.8 + 0.3 * mid.r), c, worn * 0.92); }
	} else {
		c = texture(surf_d, vec3(UV, layer)).rgb; n = texture(surf_n, vec3(UV, layer)); c *= to_linear(COLOR.rgb) * mix(0.72, 1.12, big.r);
		if (slab) { c *= 1.0 - 0.30 * smoothstep(0.55, 0.95, mid.r); c *= 1.0 - 0.24 * smoothstep(0.55, 0.9, mid.b); water = smoothstep(0.94 - puddles * 0.8, 1.08 - puddles * 0.6, big.r * 0.60 + mid.r * 0.35); }
	}
	float damp = clamp(max(water, wet * (0.72 + 0.28 * mid.r)), 0.0, 1.0); c *= mix(1.0, 0.42, damp); vec3 flat_n = mix(vec3(n.rg, 1.0), vec3(0.5, 0.5, 1.0), max(water, wet * 0.62)); NORMAL_MAP = vec3(flat_n.rg, 1.0); NORMAL_MAP_DEPTH = 1.0;
	ALBEDO = c * mix(0.5, 1.0, n.a); ROUGHNESS = mix(clamp(n.b, 0.55, 1.0), mix(0.38, 0.06, water), damp); SPECULAR = mix(0.25, 0.5, damp);
	// what the wet ground mirrors: the true picture from below, pulled long where the road is rough
	IRRADIANCE = vec4(soft_light(UV2), 1.0); vec3 e = vec3(0.0); float f = 0.02 + 0.98 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0); f = mix(f, 0.22 + f * 1.2, wet);
	if (has_mirror) {
		vec2 s = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y); vec4 slow = texture(surf_n, vec3(p / 1.9, 15.0), 2.5); vec2 bump = (slow.rg - 0.5) * vec2(0.040, 0.12) + (flat_n.rg - 0.5) * vec2(0.006, 0.012);      // broad waves: small ones tear the picture into flakes
	 vec3 long = (min(texture(smeared, s + bump).rgb, vec3(6.0)) + min(texture(smeared, s - bump * 0.7 + vec2(0.0, 0.012)).rgb, vec3(6.0))) * 0.5; vec2 b2 = bump * mix(0.40, 0.08, water); vec2 t = vec2(0.0011, 0.0026) * mix(2.2, 1.0, water);
		vec3 clear = (min(texture(mirror, s + b2 + t).rgb, vec3(6.0)) + min(texture(mirror, s + b2 - t).rgb, vec3(6.0)) + min(texture(mirror, s + b2 + vec2(t.x, -t.y)).rgb, vec3(6.0)) + min(texture(mirror, s + b2 + vec2(-t.x, t.y)).rgb, vec3(6.0))) * 0.25;
		float k = mix(0.36, 0.66, water); e += (long * (1.0 - k) * long_gain + clear * k) * f * damp; SPECULAR = 0.0;
	}
	EMISSION = e;
}
