shader_type spatial;
// Cloth, leather and metal: up to eight kinds on one person, each with a colour, a weave and a shine.
render_mode cull_disabled;
#include "res://kit/rig/flesh/flesh_common.gdshaderinc"

uniform vec4 colours[8] : source_color;
uniform vec4 kinds[8];                    // weave (0 plain, 1 cloth, 2 knit, 3 leather, 4 metal), threads for a metre, roughness, sheen
varying vec4 kind;
varying float open;

float folds(vec2 p) {
	p += vec2(grain(p * 0.37 + 5.0), grain(p * 0.31 + 11.0)) * 2.4;
	float a = 1.0 - abs(grain(p) * 2.0 - 1.0);
	return a * a * 0.75 + grain(p * 2.3) * 0.25;
}

// COLOR: red = kind (0..7) / 7, green = light that comes in, blue = worn edge, alpha = folds: 0.5 none, to 0 across the limb, to 1 along it
void fragment() {
	int i = int(COLOR.r * 7.0 + 0.5);
	kind = kinds[i];
	open = COLOR.g;
	vec3 c = colours[i].rgb;
	vec3 n = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	vec3 base = n;
	vec2 q = UV * kind.y * 4.0;
	float size = max(length(dFdx(q)), length(dFdy(q)));
	float near = 1.0 - smoothstep(0.35, 0.9, size);
	vec2 slope = vec2(0.0);
	float weave = 0.0;
	if (kind.x < 1.5 && kind.x > 0.5) {                   // threads over and under
		vec2 f = fract(q) - 0.5;
		float over = step(0.5, fract((floor(q.x) + floor(q.y)) * 0.5));
		slope = mix(vec2(-f.x * 2.0, -f.y * 0.5), vec2(-f.x * 0.5, -f.y * 2.0), over) * near;
		weave = (0.5 - dot(f, f) * 1.6) * near;
	} else if (kind.x < 2.5 && kind.x > 1.5) {            // ribs of a knit
		float f = fract(q.x) - 0.5;
		slope = vec2(-f * 3.0, sin(q.y * 6.283) * 0.4) * near;
		weave = (0.25 - f * f * 2.0) * near;
	} else if (kind.x < 3.5 && kind.x > 2.5) {            // grain of leather
		float g = grain(q);
		slope = vec2(grain(q + vec2(0.4, 0.0)) - g, grain(q + vec2(0.0, 0.4)) - g) * 3.0 * near;
		weave = (g - 0.5) * 0.35 * near;
	}
	n = bumped(n, VERTEX, UV, slope * 0.0007);
	NORMAL = n;
	float much = abs(COLOR.a - 0.5) * 2.0;
	vec2 f0 = COLOR.a > 0.5 ? vec2(46.0, 5.0) : vec2(13.0, 38.0);
	vec2 at = UV * 4.0 * f0;
	float here = folds(at);
	vec2 hill = vec2(folds(at + vec2(0.12, 0.0)) - here, folds(at + vec2(0.0, 0.12)) - here) / 0.12 * f0;
	n = bumped(n, VERTEX, UV * 4.0, hill * 0.0085 * much);
	NORMAL = n;
	open *= mix(1.0, 0.55 + 0.75 * here, much * 0.7);
	float blot = grain(UV * 60.0) * 0.6 + grain(UV * 210.0) * 0.4;
	c *= (1.0 + weave * 0.18) * mix(0.90, 1.08, blot);
	c = mix(c, c * 1.35 + 0.035, COLOR.b * (0.55 + 0.6 * blot) * (kind.x > 3.5 ? 0.5 : 1.0));
	float up = clamp((mat3(INV_VIEW_MATRIX) * base).y * 0.5 + 0.5, 0.0, 1.0);
	float dirt = dust * smoothstep(0.25, 0.7, blot * 0.8 + up * 0.25);
	c = mix(c, dust_color.rgb, dirt * 0.7) * mix(vec3(1.0), tint.rgb, 0.6);
	ALBEDO = mix(c, flash_color.rgb, flash);
	AO = open * mix(0.60, 1.0, up);
	AO_LIGHT_AFFECT = 0.5;
	ROUGHNESS = kind.z;
	METALLIC = kind.x > 3.5 ? 0.6 : 0.0;
	SPECULAR = 0.25;
	EMISSION = rim_color.rgb * edge_light(base, VIEW, INV_VIEW_MATRIX) * (0.06 + c) * 0.7 * open + flash_color.rgb * flash * 0.8;
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	vec3 lit = lit_by(nl, vec3(0.10), LIGHT_IS_DIRECTIONAL);
	float far = LIGHT_IS_DIRECTIONAL ? sun : 1.0;
	DIFFUSE_LIGHT += lit * LIGHT_COLOR * ATTENUATION / PI * mix(0.45, 1.0, open);
	float fuzz = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * kind.w;
	DIFFUSE_LIGHT += fuzz * clamp(nl * 0.6 + 0.4, 0.0, 1.0) * LIGHT_COLOR * ATTENUATION / PI * far;
	float f0 = kind.x > 3.5 ? 0.55 : 0.04;
	vec3 hue = kind.x > 3.5 ? ALBEDO * 2.2 : vec3(1.0);
	SPECULAR_LIGHT += hue * LIGHT_COLOR * ATTENUATION * ggx(NORMAL, VIEW, LIGHT, kind.z, f0) * open * far;
}
