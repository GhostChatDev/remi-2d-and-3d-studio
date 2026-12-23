shader_type spatial;
// An eye: white with fine veins, an iris drawn by code under a clear dome, wet, dark under the lids, always with the lamp in it.
render_mode cull_back, ambient_light_disabled, fog_disabled;
#include "res://kit/rig/flesh/flesh_common.gdshaderinc"

uniform vec4 iris : source_color = vec4(0.36, 0.24, 0.14, 1.0);
uniform vec2 gaze = vec2(0.0);                          // where it looks, radians: to its left, up
uniform float wide : hint_range(0.5, 1.6) = 1.0;        // the pupil
varying float open;
varying vec3 before;
varying vec3 stuff;
varying vec3 nw;

void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float r = length(q) * 1.6755;
	vec2 dir = q / max(length(q), 1e-5) * r - gaze;       // radians from the middle of the look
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
	float vein = smoothstep(0.62, 0.92, grain(vec2(turn * 9.0, r * 9.0)) * 0.55 + grain(vec2(turn * 23.0, r * 17.0)) * 0.45) * smoothstep(0.50, 1.0, r);
	vec3 white = mix(vec3(0.56, 0.50, 0.46), vec3(0.50, 0.20, 0.16), vein * 0.6 + 0.35 * smoothstep(0.50, 1.2, abs(q.x) * 1.7));
	stuff = mix(col, white, smoothstep(0.94, 1.07, a)) * mix(0.12, 1.0, open);
	mat3 world = mat3(INV_VIEW_MATRIX);
	nw = world * normalize(NORMAL);
	vec3 v = world * normalize(VIEW);
	vec3 light = mix(floor_color, sky_color, smoothstep(-0.7, 0.9, nw.y)) * open;
	light += (clamp(dot(nw, normalize(rim_a_way)) * 0.7 + 0.3, 0.0, 1.0) * rim_a_color + clamp(dot(nw, normalize(rim_b_way)) * 0.7 + 0.3, 0.0, 1.0) * rim_b_color) * open * 0.5;
	vec3 away = reflect(-v, nw);
	vec3 lamp = normalize(normalize(key_way) + world * vec3(0.0, 0.15, 1.1));
	float glint = smoothstep(0.975, 0.988, dot(away, lamp));
	before = stuff * light + seen(away, 0.10) * 0.05 * open + key_color * 0.55 * glint * open * open * (1.0 - smoothstep(1.0, 1.6, a));
	before = mix(before, flash_color.rgb * 2.0, flash);
	ALBEDO = vec3(0.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = film(before);
}

void light() {
	mat3 world = mat3(INV_VIEW_MATRIX);
	vec3 l = world * LIGHT;
	vec3 add = stuff * clamp((dot(nw, l) + 0.33) / 1.33, 0.0, 1.0) * vec3(1.0, 0.95, 0.92) + min(ggx(nw, world * VIEW, l, 0.17, 0.03), 8.0) * open;
	SPECULAR_LIGHT += missing(before + add * mix(0.35, 1.0, ATTENUATION) * key_color * open, before);
}
