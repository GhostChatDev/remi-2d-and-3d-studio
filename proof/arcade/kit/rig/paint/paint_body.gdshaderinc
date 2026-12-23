// Skin and clothes painted by hand. The light is laid on in the strokes of the picture: where light ends, the border runs along the strokes.
// Base pass: the picture in its own shade colour. The key light comes on top in its own pass, so a shadow keeps the colour of the base.
#include "res://kit/rig/paint/paint_light.gdshaderinc"
uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D touch : filter_linear_mipmap, repeat_disable;      // r stroke, g open to light, b gloss
uniform sampler2D slope : filter_linear_mipmap, repeat_disable;      // rise per metre along u and v
uniform float flesh = 1.0;
uniform vec4 flash_color : source_color = vec4(1.0, 0.95, 0.85, 1.0);
uniform float flash = 0.0;
uniform float sweat = 0.0;
uniform float bruise = 0.0;
varying float inner;

#ifdef LOOSE
uniform vec4 leg[12];                  // six places a leg, w: how thick it is there
uniform mat3 hip_turn = mat3(1.0);
uniform float legs = 0.0;
const float TURN = 6.2831853;

// The chains of paint_sway.gd hang outside of the legs already; here the cloth between two chains is lifted off the skin, point by point.
void aside(inout vec3 p, inout vec3 n, vec3 out_, float more) {
	vec3 was = p;
	for (int i = 0; i < 11; i++) {
		if (i % 3 == 2) { continue; }
		vec3 ab = leg[i + 1].xyz - leg[i].xyz;
		float size = length(ab);
		vec3 axis = ab / size;
		vec3 q = p - leg[i].xyz;
		float s = dot(q, axis);
		float t = clamp(s / size, 0.0, 1.0);
		float beyond = abs(s - t * size);
		q -= axis * s;
		float r = mix(leg[i].w, leg[i + 1].w, t) + more;
		// what is in the leg goes out of it to the side the cloth hangs on; on a thigh that is lifted, upwards
		vec3 way = normalize(out_ - axis * dot(out_, axis) + (vec3(0.0, 1.0, 0.0) - axis * axis.y) * 1.2 * smoothstep(0.35, 0.95, dot(out_, axis)) + vec3(0.0, 0.0001, 0.0));
		float d = length(q);
		float full = r * sqrt(max(0.0, 1.0 - beyond * beyond / (r * r)));      // the end of a leg part is round
		if (d < full) { q = normalize(q + way * (full - d) * 1.5) * full; }
		p = leg[i].xyz + axis * s + q;
	}
	vec3 way = p - was;
	float much = length(way);
	if (much > 0.002) { n = normalize(mix(n, way / much * sign(dot(way, n) + 0.00001), smoothstep(0.0, 0.06, much) * 0.6)); }
}
#endif

void vertex() {
	inner = COLOR.g * (1.0 - flesh);
#ifdef LOOSE
	if (COLOR.r * legs > 0.5) {
		float a = COLOR.b * TURN;
		aside(VERTEX, NORMAL, hip_turn * vec3(sin(a), 0.0, -cos(a)), 0.008 + 0.020 * COLOR.a - 0.006 * COLOR.g);
	}
#endif
}

vec3 raised(vec3 at, vec3 n, vec2 uv, vec2 rise) {
	vec3 px = dFdx(at), py = dFdy(at);
	vec2 ux = dFdx(uv), uy = dFdy(uv);
	float det = ux.x * uy.y - ux.y * uy.x;
	if (abs(det) < 1e-14) { return n; }
	vec3 tu = (px * uy.y - py * ux.y) / det;                       // metres for one step of uv
	vec3 tv = (py * ux.x - px * uy.x) / det;
	tu = normalize(tu - n * dot(tu, n));
	tv = normalize(tv - n * dot(tv, n));
	return normalize(n - tu * rise.x - tv * rise.y);
}

void fragment() {
	vec3 c = texture(colour, UV).rgb;
	vec3 t = texture(touch, UV).rgb;
	vec2 rise = (texture(slope, UV).rg - 0.5) * 2.5;
	vec3 n = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	float far = clamp(1.0 - (-VERTEX.z - 2.5) / 9.0, 0.25, 1.0);
	NORMAL = raised(VERTEX, n, UV, rise * far * (flesh > 0.5 ? 0.9 : 1.0));
	c = mix(c, c * vec3(0.92, 0.55, 0.60), bruise * flesh * smoothstep(0.35, 0.75, t.r));
	ALBEDO = c;
	ROUGHNESS = 1.0; SPECULAR = 0.0; METALLIC = 0.0;
	AO = 1.0;
	stroke = t.r - 0.5;
	open_ = FRONT_FACING ? t.g : t.g * 0.35;
	gloss = t.b + sweat * flesh * 0.35;
	warm_ = 0.12 + 0.88 * flesh;
	// ---- what is there without the key light
	vec3 nw = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	vec3 vw = normalize(mat3(INV_VIEW_MATRIX) * VIEW);
	vec3 base = shade(c, nw, vw, stroke, open_, gloss, flesh);
	base = mix(base, base * vec3(0.62, 0.48, 0.52), FRONT_FACING ? inner : 1.0);
	EMISSION = mix(base, flash_color.rgb, flash);
	ALBEDO = mix(c, vec3(0.0), flash);
}

#include "res://kit/rig/paint/paint_strokes.gdshaderinc"
