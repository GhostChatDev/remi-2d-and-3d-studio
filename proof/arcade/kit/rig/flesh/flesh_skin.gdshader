shader_type spatial;
// Skin: light goes in and comes out red, so the edge of the shade is warm and the blue light feels every pore, the red none. Two shines, one wide,
// one narrow, broken by pores; sweat lies over it as a film with beads and runs.
render_mode cull_back, ambient_light_disabled, fog_disabled;
#include "res://kit/rig/flesh/flesh_common.gdshaderinc"

uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D depth : filter_linear_mipmap_anisotropic;      // red height, green hollow, blue shine
uniform float shine_much : hint_range(0.0, 2.0) = 1.0;
uniform float bump : hint_range(0.0, 3.0) = 1.0;

varying float space;
varying vec3 at_rest;
varying vec3 before;
varying vec3 skin;
varying vec3 soft_n;
varying vec3 wet_n;
varying float wet;
varying float film_;
varying float hollow;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	space = room(w, normalize(mat3(MODEL_MATRIX) * NORMAL));
	at_rest = VERTEX;
}

// The light that skin gives back for one lamp: `n` smooth, `f` with every pore.
vec3 glow(vec3 n, vec3 f, vec3 l) {
	vec3 nl = vec3(dot(mix(f, n, 0.80), l), dot(mix(f, n, 0.45), l), dot(mix(f, n, 0.25), l));
	const vec3 w = vec3(0.24, 0.095, 0.06);
	vec3 t = clamp((nl + w) / (1.0 + w), 0.0, 1.0);
	return mix(t, t * t * (3.0 - 2.0 * t), 0.35);
}

float gloss(vec3 f, vec3 g, vec3 v, vec3 l) {
	return (ggx(f, v, l, 0.58, 0.028) * 0.50 + ggx(f, v, l, 0.36, 0.028) * 0.55) * wet + ggx(g, v, l, 0.21, 0.030) * film_;
}

void fragment() {
	vec4 dd = texture(depth, UV);
	vec3 d = dd.rgb;
	const float P = 1.0 / 2048.0;
	vec2 slope = vec2(texture(depth, UV + vec2(P, 0.0)).r - texture(depth, UV - vec2(P, 0.0)).r, texture(depth, UV + vec2(0.0, P)).r - texture(depth, UV - vec2(0.0, P)).r) / (2.0 * P);
	vec3 n = normalize(NORMAL);
	// pores: too fine for the picture, seen only from near
	float size = length(fwidth(UV)) * 1700.0;
	float near = 1.0 - smoothstep(0.30, 1.3, size);
	vec2 q = UV * 1700.0;
	vec2 fine = vec2(grain(q + vec2(0.5, 0.0)) - grain(q - vec2(0.5, 0.0)), grain(q + vec2(0.0, 0.5)) - grain(q - vec2(0.0, 0.5))) * 1700.0;
	q = UV * 620.0;
	float mid = 1.0 - smoothstep(0.35, 1.4, size * 0.365);
	fine += vec2(grain(q + vec2(0.5, 0.0)) - grain(q - vec2(0.5, 0.0)), grain(q + vec2(0.0, 0.5)) - grain(q - vec2(0.0, 0.5))) * 620.0 * 1.6 * mid;
	vec3 f = bumped(n, VERTEX, UV, slope * 0.0042 * bump + fine * 0.000060 * bump * max(near, 0.35 * mid));
	// beads and runs of sweat
	vec2 s = UV * vec2(300.0, 300.0);
	vec2 cell = floor(s);
	vec2 off = vec2(hash(cell), hash(cell + 17.3)) * 0.6 + 0.2;
	float much = hash(cell + 41.7);
	vec2 to = fract(s) - off;
	float r = length(to) / (0.12 + 0.20 * much);
	float bead = step(1.0 - 0.62 * sweat, hash(cell + 5.1)) * smoothstep(1.0, 0.75, r) * (1.0 - smoothstep(0.30, 0.9, size * 0.176));
	float run = smoothstep(0.52, 0.72, grain(vec2(at_rest.x * 34.0 + at_rest.z * 21.0, at_rest.y * 5.0)) * 0.6 + grain(at_rest.xy * 46.0) * 0.4);
	vec3 c = texture(colour, UV).rgb * mix(vec3(1.0), tint.rgb, 0.5);
	mat3 world = mat3(INV_VIEW_MATRIX);
	vec3 nw = world * n;
	vec3 fw = world * f;
	vec3 gw = world * bumped(mix(n, f, 0.55), VERTEX, UV, to * -bead * 2.6 * 300.0 * 0.00042);
	vec3 v = world * normalize(VIEW);
	float up = nw.y * 0.5 + 0.5;
	float dirt = dust * smoothstep(0.30, 0.75, grain(UV * 26.0) * 0.55 + grain(UV * 90.0) * 0.3 + up * 0.25);
	c = mix(c, dust_color.rgb * 0.8, dirt * 0.65);
	c *= 1.0 - 0.16 * sweat * run;                       // wet skin is a little darker
	hollow = min(d.g, 1.0) * mix(1.0, space, 0.9);
	wet = d.b * shine_much * (1.0 - dirt * 0.85) * hollow;
	film_ = sweat * (0.10 + 0.75 * run + 1.2 * bead) * (0.35 + d.b) * hollow * (1.0 - dirt);
	skin = c;
	soft_n = nw;
	wet_n = gw;
	vec3 shut = pow(vec3(hollow), vec3(0.75, 1.0, 1.1)); // in a hollow light goes from skin to skin and gets red
	vec3 light = mix(floor_color, sky_color, smoothstep(-0.7, 0.9, nw.y)) * shut;
	vec3 a = normalize(rim_a_way);
	vec3 b = normalize(rim_b_way);
	light += glow(nw, fw, a) * rim_a_color * shut + glow(nw, fw, b) * rim_b_color * shut;
	float nv = clamp(dot(fw, v), 0.0, 1.0);
	vec3 see = seen(reflect(-v, fw), 0.55) * (0.028 + 0.30 * pow(1.0 - nv, 5.0)) * wet * 0.9 + seen(reflect(-v, gw), 0.12) * (0.02 + 0.6 * pow(1.0 - clamp(dot(gw, v), 0.0, 1.0), 5.0)) * film_;
	before = c * light + see + gloss(fw, gw, v, a) * rim_a_color + gloss(fw, gw, v, b) * rim_b_color;
	before = mix(before, flash_color.rgb * 2.0, flash);
	ALBEDO = vec3(0.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	NORMAL = f;
	EMISSION = film(before);
}

void light() {
	mat3 world = mat3(INV_VIEW_MATRIX);
	vec3 f = world * NORMAL;
	vec3 l = world * LIGHT;
	vec3 v = world * VIEW;
	vec3 shadow = pow(vec3(ATTENUATION), vec3(0.74, 1.0, 1.08));       // red creeps into the edge of a shadow
	vec3 add = skin * glow(soft_n, f, l) * mix(vec3(0.55, 0.35, 0.3), vec3(1.0), hollow) * shadow + vec3(gloss(f, wet_n, v, l) * ATTENUATION);
	SPECULAR_LIGHT += missing(before + add * key_color * (1.0 - flash), before);
}
