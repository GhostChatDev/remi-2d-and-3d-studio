shader_type spatial;
// Hair, beard, brows: big shapes, one band of light that jumps from lock to lock, a line where two locks meet.
render_mode unshaded, cull_back;
#include "res://kit/rig/ink/ink.gdshaderinc"
uniform vec4 light_colour : source_color = vec4(0.20, 0.17, 0.25, 1.0);
uniform vec4 shade_colour : source_color = vec4(0.09, 0.07, 0.12, 1.0);
uniform vec4 shine_colour : source_color = vec4(0.55, 0.66, 0.85, 1.0);
uniform vec2 band = vec2(0.36, 0.07);       // where along a lock, how wide
uniform float jump = 0.16;
uniform float crease = 0.0028;              // metres: half the line between two locks
uniform float teeth = 0.0;
uniform float soften = 0.0;                  // light hair: far off its inner lines are shade, not ink
varying vec2 way_;
varying float own_;
varying vec2 other;             // the lock next to it: where along it, its number
varying float metres;          // > 0: the locks are counted, this is how wide one is

void vertex() {
	at_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	n_world = normalize(mat3(MODEL_MATRIX) * NORMAL);
	way_ = UV2;
	own_ = COLOR.b;
	metres = COLOR.r < 0.5 ? UV.x : 0.0;
	other = vec2(UV.x, COLOR.a);
}

void fragment() {
	vec2 way = way_;
	float own = own_;
	if (metres > 0.0) {
		float k = way.y;
		own = fract(floor(k) * 0.381966);
		way.y = (0.5 - abs(fract(k) - 0.5)) * metres;
	} else if (way.y < 0.0) {              // over the seam: here the other lock lies on top
		way = vec2(other.x, -way.y);
		own = other.y;
	}
	vec3 n = normalize(n_world);
	vec3 v = normalize(CAMERA_POSITION_WORLD - at_world);
	float raw = dot(n, key);
	float shadow = thrown(at_world + n * 0.004, key);
	float lit = min(turn(raw - turn_at), cut(shadow));
	vec3 c = mix(shade_colour.rgb, light_colour.rgb, lit);
	float saw = (abs(fract(way.y * 160.0 + own * 7.0) - 0.5) - 0.25) * 0.10 * teeth;
	float lens = mix(1.0, smoothstep(0.002, 0.016, way.y), 1.0 - teeth);         // without teeth the light is a lens in the middle of each lock
	float where = way.x + (own - 0.5) * jump + saw;
	float b = min(cut(band.y * lens - abs(where - band.x)), turn(dot(n, normalize(key + v * 0.9)) - 0.62)) * cut(shadow);
	c = mix(c, shine_colour.rgb, b);
	c = mix(c, ink_colour.rgb, turn(black_at - raw + spikes(way.x, 9.0) * 0.3) * black_much);
	float edge = 1.0 - clamp(dot(n, v), 0.0, 1.0);
	float behind = turn(edge + dot(n, back_key) * 0.55 - 1.10) * back_much * (1.0 - lit);
	c = mix(c, mix(back_colour.rgb, shine_colour.rgb, 0.65) * 0.85, behind);
	float away = smoothstep(0.0012, 0.0036, fwidth(at_world.y) + fwidth(at_world.x));
	vec3 inner = mix(ink_colour.rgb, mix(shade_colour.rgb, ink_colour.rgb, 0.25 * (1.0 - lit)), away * soften);
	c = mix(c, inner, pen(crease * mix(1.1, 0.45, lit) * (1.0 + 0.5 * away * soften), way.y));
	ALBEDO = finish(c);
}
