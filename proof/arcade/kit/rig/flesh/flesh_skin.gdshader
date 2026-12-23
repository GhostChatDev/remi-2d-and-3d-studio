shader_type spatial;
// Skin: light goes in and comes out red, so the edge of the shade is warm; two soft shines, one wide, one narrow; pores close by.
render_mode cull_back;
#include "res://kit/rig/flesh/flesh_common.gdshaderinc"

uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D depth : filter_linear_mipmap;      // red height, green hollow, blue shine
uniform vec4 blood : source_color = vec4(0.62, 0.20, 0.13, 1.0);
uniform float shine : hint_range(0.0, 2.0) = 1.0;
uniform float bump : hint_range(0.0, 3.0) = 1.0;

varying float wet;
varying float hollow;

void fragment() {
	vec3 d = texture(depth, UV).rgb;
	const float P = 1.0 / 1024.0;
	vec2 slope = vec2(texture(depth, UV + vec2(P, 0.0)).r - texture(depth, UV - vec2(P, 0.0)).r, texture(depth, UV + vec2(0.0, P)).r - texture(depth, UV - vec2(0.0, P)).r) / (2.0 * P);
	vec3 n = normalize(NORMAL);
	vec3 base = n;
	// pores: too fine for the picture, seen only from near
	float size = length(fwidth(UV)) * 1500.0;
	float near = 1.0 - smoothstep(0.25, 1.1, size);
	vec2 q = UV * 1500.0;
	vec2 fine = vec2(grain(q + vec2(0.5, 0.0)) - grain(q - vec2(0.5, 0.0)), grain(q + vec2(0.0, 0.5)) - grain(q - vec2(0.0, 0.5))) * 1500.0;
	n = bumped(n, VERTEX, UV, slope * 0.0030 * bump + fine * 0.000045 * near * bump);
	NORMAL = n;
	vec3 c = texture(colour, UV).rgb * mix(vec3(1.0), tint.rgb, 0.5);
	float up = clamp((mat3(INV_VIEW_MATRIX) * base).y * 0.5 + 0.5, 0.0, 1.0);
	float dirt = dust * smoothstep(0.30, 0.75, grain(UV * 26.0) * 0.55 + grain(UV * 90.0) * 0.3 + up * 0.25);
	c = mix(c, dust_color.rgb * 0.8, dirt * 0.75);
	ALBEDO = mix(c, flash_color.rgb, flash);
	AO = d.g * mix(0.62, 1.0, up);
	AO_LIGHT_AFFECT = 0.35;
	ROUGHNESS = 0.55;
	SPECULAR = 0.15;
	hollow = d.g;
	float drops = smoothstep(0.80, 0.86, grain(UV * 210.0)) * near;
	wet = d.b * shine * (1.0 - dirt * 0.8) * (1.0 + sweat * (1.1 + 5.0 * drops));
	EMISSION = rim_color.rgb * edge_light(base, VIEW, INV_VIEW_MATRIX) * (0.10 + c * 0.9) * 0.7 * d.g + flash_color.rgb * flash * 0.8;
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	// red goes farther through skin than green and blue: the edge of the shade is warm
	vec3 lit = lit_by(nl, vec3(0.30, 0.17, 0.13), LIGHT_IS_DIRECTIONAL);
	DIFFUSE_LIGHT += lit * LIGHT_COLOR * ATTENUATION / PI * mix(0.6, 1.0, hollow);
	float s = ggx(NORMAL, VIEW, LIGHT, 0.56, 0.030) * 0.85 + ggx(NORMAL, VIEW, LIGHT, mix(0.36, 0.24, sweat), 0.028) * 0.35;
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * s * wet * hollow * (LIGHT_IS_DIRECTIONAL ? sun : 1.0);
}
