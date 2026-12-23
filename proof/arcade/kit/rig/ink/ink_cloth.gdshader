shader_type spatial;
// Cloth, leather and metal as a drawing. COLOR: red first colour / 15, green line around, blue second colour / 15. The cloth picture: red line, green threshold, blue where the second colour is.
render_mode unshaded, cull_disabled;
#include "res://kit/rig/ink/ink.gdshaderinc"
uniform sampler2D sheet : filter_linear_mipmap_anisotropic;
uniform vec4 lights[12] : source_color;
uniform vec4 shades[12] : source_color;
varying flat int one;
varying flat int two;
varying float s_along;
varying float gloss;

void vertex() {
	at_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	n_world = normalize(mat3(MODEL_MATRIX) * NORMAL);
	one = int(COLOR.r * 15.0 + 0.5);
	two = int(COLOR.b * 15.0 + 0.5);
	s_along = VERTEX.y;
	gloss = COLOR.a;
}

void fragment() {
	vec3 n = normalize(n_world) * (FRONT_FACING ? 1.0 : -1.0);
	vec3 v = normalize(CAMERA_POSITION_WORLD - at_world);
	vec4 m = texture(sheet, UV);
	float off = m.g * 2.0 - 1.0;
	float raw = dot(n, key);
	float shadow = thrown(at_world + n * 0.004, key);
	float lit = min(turn(raw + off * 0.62 - turn_at), cut(shadow));
	float second = cut(m.b - 0.5);
	vec3 c = mix(mix(shades[one].rgb, shades[two].rgb, second), mix(lights[one].rgb, lights[two].rgb, second), lit);
	// polished leather: one lens of light
	c = mix(c, mix(c, vec3(1.0, 0.96, 0.88), 0.72), turn(dot(n, normalize(key * 1.25 + v)) - 0.984) * lit * step(gloss, 0.75));
	float feather = spikes(s_along, 34.0);
	float inked = max(turn(black_at - raw - off * 0.45 + feather * 0.28), turn(0.12 - raw - off * 0.4 + feather * 0.2) * cut(-shadow)) * black_much;
	c = mix(c, ink_colour.rgb, inked);
	float edge = 1.0 - clamp(dot(n, v), 0.0, 1.0);
	float behind = turn(edge + dot(n, back_key) * 0.55 - 0.98) * back_much * (1.0 - lit);
	c = mix(c, back_colour.rgb * (0.30 + 0.70 * lights[one].rgb), behind);
	float r = (m.r - 0.5) * 2.0 - 0.12 * lit;
	c = mix(c, ink_colour.rgb, cut(r + 0.40 * min(fwidth(r), 0.30)));
	c = mix(ink_colour.rgb, c, FRONT_FACING ? 1.0 : 0.0);
	ALBEDO = finish(c);
}
