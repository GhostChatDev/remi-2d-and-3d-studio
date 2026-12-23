shader_type spatial;
// Skin as a drawing: light, shade, ink. The picture: red line, green threshold, blue black sign.
render_mode unshaded, cull_back;
#include "res://kit/rig/ink/ink.gdshaderinc"

uniform sampler2D paper : filter_linear_mipmap_anisotropic;
uniform sampler2D face : filter_linear_mipmap_anisotropic, repeat_disable;       // red line, green shadow, blue red of the lips, alpha black
uniform float mood = 0.0;                    // 0 calm, 1 grit, 2 pain, 3 shout: four drawings on one sheet
uniform vec4 mouth_colour : source_color = vec4(0.20, 0.04, 0.09, 1.0);
uniform float face_on = 0.0;
uniform vec4 light_colour : source_color = vec4(0.95, 0.74, 0.60, 1.0);
uniform vec4 shade_colour : source_color = vec4(0.62, 0.36, 0.36, 1.0);
uniform vec4 high_colour : source_color = vec4(1.0, 0.90, 0.78, 1.0);
uniform vec4 lip_colour : source_color = vec4(0.70, 0.36, 0.33, 1.0);
uniform vec4 sign_colour : source_color = vec4(0.07, 0.07, 0.11, 1.0);
uniform float sign_lit = 1.5;                // how much brighter a sign is in the light
uniform vec2 shut = vec2(0.0);                // how far each eye is closed (his left, his right): a lid that comes down draws its line longer, not thicker
varying float s_along;
varying float is_face;
varying float in_front;

void vertex() {
	at_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	n_world = normalize(mat3(MODEL_MATRIX) * NORMAL);
	s_along = UV2.x;
	is_face = COLOR.b;
	in_front = COLOR.a;
	vec4 eye = VIEW_MATRIX * vec4(at_world, 1.0);
	if (COLOR.b > 0.4 && COLOR.b < 0.8) {
		eye.xyz += normalize(eye.xyz) * 0.050;                   // the inside of the mouth stands behind the teeth
	}
	POSITION = PROJECTION_MATRIX * eye;
}

void fragment() {
	vec3 n = normalize(n_world);
	vec3 v = normalize(CAMERA_POSITION_WORLD - at_world);
	vec4 m = texture(paper, UV);
	float off = m.g * 2.0 - 1.0;
	float line = (m.r - 0.5) * 2.0;
	vec4 f = vec4(0.0, 0.5, 0.0, 0.0);
	float lid_zone = 0.0;                                      // a lid that has come down: its normals of the rest pose tell nothing
	if (is_face > 0.8 && face_on > 0.5) {
		vec2 q = clamp(vec2(UV2.x / 2.0 + 0.5, (8.1 - UV2.y) / 2.1), 0.004, 0.996);
		f = textureGrad(face, (q + vec2(mod(mood, 2.0), floor(mood / 2.0))) * 0.5, dFdx(q) * 0.5, dFdy(q) * 0.5);
		f = mix(vec4(0.0, 0.5, 0.0, 0.0), f, step(0.5, in_front));
		// small pictures: the eyes are what must stay, their lids grow with the pen
		float away = smoothstep(0.0010, 0.0045, fwidth(UV2.y) * 0.1);
		float lids = smoothstep(7.26, 7.30, UV2.y) * smoothstep(7.42, 7.38, UV2.y) * smoothstep(0.14, 0.18, abs(UV2.x)) * smoothstep(0.62, 0.52, abs(UV2.x));
		lid_zone = step(length((vec2(abs(UV2.x), UV2.y) - vec2(0.35, 7.315)) / vec2(0.21, 0.085)), 1.0);
		float down = UV2.x > 0.0 ? shut.x : shut.y;
		float own_zone = lid_zone;
		float own = (f.r - 0.5) * 2.0 + 0.10 * away * lids * (1.0 - down) - 0.06 * away * (1.0 - lids);
		line = max(line, own - own_zone * down * (abs(mood - 2.0) < 0.5 ? 0.075 : 0.215));
		lid_zone *= smoothstep(0.25, 0.5, down);
		off += (f.g - 0.5) * 2.0;
	}
	float raw = dot(n, key);
	float tone = raw + off * 0.62 - turn_at;
	float shadow = thrown(at_world + n * 0.004, key);
	float feather = spikes(s_along, 34.0) * step(is_face, 0.4);
	float lit = min(turn(tone), cut(shadow));
	float inked = turn(black_at - raw - off * 0.45 + feather * 0.26) * black_much * (1.0 - lid_zone);       // a lid is folded away in the rest pose: its normals tell nothing
	// ink also gathers where a thrown shadow meets a surface that turns away
	inked = max(inked, turn(mix(0.14, -0.16, is_face) - raw - off * 0.4 + feather * 0.20) * cut(-shadow) * black_much * (1.0 - lid_zone));
	vec3 c = mix(shade_colour.rgb, light_colour.rgb, lit);
	c = mix(c, high_colour.rgb, mix(turn(raw + off * 0.35 - 0.90), turn(dot(n, normalize(key + v)) + min(off, 0.0) - 0.965), step(0.4, is_face)) * lit * (1.0 - step(0.4, is_face) * step(is_face, 0.8)));
	float sign_ = cut(m.b - 0.5);
	c = mix(c, sign_colour.rgb * mix(0.70, mix(sign_lit, 1.0, step(0.4, is_face)), lit), sign_);
	c = mix(c, lip_colour.rgb * mix(0.72, 1.0, lit), cut(f.b - 0.5) * is_face);
	c = mix(c, ink_colour.rgb, inked);
	// the light behind: one hard band along the dark side
	float edge = 1.0 - clamp(dot(n, v), 0.0, 1.0);
	float behind = turn(edge * 1.0 + dot(n, back_key) * 0.55 - 0.98) * back_much * (1.0 - lit);
	c = mix(c, back_colour.rgb * (0.35 + 0.65 * light_colour.rgb), behind);
	// lines grow thin where the light falls and go under in ink
	float thin = mix(0.0, 0.10, lit * smoothstep(0.0, 0.7, raw));
	c = mix(c, ink_colour.rgb, cut(line - thin + 0.20 * min(fwidth(line), 0.30)));
	c = mix(c, ink_colour.rgb, cut(f.a - 0.5) * is_face);
	if (is_face > 0.4 && is_face < 0.8) {
		c = mix(mouth_colour.rgb, mouth_colour.rgb * 0.35, cut(0.2 - raw));
	}
	ALBEDO = finish(c);
}
