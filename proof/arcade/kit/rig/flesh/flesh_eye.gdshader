shader_type spatial;
// An eye: white with fine veins, an iris drawn by code under a clear dome, a light in it even where no lamp is, dark under the lids.
render_mode cull_back;
#include "res://kit/rig/flesh/flesh_common.gdshaderinc"

uniform vec4 iris : source_color = vec4(0.36, 0.24, 0.14, 1.0);
uniform vec2 gaze = vec2(0.0);                          // where it looks, radians: to its left, up
uniform float wide : hint_range(0.5, 1.6) = 1.0;        // the pupil
varying float open;

void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float r = length(q) * 1.6755;
	vec2 dir = q / max(length(q), 1e-5) * r - gaze;       // radians from the middle of the look
	vec3 v = normalize(VIEW);
	open = COLOR.r;
	float a = length(dir) / 0.405;                       // 1 = edge of the iris
	float turn = atan(dir.y, dir.x);
	float fibre = grain(vec2(turn * 13.0, a * 2.2)) * 0.6 + grain(vec2(turn * 34.0 + 7.0, a * 3.5)) * 0.4;
	float black = 0.36 * wide;
	vec3 col = iris.rgb * mix(0.45, 1.25, smoothstep(0.35, 0.80, fibre));
	col = mix(col, iris.rgb * vec3(1.35, 1.10, 0.75) + 0.01, (1.0 - smoothstep(black, black + 0.28, a)) * 0.5);
	col *= mix(1.0, 0.22, smoothstep(0.72, 1.0, a));       // the dark ring
	col *= 0.75 + 0.5 * smoothstep(0.6, -0.8, dir.y / 0.405);
	col = mix(vec3(0.004), col, smoothstep(black - 0.05, black + 0.05, a));
	float vein = smoothstep(0.70, 0.95, grain(vec2(turn * 9.0, r * 9.0)) * 0.55 + grain(vec2(turn * 23.0, r * 17.0)) * 0.45) * smoothstep(0.55, 1.1, r);
	vec3 white = mix(vec3(0.66, 0.60, 0.56), vec3(0.58, 0.32, 0.28), vein * 0.5 + 0.28 * smoothstep(0.55, 1.2, abs(q.x) * 1.7));
	col = mix(col, white, smoothstep(0.94, 1.07, a));
	ALBEDO = mix(col * mix(0.18, 1.0, open), flash_color.rgb, flash);
	AO = open;
	ROUGHNESS = 0.2;
	SPECULAR = 0.3;
	vec3 away = reflect(-v, normalize(NORMAL));
	float lamp = smoothstep(0.965, 0.985, dot(away, normalize(vec3(-0.42, 0.62, 0.66)))) + 0.25 * smoothstep(0.95, 0.99, dot(away, normalize(vec3(0.55, 0.25, 0.8))));
	EMISSION = vec3(0.85, 0.92, 1.0) * lamp * 0.42 * open * open * (1.0 - smoothstep(1.0, 1.5, a)) + flash_color.rgb * flash * 0.8;
}

void light() {
	vec3 nl = lit_by(dot(NORMAL, LIGHT), vec3(0.33), LIGHT_IS_DIRECTIONAL);
	DIFFUSE_LIGHT += nl * LIGHT_COLOR * ATTENUATION / PI * vec3(1.0, 0.95, 0.92) * mix(0.35, 1.0, open);
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * min(ggx(NORMAL, VIEW, LIGHT, 0.20, 0.03), 6.0) * open;
}
