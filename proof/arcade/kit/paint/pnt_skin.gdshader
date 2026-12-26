shader_type spatial;
render_mode unshaded, cull_back, fog_disabled, shadows_disabled;
// The paint of a figure in the light of the place: a warm side, a cool side, a rim. The edges between them break on the strokes of the brush.

uniform sampler2D paint : filter_linear_mipmap, repeat_disable;
uniform vec3 key_way = vec3(0.45, 0.66, 0.78);
uniform vec3 key_colour = vec3(1.0, 0.95, 0.86);
uniform vec3 shade_colour = vec3(0.62, 0.60, 0.86);
uniform vec3 rim_way = vec3(-0.75, 0.45, 0.1);
uniform vec3 rim_colour = vec3(0.62, 0.86, 1.0);
uniform float rim_power = 0.16;              // a breath of it on what is round; the clear rim along the outline is laid on in pnt_show
uniform float open_face = 0.0;               // faces are kept out of the shade, so that they can be read
uniform float under = 0.125;                 // body heights
uniform float floor_y = -9.0;                // the floor under him, body heights: no cloth is drawn below it (PntSolve.floor_at)
uniform float shine = 1.0;                   // how much what glows glows

// A face that is seen small is drawn, not only painted: larger, darker, with few lines. Places in body heights, as the head stands at rest.
uniform float small = 0.0;                   // 0: only the painted face, 1: the drawn one lies over it
uniform mat4 head_back = mat4(1.0);          // from where the head is to where it was at rest
uniform vec3 eye_at = vec3(0.022, 0.919, 0.066);
uniform float big = 1.0;                      // eyes so many times larger than usual: then it is a young, drawn face, with blush, hardly a nose and a small mouth
uniform vec3 mouth_at = vec3(0.016, 0.873, 0.091);         // half its width, its height, how far in front
uniform vec3 iris = vec3(0.25, 0.49, 0.45);
uniform vec3 lips = vec3(0.64, 0.34, 0.29);
uniform vec3 hair = vec3(0.29, 0.16, 0.13);
uniform vec3 skin = vec3(0.77, 0.54, 0.38);
uniform vec4 lid = vec4(1.0, 1.0, 0.0, 0.0);                // how far the near and the far eye are open; where they look
uniform vec3 brow = vec3(0.0);                              // up; the inner ends up; thicker
uniform vec4 mouth = vec4(0.0);                             // ends up; open; wide; teeth
uniform float px = 0.004;                                   // one px of the picture, in body heights

varying vec3 at;
varying float wood;                          // 1: the shade on it stays warm, a violet oar is no wood

void vertex() {
	at = VERTEX;
	wood = step(UV2.y, -0.5);
	float low = floor_y + 0.55 * max(VERTEX.z, 0.0) / 2.8;
	VERTEX.y = mix(VERTEX.y, max(VERTEX.y, low + 0.004), step(0.3, UV2.y));
	// a leg stays under its cloth: it goes a little further from the eye, which changes nothing but what hides what
	vec3 eye = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	VERTEX += normalize(VERTEX - eye) * UV2.x * under;
}

vec3 shadow(vec3 c) {
	vec3 cool = c * shade_colour * 0.80 + vec3(0.012, 0.008, 0.035);
	return mix(cool, c * vec3(0.60, 0.50, 0.49) + vec3(0.010, 0.007, 0.014), wood * 0.8);
}

const vec3 INK = vec3(0.13, 0.06, 0.07);

float inside(float d) {                      // d: how far inside a shape, in body heights
	return clamp(d / px + 0.5, 0.0, 1.0);
}

vec3 drawn_face(vec3 c, float l, vec3 bare) {
	vec3 q = (head_back * vec4(at, 1.0)).xyz;
	if (q.z < eye_at.z - 0.035) {
		return c;
	}
	float s = sign(q.x);
	float k = small;
	float doll = step(1.05, big);
	vec2 z = vec2(abs(q.x) - eye_at.x, (q.y - eye_at.y) / mix(1.0, 1.22, doll)) / big;       // from the middle of an eye, in the measure of a usual one
	if (doll > 0.5) {
		float face_ = smoothstep(1.0, 0.80, length((q.xy - vec2(0.0, mix(eye_at.y, mouth_at.y, 0.45))) / vec2(eye_at.x * 2.5, (eye_at.y - mouth_at.y) * 1.55)));
		c = mix(c, bare * mix(0.90, 1.0, smoothstep(-0.5, 0.2, l)), face_ * k * 0.80);
		vec2 rosy = vec2(abs(q.x) - eye_at.x * 1.22, q.y - mix(eye_at.y, mouth_at.y, 0.62)) / vec2(0.0165, 0.0085);
		c = mix(c, bare * vec3(1.0, 0.70, 0.66), smoothstep(1.15, 0.25, length(rosy)) * 0.85 * k);
	}
	float light = mix(0.80, 1.0, smoothstep(-0.2, 0.3, l));
	// the painted brows and lips go, or there would be two of each
	float away = smoothstep(1.0, 0.75, length((q.xy - vec2(0.0, mouth_at.y + max(mouth.x, 0.0) * 0.7)) / vec2(mouth_at.x * 1.65, 0.0180)));
	away = max(away, smoothstep(1.0, 0.8, length(vec2((z.x - eye_at.x * 0.05) / 0.0235, (z.y - 0.0205) / 0.0105))));
	c = mix(c, bare, away * k * 0.92);
	// eye: one almond of white, a large iris, one thick lid
	vec2 e = vec2(z.x / 0.0150, z.y);
	float open = s < 0.0 ? lid.x : lid.y;
	float bow = 1.0 - e.x * e.x * mix(0.85, 1.1, step(0.0, e.x));
	float upper = 0.0088 * bow * open - 0.0030 * (1.0 - open) + 0.0014 * e.x;
	float lower = -0.0056 * bow * mix(0.55, 1.0, open);
	if (doll > 0.5) {                        // round and wide awake, the outer end a little lower: a friendly look
		bow = 1.0 - pow(abs(e.x), 2.8);
		upper = 0.0102 * bow * open - 0.0030 * (1.0 - open) - 0.0008 * e.x;
		lower = -0.0066 * bow * mix(0.55, 1.0, open) * mix(1.0, 0.66, smoothstep(0.002, 0.006, mouth.x));       // a smile lifts the cheeks, and they the lower lid
		upper -= brow.y * 0.62 * e.x * step(0.3, open);                                                             // angry: the inner corner sinks; sad: the outer one
	}
	// the painted eye under the drawn one goes, or a second iris would look out beside it when the lids sink
	c = mix(c, bare * light, smoothstep(1.0, 0.82, length(vec2(e.x / 1.16, (e.y - 0.0008) / 0.0122))) * smoothstep(1.05, 0.72, open) * k);
	if (abs(e.x) < 1.35) {
		float in_eye = inside(min(upper - e.y, e.y - lower)) * step(0.0, bow) * smoothstep(0.05, 0.15, open);
		c = mix(c, vec3(0.97, 0.93, 0.87) * light, in_eye * k);
		vec2 i = vec2(s * z.x - lid.z * 0.0042, e.y - 0.0010 - lid.w * 0.0018);
		float r = length(i * vec2(1.0, 0.92));
		vec3 ball = mix(iris * 0.55, iris * 1.25, smoothstep(0.004, -0.005, i.y));
		ball = mix(ball, INK * 0.6, inside(0.0036 - r));
		ball = mix(ball, iris * 1.7 + 0.12, doll * smoothstep(-0.0010, -0.0065, i.y) * 0.8);
		c = mix(c, ball * light, in_eye * inside(mix(0.0076, 0.0084, doll) - r) * k);
		c = mix(c, vec3(1.0, 0.99, 0.95), in_eye * inside(0.0025 - length(i - vec2(0.0032, 0.0034))) * k);
		c = mix(c, vec3(1.0, 0.99, 0.95), doll * in_eye * inside(0.0014 - length(i - vec2(-0.0030, -0.0030))) * k * 0.9);
		// near tears: it swims along the lower lid
		c = mix(c, vec3(0.96, 1.0, 1.0), doll * smoothstep(0.003, 0.0045, brow.y) * in_eye * inside(0.0012 - abs(e.y - lower - 0.0016)) * smoothstep(0.75, 0.35, abs(e.x + 0.1)) * k * 0.9);
		// the lid: thick over the outer half, with one lash
		float thick = mix(0.0022, 0.0040, smoothstep(-0.9, 0.8, e.x)) * mix(1.0, 1.05 + 0.45 * e.x, doll);
		float line = inside(thick * 0.5 + 0.0004 - abs(e.y - upper - thick * 0.3)) * smoothstep(mix(1.30, e.x > 0.0 ? 1.16 : 0.98, doll), mix(1.10, 0.90, doll), abs(e.x));
		c = mix(c, INK, line * k);
		c = mix(c, c * vec3(0.62, 0.45, 0.45), inside(0.0009 - abs(e.y - lower + 0.0006)) * smoothstep(1.0, 0.7, abs(e.x)) * 0.7 * k * open);
	}
	// brow: one stroke that gets thinner outwards
	vec2 b = vec2((z.x - eye_at.x * 0.02) / 0.0185, z.y - mix(0.0205, 0.0172, doll) - brow.x * mix(1.0, 0.62, doll));
	float arch = 0.0040 * (1.0 - b.x * b.x) - mix(0.0022, 0.0034, doll) * b.x - brow.y * mix(1.0, 0.85, doll) * (b.x - 0.2) + doll * 0.0026;
	float fat = mix(0.0034, 0.0014, smoothstep(-0.6, 1.0, b.x)) * (1.0 + brow.z) * mix(1.0, 0.62, doll);
	c = mix(c, hair * 0.62 + INK * 0.25, inside(fat - abs(b.y - arch)) * smoothstep(1.02, 0.92, abs(b.x)) * k * mix(0.95, 0.88, doll));
	// under the nose, and its shaded side
	c = mix(c, c * vec3(0.66, 0.46, 0.44), (1.0 - doll) * inside(0.0013 - abs(q.y - mix(eye_at.y, mouth_at.y, 0.70) - 14.0 * q.x * q.x)) * smoothstep(0.0095, 0.0050, abs(q.x)) * k * 0.6);
	// a young nose: one small soft shadow under its tip, a little light on it, and its side towards the shade
	vec2 tip = q.xy - vec2(0.0, mix(eye_at.y, mouth_at.y, 0.56));
	c = mix(c, bare, doll * k * smoothstep(1.0, 0.7, length(tip / vec2(0.0130, 0.0125))));
	c = mix(c, bare * vec3(0.93, 0.76, 0.72), doll * k * 0.55 * smoothstep(1.0, 0.0, length((tip + vec2(0.0, 0.0012)) / vec2(0.0072, 0.0056))));
	c = mix(c, bare * vec3(0.72, 0.44, 0.42), doll * k * 0.95 * inside(0.0009 - abs(tip.y + 0.0040 - 30.0 * tip.x * tip.x)) * smoothstep(0.0052, 0.0026, abs(tip.x)));
	c = mix(c, vec3(1.0, 0.98, 0.95), doll * k * 0.75 * smoothstep(1.0, 0.3, length((tip - vec2(0.0004, 0.0012)) / vec2(0.0022, 0.0018))));
	// mouth
	float laughs = doll * smoothstep(0.003, 0.0055, mouth.x) * step(0.002, mouth.y);
	float w = mouth_at.x * mix(1.05, 0.62 + 0.20 * laughs, doll) * (1.0 + mouth.z);
	vec2 m = vec2(q.x / w, q.y - mouth_at.y);
	float curve = (mouth.x + doll * 0.0052 * smoothstep(-0.0030, -0.0005, mouth.x)) * (m.x * m.x - 0.45);
	float round_ = sqrt(max(1.0 - m.x * m.x, 0.0));
	float top = mix(curve + mouth.y * 0.32 * round_, curve * 0.45, laughs);                  // a young laugh: nearly straight above, a deep bow below
	float low = mix(curve - mouth.y * 0.68 * round_, curve * 0.45 - (mouth.y * 0.95 + 0.0030) * pow(round_, 1.25), laughs);
	float seen = step(abs(m.x), 1.0) * k;
	float lip = inside(min(top + 0.0042 * mix(1.0, 0.25, doll) * round_ - m.y, m.y - low + 0.0062 * mix(1.0, 0.45, doll) * round_)) * seen;
	c = mix(c, lips * light, lip * 0.85);
	c = mix(c, vec3(0.27, 0.08, 0.10), inside(min(top - m.y, m.y - low)) * seen * step(0.002, mouth.y));
	c = mix(c, vec3(0.93, 0.48, 0.46) * light, doll * inside(min(0.0052 * (1.0 - m.x * m.x * 2.2) - (m.y - low), m.y - low - 0.0006)) * inside(top - m.y) * seen * step(0.004, mouth.y) * 0.9);       // her tongue
	c = mix(c, vec3(0.97, 0.94, 0.90) * light, inside(min(top - m.y, m.y - mix(top - mix(0.0040, 0.0017 * round_, doll), low, mouth.w))) * seen * step(0.004, mouth.y) * mix(1.0, laughs, doll));
	float slit = inside(0.0013 - abs(m.y - curve)) * smoothstep(1.12, 0.96, abs(m.x)) * step(mouth.y, 0.004);
	c = mix(c, INK * 1.6, slit * k);
	return c;
}

void fragment() {
	vec4 p = texture(paint, UV);
	vec3 n = normalize(NORMAL);
	float h = p.a - 0.5;
	float l = dot(n, normalize(key_way)) + open_face;
	vec3 lit = p.rgb * key_colour * 1.06;
	vec3 c = mix(shadow(p.rgb), lit, smoothstep(-0.16, 0.16, l - 0.10 + h * 0.55 - (1.0 - COLOR.g) * 0.30 * (1.0 - open_face * 2.0)));
	c = mix(c, 1.0 - (1.0 - lit) * (1.0 - lit * 0.42), smoothstep(0.62, 0.86, l + h * 0.7) * 0.55);
	// what lies far behind him is a little darker and cooler
	float far = smoothstep(-0.03, -0.20, at.z);
	c = mix(c, shadow(c) * 1.12, far * 0.42);
	// gloss: one clear stroke
	vec3 half_way = normalize(normalize(key_way) + vec3(0.0, 0.0, 1.0));
	float g = pow(max(dot(n, half_way), 0.0), mix(10.0, 46.0, COLOR.b));
	c += (key_colour * 0.55 + 0.25) * smoothstep(0.42, 0.62, g + h * 0.35) * COLOR.b * COLOR.b * 0.62 * mix(vec3(1.0), p.rgb * 1.7, 0.45);
	// the cool rim
	vec3 r = normalize(rim_way);
	float edge = (1.0 - abs(n.z)) * smoothstep(0.05, 0.55, dot(n, r));
	c = mix(c, rim_colour, smoothstep(0.50, 0.70, edge + h * 0.30) * smoothstep(0.35, 0.85, COLOR.g) * rim_power * (1.0 - far * 0.6));
	c = mix(c, p.rgb * (1.0 + 0.35 * shine) + 0.12 * shine, COLOR.a);
	if (small > 0.0) {
		c = drawn_face(c, l, mix(shadow(skin), skin * key_colour * 1.06, smoothstep(-0.16, 0.16, l - 0.10 + h * 0.55)));
	}
	c = clamp(c, 0.0, 1.0);
	ALBEDO = c;
}
