shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://kit/rig/ink/ink.gdshaderinc"
#include "res://kit/rig/ink/ink_skirt.gdshaderinc"
uniform vec4 lights[12] : source_color;
uniform vec4 shades[12] : source_color;
varying flat int one;
varying flat int two;
varying float ang;
varying float down_;
varying float inward;

void vertex() {
	vec3 p;
	vec3 n;
	hang_all(UV2.x, UV.y, UV2.y, p, n);
	VERTEX = p;
	at_world = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	n_world = normalize(mat3(MODEL_MATRIX) * n);
	one = int(COLOR.r * 15.0 + 0.5);
	two = int(COLOR.b * 15.0 + 0.5);
	ang = UV2.x;
	down_ = UV.y;
	inward = UV2.y;
	// the band lies over the belly: it is drawn a little nearer to the eye than it is, at the same place of the picture
	vec4 eye = VIEW_MATRIX * vec4(at_world, 1.0);
	eye.xyz -= normalize(eye.xyz) * (band > 0.0 ? 0.045 * smoothstep(1.7, 0.9, UV.y * hang_long / band) : 0.0);
	POSITION = PROJECTION_MATRIX * eye;
}

void fragment() {
	vec3 n = normalize(n_world);
	vec3 v = normalize(CAMERA_POSITION_WORLD - at_world);
	float raw = dot(n, key);
	float shadow = thrown(at_world + n * 0.004, key);
	float valley = 1.0 - pleat(ang);
	float off = -0.30 * smoothstep(0.55, 1.0, valley) * smoothstep(0.15, 0.7, down_);
	float lit = min(turn(raw + off - turn_at), cut(shadow));
	// borders: along the hem, and down the edge where it is wrapped over itself
	float wrap = ang - 0.62 - 0.16 * down_;
	float across = 0.30;                                 // metres of cloth for one unit of angle
	float hem = down_ - 0.915;
	float trim = max(hem * hang_long, 0.024 - abs(wrap) * across);
	// a printed row of big teeth over the hem
	float u = ang * 14.0 / 6.28318;
	float tooth = (1.0 - abs(fract(u) - 0.5) * 2.0) * 0.105;
	float row = min((down_ - (0.875 - tooth)) * hang_long, (0.878 - down_) * hang_long);
	float waist = band - down_ * hang_long;
	float second = max(max(cut(trim) * step(waist, 0.0), cut(row) * step(0.03, abs(wrap) * across)), band > 0.0 ? cut(waist) : 0.0);
	vec3 c = mix(mix(shades[one].rgb, shades[two].rgb, second), mix(lights[one].rgb, lights[two].rgb, second), lit);
	float feather = spikes(at_world.y, 22.0) * (1.0 - second);
	float inked = max(turn(black_at - raw - off * 0.6 + feather * 0.22), turn(0.02 - raw - off + feather * 0.12) * cut(-shadow) * (1.0 - second)) * black_much;
	c = mix(c, ink_colour.rgb, inked);
	float edge = 1.0 - clamp(dot(n, v), 0.0, 1.0);
	float behind = turn(edge + dot(n, back_key) * 0.55 - 0.98) * back_much * (1.0 - lit);
	c = mix(c, back_colour.rgb * (0.30 + 0.70 * lights[one].rgb), behind);
	// lines: in the bottom of each fold, long and short ones; around the borders
	float number = floor(phase_of(ang) / 6.28318);
	float beside = abs(fract(phase_of(ang) / 6.28318) - 0.5) * 6.28318 / 7.0 * 0.27;       // metres to the bottom of the fold
	float from = mix(0.12, 0.55, hash1(number + 9.0));
	float line = pen(0.0062 * smoothstep(from, from + 0.35, down_) * smoothstep(1.05, 0.75, down_), beside);
	line = max(line, pen(0.0026, abs(trim)));
	line = max(line, pen(0.0032, max(1.0 - down_, 0.0) * hang_long));
	line = band > 0.0 ? mix(max(line, pen(0.0036, abs(waist))), max(pen(0.0036, abs(waist)), pen(0.0030, down_ * hang_long)), step(0.0, waist)) : line;
	c = mix(c, ink_colour.rgb, line);
	c = mix(mix(ink_colour.rgb, shades[one].rgb, 0.42 * cut(down_ - 0.62)), c, (FRONT_FACING ? 1.0 : 0.0) * step(inward, 0.45));
	ALBEDO = finish(c);
}
