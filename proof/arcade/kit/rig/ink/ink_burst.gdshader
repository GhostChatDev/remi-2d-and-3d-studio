shader_type spatial;
// The star of a blow, drawn four times: a spark, the star, the star torn open, its last splinters. Turned to the eye; it stands where the blow lands, so glove and head cover its middle.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float age = 1.0;                 // 0, 1, 2, 3
uniform float seed = 1.0;
uniform vec2 way = vec2(1.0, 0.2);       // where the blow goes, in the picture
uniform vec4 heart : source_color = vec4(1.0, 0.98, 0.90, 1.0);
uniform vec4 rim : source_color = vec4(1.0, 0.76, 0.24, 1.0);
uniform vec4 ink : source_color = vec4(0.055, 0.035, 0.075, 1.0);

float hash1(float p) {
	return fract(sin(p * 127.1 + seed * 3.7) * 43758.5453);
}
float cut(float v) {
	return clamp(v / clamp(fwidth(v), 1e-5, 0.30) + 0.5, 0.0, 1.0);
}
// How long a ray is in this direction.
float ray(float a, float many, float least, float most) {
	float x = a / 6.28318 * many;
	float i = floor(x);
	float f = abs(fract(x) - 0.5) * 2.0;
	i = mod(i, many);
	float long_ = mix(least + 0.12, most, hash1(i + 1.0));
	vec2 d = vec2(cos((i + 0.5) / many * 6.28318), sin((i + 0.5) / many * 6.28318));
	long_ *= 1.0 + 0.45 * max(dot(d, normalize(way)), 0.0);
	return mix(long_, least, pow(f, 0.62));
}

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

// Pen strokes that fly out from the middle.
float strokes(float r, float a, float many, float from, float to, float thick, float px) {
	float x = a / 6.28318 * many;
	float i = mod(floor(x), many);
	float f = (fract(x) - 0.5) / many * 6.28318 * r;                 // across, in the measure of the picture
	float r0 = mix(from, from + 0.16, hash1(i + 40.0));
	float r1 = mix(r0 + 0.10, to, hash1(i + 60.0));
	float t = clamp((r - r0) / (r1 - r0), 0.0, 1.0);
	float w = thick * (1.0 - t) * step(0.38, hash1(i + 80.0));
	return min((w > 0.0 ? max(w, px * 0.75) : -1.0) - abs(f), min(r - r0, r1 - r));
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);
	float r = length(p);
	float a = atan(p.y, p.x) + 3.14159;
	float big = age < 0.5 ? 0.34 : (age < 1.5 ? 0.60 : 0.74);
	float many = 13.0;
	vec2 slip = vec2(0.012, -0.014);                                 // the line is thick on one side, as from a brush
	float rs = length(p - slip);
	float as = atan(p.y - slip.y, p.x - slip.x) + 3.14159;
	float star = ray(a, many, 0.42 * big, big) - r;
	float under = ray(as, many, 0.42 * big, big) - rs + 0.018;
	float inner = ray(a, many, 0.30 * big, big * 0.80) - r;
	vec3 c = ink.rgb;
	float shape = max(cut(star + 0.010), cut(under));
	c = mix(c, rim.rgb, cut(star));
	c = mix(c, heart.rgb, cut(inner));
	if (age > 1.5) {                              // it opens: only the ends are left
		float hole = ray(a + 0.13, 11.0, age < 2.5 ? 0.30 : 0.50, age < 2.5 ? 0.52 : 0.70) - r;
		shape *= 1.0 - cut(hole);
		c = mix(c, ink.rgb, cut(hole + 0.028));
	}
	float px = fwidth(p.x);
	float pen = clamp(strokes(r, a, 46.0, age < 1.5 ? 0.50 : 0.66, age < 0.5 ? 0.66 : 0.98, 0.0135, px) / px + 0.5, 0.0, 1.0);
	c = mix(ink.rgb, c, shape);
	ALBEDO = c;
	ALPHA = max(shape, pen);
}
