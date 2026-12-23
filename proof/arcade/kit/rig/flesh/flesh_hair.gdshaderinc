// Hair on strips, both passes. The picture: red = tone of a strand, green = how far from the root, blue = a number of its own, alpha = where hair is.
// COLOR of a point: red = light that comes in, green = 1 hair that shines, 0.5 curls, 0 lash, blue = way to the tip, alpha = strength
#include "res://kit/rig/flesh/flesh_common.gdshaderinc"

uniform sampler2D strands : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 hair : source_color = vec4(0.16, 0.10, 0.08, 1.0);
uniform vec4 tips : source_color = vec4(0.24, 0.15, 0.10, 1.0);
uniform float gloss : hint_range(0.0, 2.0) = 1.0;
varying vec3 along;
varying float tone;
varying float open;
varying float smooth_;

void fragment() {
	vec4 t = texture(strands, UV);
	tone = t.r;
	open = COLOR.r;
	vec2 ux = dFdx(UV);
	vec2 uy = dFdy(UV);
	along = normalize((dFdy(VERTEX) * ux.x - dFdx(VERTEX) * uy.x) * sign(ux.x * uy.y - uy.x * ux.y + 1e-9) + vec3(1e-7));
	vec3 col = mix(hair.rgb, tips.rgb, clamp(COLOR.b * 0.9 + (t.b - 0.5) * 0.5, 0.0, 1.0)) * mix(0.66, 1.36, t.r) + 0.004;
	smooth_ = COLOR.g;
	col = mix(vec3(0.012, 0.009, 0.008), col, min(COLOR.g * 2.0, 1.0)) * tint.rgb * mix(0.30, 1.0, open);
	along = normalize(along - NORMAL * dot(along, NORMAL) / max(dot(NORMAL, NORMAL), 1e-4));      // a strip is flat, its shine is not
	NORMAL = normalize(NORMAL);                          // the side of a strip does not matter: its light is that of the head below it
	ALBEDO = mix(col, flash_color.rgb, flash);
	AO = open;
	EMISSION = rim_color.rgb * edge_light(NORMAL, VIEW, INV_VIEW_MATRIX) * (0.05 + col) * 0.5 * smooth_ + flash_color.rgb * flash * 0.8;
#ifdef FINE
	ALPHA = min(t.a * COLOR.a / 0.55, 1.0);
#else
	ALPHA = t.a * COLOR.a;
	ALPHA_SCISSOR_THRESHOLD = 0.55;
#endif
}

// Light runs along the strands: two bands of shine, the second in the colour of the hair.
void light() {
	float nl = dot(NORMAL, LIGHT);
	float side = sqrt(max(1.0 - pow(dot(along, LIGHT), 2.0), 0.0));
	DIFFUSE_LIGHT += lit_by(nl, vec3(LIGHT_IS_DIRECTIONAL ? 0.08 : 0.45), LIGHT_IS_DIRECTIONAL) * mix(0.75, 1.0, side) * LIGHT_COLOR * ATTENUATION / PI * mix(0.45, 1.0, open);
	vec3 h = normalize(LIGHT + VIEW);
	float shift = (tone - 0.5) * 0.22;
	float a = dot(normalize(along + NORMAL * (shift + 0.10)), h);
	float b = dot(normalize(along + NORMAL * (shift - 0.14)), h);
	float s1 = pow(max(1.0 - a * a, 0.0), 45.0);
	float s2 = pow(max(1.0 - b * b, 0.0), 22.0);
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * smoothstep(0.0, 0.45, nl) * open * gloss * smooth_ * smooth_ * (s1 * 0.05 + s2 * 0.40 * (ALBEDO + 0.004)) * (0.25 + 1.5 * tone * tone) * (LIGHT_IS_DIRECTIONAL ? sun : 1.0);
}
