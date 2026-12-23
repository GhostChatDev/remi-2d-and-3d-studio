// Cloth, leather, metal and bandage: up to sixteen kinds on one person, each with a colour, a weave and a shine. Light as in flesh_common.
#include "res://kit/rig/flesh/flesh_common.gdshaderinc"

uniform vec4 colours[16] : source_color;
uniform vec4 kinds[16];                    // weave (0 plain, 1 cloth, 2 knit, 3 leather, 4 metal, 5 bandage, 6 printed), threads for a metre, roughness, sheen
uniform vec4 extras[16];                   // wet 0..1, worn 0..1, how much skin shows through where it is wet, width of a strip of bandage in metres
uniform vec4 under : source_color = vec4(0.62, 0.38, 0.26, 1.0);      // the skin below thin wet cloth
uniform vec4 print_color : source_color = vec4(0.20, 0.10, 0.07, 1.0);

varying float space;
varying vec3 at_rest;
varying vec3 before;
varying vec3 stuff;
varying vec3 soft_n;
varying vec4 k;                           // roughness, base shine, film of water, kind
varying float open;

#ifdef SWING
uniform vec4 legs_a[4];                                  // thighs and shins in the space of the body: place and radius
uniform vec4 legs_b[4];
uniform vec3 swing = vec3(0.0);                          // how far the hem lags, in the space of the body
uniform float time_ = 0.0;
#endif

void vertex() {
#ifdef SWING
	float top = step(0.495, COLOR.b);                       // the sheet that lies over the other
	float low = clamp((COLOR.b - 0.5 * top) / 0.48, 0.0, 1.0);
	VERTEX += swing * low * low + NORMAL * sin(UV.x * 60.0 + time_ * 5.0) * 0.004 * low * length(swing) * 10.0;
	vec3 old = VERTEX;
	for (int turn = 0; turn < 2; turn++) {
		for (int i = 0; i < 4; i++) {
			vec3 a = legs_a[i].xyz;
			vec3 ba = legs_b[i].xyz - a;
			vec3 d = VERTEX - a - ba * clamp(dot(VERTEX - a, ba) / dot(ba, ba), 0.0, 1.0);
			float r = mix(legs_a[i].w, legs_b[i].w, clamp(dot(VERTEX - a, ba) / dot(ba, ba), 0.0, 1.0)) + 0.011 * top;
			float far = length(d);
			float push = max(r - far, 0.0) * smoothstep(0.02, 0.16, low);
			VERTEX += normalize(d + NORMAL * 0.06) * push;
		}
	}
	vec3 moved = VERTEX - old;
	NORMAL = normalize(NORMAL + moved * 3.0);
#endif
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	space = room(w, normalize(mat3(MODEL_MATRIX) * NORMAL));
	at_rest = VERTEX;
}

float folds(vec2 p) {
	p += vec2(grain(p * 0.37 + 5.0), grain(p * 0.31 + 11.0)) * 2.4;
	float a = 1.0 - abs(grain(p) * 2.0 - 1.0);
	return a * a * 0.75 + grain(p * 2.3) * 0.25;
}

// a pattern of our own: teeth, a wave and dots between lines
float printed(vec2 p) {
	float row = floor(p.y);
	vec2 f = vec2(fract(p.x) - 0.5, fract(p.y));
	float kind = mod(row, 3.0);
	float w = 0.06 + fwidth(p.y);
	float line = 1.0 - smoothstep(0.05, 0.05 + w, min(f.y, 1.0 - f.y));
	float teeth = smoothstep(-w, w, abs(f.x) * 1.7 + 0.08 - f.y);
	float wave = 1.0 - smoothstep(0.10, 0.10 + w, abs(f.y - 0.5 - 0.20 * sin(p.x * 6.2832)));
	float dots = 1.0 - smoothstep(0.20, 0.20 + w, length(vec2(f.x, f.y - 0.5)));
	return max(line, kind < 0.5 ? teeth : (kind < 1.5 ? wave : dots));
}

vec3 rough_light(vec3 n, vec3 l, vec3 v) {
	float nl = dot(n, l);
	float d = clamp((nl + 0.06) / 1.06, 0.0, 1.0);
	return stuff * d * (1.0 - 0.85 * (k.w > 3.5 && k.w < 4.5 ? 1.0 : 0.0));
}

vec3 gloss(vec3 n, vec3 l, vec3 v, float sheen) {
	bool steel = k.w > 3.5 && k.w < 4.5;
	vec3 hue = steel ? stuff * 1.7 : vec3(1.0);
	float fuzz = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 3.0) * sheen * clamp(dot(n, l) * 0.6 + 0.4, 0.0, 1.0);
	return hue * ggx(n, v, l, k.x, k.y) + vec3(ggx(n, v, l, 0.22, 0.03)) * k.z + (stuff + 0.04) * fuzz;
}

// COLOR: red = kind (0..15) / 15, green = light that comes in, blue = worn edge, alpha = folds: 0.5 none, to 0 across the limb, to 1 along it
void fragment() {
	int i = int(COLOR.r * 15.0 + 0.5);
	vec4 kind = kinds[i];
	vec4 x = extras[i];
	vec3 c = colours[i].rgb;
	vec3 n = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	vec3 base = n;
	vec2 m = UV * 4.0;                                    // metres
	vec2 q = m * kind.y;
	float size = max(length(dFdx(q)), length(dFdy(q)));
	float near = 1.0 - smoothstep(0.30, 1.0, size);
	vec2 slope = vec2(0.0);
	float weave = 0.0;
	float dent = 1.0;
	float blot = grain(m * 15.0) * 0.6 + grain(m * 52.0) * 0.4;
	float fine = grain(m * 160.0) * 0.6 + grain(m * 410.0) * 0.4;
	if (kind.x > 0.5 && kind.x < 1.5 || kind.x > 5.5) {   // threads over and under
		vec2 f = fract(q) - 0.5;
		float over = step(0.5, fract((floor(q.x) + floor(q.y)) * 0.5));
		slope = mix(vec2(-f.x * 2.0, -f.y * 0.5), vec2(-f.x * 0.5, -f.y * 2.0), over) * near * 0.0011;
		weave = (0.5 - dot(f, f) * 1.6) * near;
	} else if (kind.x > 1.5 && kind.x < 2.5) {            // ribs of a knit
		float f = fract(q.x) - 0.5;
		slope = vec2(-f * 3.0, sin(q.y * 6.283) * 0.4) * near * 0.0012;
		weave = (0.25 - f * f * 2.0) * near;
	} else if (kind.x > 2.5 && kind.x < 3.5) {            // grain of leather: small cells with cracks between them, and long creases
		float g = grain(q);
		slope = vec2(grain(q + vec2(0.4, 0.0)) - g, grain(q + vec2(0.0, 0.4)) - g) * 0.0042 * near;
		vec2 p = m * vec2(38.0, 95.0);
		p += grain(p * 0.4) * 1.5;
		float cr = abs(grain(p) - 0.5);
		float cx = abs(grain(p + vec2(0.15, 0.0)) - 0.5) - cr;
		float cy = abs(grain(p + vec2(0.0, 0.15)) - 0.5) - cr;
		float torn = smoothstep(0.45, 0.75, grain(m * 26.0 + 9.0));
		slope += vec2(cx * 38.0, cy * 95.0) * 0.0008 * torn;
		dent *= mix(1.0, mix(0.80, 1.0, smoothstep(0.0, 0.12, cr)), torn);
		weave = (g - 0.5) * 0.30 * near;
	} else if (kind.x > 4.5 && kind.x < 5.5) {            // strips wound around a limb, each over the one before
		float lap = m.y / x.w + m.x / 0.24 + 0.22 * sin(m.x * 17.0 + 1.0) + 0.10 * grain(m * 9.0);
		float f = fract(lap);
		float number = floor(lap);
		slope = vec2(0.0, -1.0) * smoothstep(0.16, 0.0, f) * 0.35 + vec2(0.0, 0.12);
		vec2 t = m * 700.0;
		vec2 h = abs(fract(t) - 0.5);
		float open_ = near * 0.0 + (1.0 - smoothstep(0.35, 1.0, max(length(dFdx(t)), length(dFdy(t)))));
		weave = (0.5 - max(h.x, h.y) * 1.6) * open_;
		dent *= mix(0.42, 1.0, smoothstep(0.0, 0.13, f + (fine - 0.5) * 0.10)) * (0.86 + 0.14 * hash(vec2(number, 3.0)));
		float pull = grain(vec2(m.x * 60.0 + number * 7.0, lap * 6.0));
		slope += vec2((pull - 0.5) * 0.35, 0.0);
		c *= 0.86 + 0.28 * pull;
		c = mix(c, vec3(0.30, 0.17, 0.10), 0.35 * smoothstep(0.58, 0.8, blot));
	}
	n = bumped(n, VERTEX, m, slope);
	float much = abs(COLOR.a - 0.5) * 2.0;
	vec2 f0 = COLOR.a > 0.5 ? vec2(46.0, 5.0) : vec2(13.0, 38.0);
	vec2 at = m * f0;
	float here = folds(at);
	vec2 hill = vec2(folds(at + vec2(0.12, 0.0)) - here, folds(at + vec2(0.0, 0.12)) - here) / 0.12 * f0;
	n = bumped(n, VERTEX, m, hill * 0.0060 * much);
	open = COLOR.g * mix(1.0, 0.62 + 0.55 * here, much * 0.7) * mix(1.0, space, 0.9);
	if (kind.x > 5.5) {
		c = mix(c, print_color.rgb, printed(vec2(m.x * 24.0, m.y * 56.0)) * 0.85 * (0.75 + 0.4 * fine));
	}
	c *= (1.0 + weave * 0.35) * mix(0.84, 1.12, blot) * mix(0.93, 1.05, fine);
#ifdef SWING
	float edge = 0.0;
#else
	float edge = COLOR.b;
#endif
	float worn = edge * x.y * (0.35 + 0.9 * fine) + x.y * 0.35 * smoothstep(0.62, 0.85, blot * 0.6 + fine * 0.4);
	bool steel = kind.x > 3.5 && kind.x < 4.5;
	c = mix(c, steel ? c * 1.5 + 0.10 : c * 1.7 + vec3(0.050, 0.038, 0.026), clamp(worn, 0.0, 1.0));
	if (steel) { c *= mix(1.0, 0.45, smoothstep(0.50, 0.75, blot) * 0.8); }
	// wet cloth: dark, close to the skin, with a film that shines
	float soak = x.x * smoothstep(0.30, 0.62, grain(at_rest.xy * 9.0 + 3.0) * 0.55 + grain(at_rest.xy * 23.0) * 0.25 + 0.30 * x.x);
	c *= 1.0 - 0.42 * soak;
	c = mix(c, under.rgb * 0.75, x.z * soak);
	mat3 world = mat3(INV_VIEW_MATRIX);
	vec3 nw = world * n;
	vec3 v = world * normalize(VIEW);
	float up = clamp((world * base).y * 0.5 + 0.5, 0.0, 1.0);
	float dirt = dust * smoothstep(0.25, 0.7, blot * 0.8 + up * 0.25);
	c = mix(c, dust_color.rgb, dirt * 0.55) * mix(vec3(1.0), tint.rgb, 0.6);
	open *= dent;
	stuff = c;
	soft_n = nw;
	k = vec4(clamp(kind.z + (blot - 0.5) * 0.12 + (steel ? (fine - 0.5) * 0.25 : 0.0) + worn * 0.1, 0.16, 1.0), steel ? 0.62 : 0.045, soak * 0.55, kind.x);
	vec3 light = mix(floor_color, sky_color, smoothstep(-0.7, 0.9, nw.y)) * open;
	vec3 a = normalize(rim_a_way);
	vec3 b = normalize(rim_b_way);
	float nv = clamp(dot(nw, v), 0.0, 1.0);
	vec3 r = reflect(-v, nw);
	vec3 see = seen(r, k.x) * (steel ? c * 2.4 : vec3((0.035 + 0.35 * pow(1.0 - nv, 5.0)) * (1.0 - k.x * 0.8))) + seen(r, 0.15) * k.z * (0.03 + 0.4 * pow(1.0 - nv, 5.0));
	before = c * light * (steel ? 0.3 : 1.0) + see * open;
	before += (rough_light(nw, a, v) + gloss(nw, a, v, kind.w)) * rim_a_color * open + (rough_light(nw, b, v) + gloss(nw, b, v, kind.w)) * rim_b_color * open;
	before = mix(before, flash_color.rgb * 2.0, flash);
	ALBEDO = vec3(0.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	NORMAL = n;
	EMISSION = film(before);
}

void light() {
	mat3 world = mat3(INV_VIEW_MATRIX);
	vec3 l = world * LIGHT;
	vec3 v = world * VIEW;
	vec3 add = (rough_light(soft_n, l, v) + gloss(soft_n, l, v, 0.12)) * ATTENUATION * mix(0.40, 1.0, open);
	SPECULAR_LIGHT += missing(before + add * key_color * (1.0 - flash), before);
}
