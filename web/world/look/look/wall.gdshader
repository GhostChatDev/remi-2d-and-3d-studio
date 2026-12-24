shader_type spatial;
// Walls, stone, painted wood and metal, cloth: one stack of surfaces, so everything on one chunk is one call to draw.
// UV = metres / size of the surface, UV2 = place on the baked light, COLOR = tint and which surface.
#include "common.gdshaderinc"
uniform float wet = 0.0;
varying vec3 at; varying vec3 tint;
const float GAIN[16] = { 1.05, 1.0, 1.1, 1.15, 1.0, 1.75, 1.95, 1.3, 1.1, 1.2, 1.0, 1.0, 1.0, 1.0, 1.65, 1.0 };
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; tint = to_linear(COLOR.rgb); }
void fragment() {
	float layer = floor(COLOR.a * 16.0); vec3 uv = vec3(UV, layer); int k = int(layer);
	vec3 c = texture(surf_d, uv).rgb * GAIN[k]; vec4 n = texture(surf_n, uv);
	vec3 up = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); float along = abs(up.x) > abs(up.z) ? at.z : at.x; bool flat_top = up.y > 0.7;
	vec3 big = texture(surf_d, vec3(vec2(along, -at.y) / 11.0, 15.0)).rgb; vec3 low = texture(surf_d, vec3(vec2(along, at.x + at.z) / 2.3, 15.0)).rgb;
	c = mix(c, vec3(dot(c, vec3(0.33))), 0.10 * big.r) * mix(0.80, 1.14, big.r);                    // no two pieces of wall the same
	bool built = k <= 5 || k == 13;
	if (built && !flat_top) {
		c *= 1.0 - 0.42 * smoothstep(0.25, 0.85, big.g) * texture(surf_d, vec3(along / 3.1, -at.y / 14.0, 15.0)).g * 1.6;   // rain has run down here
		c *= mix(vec3(0.52, 0.48, 0.44), vec3(1.0), smoothstep(0.1, 0.9 + low.r * 0.9, at.y));             // the street splashes up
	}
	if (k == 6) { c = mix(c, vec3(dot(tint, vec3(0.33))) * 0.0 + vec3(0.55), 0.10 * low.b); }
	c *= tint; if (flat_top) c *= 0.86;
	NORMAL_MAP = vec3(n.rg, 1.0); NORMAL_MAP_DEPTH = 1.0; float joint = mix(1.0, n.a, 0.6);
	ALBEDO = c * joint * mix(1.0, 0.72, wet); float r = n.b; if (k == 6) r = clamp(r * 0.75, 0.32, 1.0); ROUGHNESS = mix(r, r * 0.55, wet * (flat_top ? 1.0 : 0.4)); SPECULAR = k == 6 ? 0.5 : 0.25;
	IRRADIANCE = vec4(soft_light(UV2) * joint, 1.0);
}
