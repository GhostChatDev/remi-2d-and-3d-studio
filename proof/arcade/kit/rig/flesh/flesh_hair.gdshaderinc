// Hair on strips and locks, both passes. The picture: red = tone of a strand, green = how far from the root, blue = a number of its own, alpha = where hair is.
// COLOR of a point: red = light that comes in, green = 1 hair, 0 lash, blue = way to the tip, alpha = strength. TANGENT = the way the hair runs.
#include "res://kit/rig/flesh/flesh_common.gdshaderinc"

uniform sampler2D strands : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 hair : source_color = vec4(0.16, 0.10, 0.08, 1.0);
uniform vec4 tips : source_color = vec4(0.24, 0.15, 0.10, 1.0);
uniform vec4 gray : source_color = vec4(0.7, 0.68, 0.65, 0.0);    // alpha = how many strands are gray
uniform float gloss_much : hint_range(0.0, 4.0) = 1.0;
varying float space;
varying vec3 before;
varying vec3 stuff;
varying vec3 along;
varying vec3 nw;
varying float tone;
varying float open;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	space = room(w, normalize(mat3(MODEL_MATRIX) * NORMAL));
}

vec3 strand(vec3 l, vec3 v) {
	float nl = dot(nw, l);
	float side = sqrt(max(1.0 - pow(dot(along, l), 2.0), 0.0));
	vec3 out_ = stuff * clamp((nl + 0.30) / 1.30, 0.0, 1.0) * mix(0.55, 1.0, side);
	vec3 h = normalize(l + v);
	float shift = (tone - 0.5) * 0.30;
	float a = dot(normalize(along + nw * (shift + 0.10)), h);
	float b = dot(normalize(along + nw * (shift - 0.16)), h);
	float s1 = pow(max(1.0 - a * a, 0.0), 60.0);
	float s2 = pow(max(1.0 - b * b, 0.0), 18.0);
	return out_ + smoothstep(-0.05, 0.45, nl) * gloss_much * (s1 * 0.085 + s2 * 0.55 * (stuff + 0.004)) * (0.20 + 1.6 * tone * tone);
}

void fragment() {
	vec4 t = texture(strands, UV);
	tone = t.r;
	mat3 world = mat3(INV_VIEW_MATRIX);
	open = COLOR.r * mix(1.0, space, 0.8) * mix(0.62, 1.0, smoothstep(0.18, 0.55, t.r));
	along = world * normalize(TANGENT + vec3(1e-7));
	vec3 col = mix(hair.rgb, tips.rgb, clamp(COLOR.b * 0.9 + (t.b - 0.5) * 0.5, 0.0, 1.0));
	col = mix(col, gray.rgb, step(1.0 - gray.a * (0.55 + 0.75 * COLOR.b), t.b)) * mix(0.45, 1.45, t.r);
	stuff = mix(vec3(0.010, 0.007, 0.006), col, COLOR.g) * tint.rgb;
	nw = world * normalize(NORMAL);                      // the side of a strip does not matter: its light is that of the lock it lies on
	vec3 v = world * normalize(VIEW);
	vec3 light = mix(floor_color, sky_color, smoothstep(-0.7, 0.9, nw.y)) * open;
	before = stuff * light + strand(normalize(rim_a_way), v) * rim_a_color * open * COLOR.g + strand(normalize(rim_b_way), v) * rim_b_color * open * COLOR.g;
	before = mix(before, flash_color.rgb * 2.0, flash);
	ALBEDO = vec3(0.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = film(before);
#ifdef FINE
	ALPHA = min(t.a * COLOR.a / 0.5, 1.0);
#else
	ALPHA = t.a * COLOR.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
#endif
}

// Light runs along the strands: two bands of shine, the second in the colour of the hair.
void light() {
	mat3 world = mat3(INV_VIEW_MATRIX);
	vec3 add = strand(world * LIGHT, world * VIEW) * mix(0.35, 1.0, open) * mix(0.15, 1.0, ATTENUATION);
	SPECULAR_LIGHT += missing(before + add * key_color * (1.0 - flash), before);
}
