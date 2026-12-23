shader_type spatial;
// Trodden earth of the yard: dry crust, sand in the hollows, foot marks, damp places that mirror the light behind. It gets the shadow of the main light
// from the renderer and the soft shade under everybody from the capsules of their limbs.
render_mode ambient_light_disabled, fog_disabled;
#include "res://kit/rig/flesh/flesh_common.gdshaderinc"
uniform sampler2D earth : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : filter_linear_mipmap_anisotropic, repeat_enable;     // red height, green damp
uniform sampler2D far_view : filter_linear, repeat_disable;                     // goes over into the blurred picture of what lies behind
varying vec3 at;
varying vec3 before;
varying vec3 stuff;
varying vec4 k;
varying vec3 nw;
varying float veil;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float below(vec3 p) {                                     // the shade on level ground, wide and soft
	float open = 1.0;
	for (int i = 0; i < caps; i++) {
		vec3 a = caps_a[i].xyz;
		vec3 ba = caps_b[i].xyz - a;
		float r = caps_a[i].w;
		vec3 d = a + ba * clamp(dot(p - a, ba) / dot(ba, ba), 0.0, 1.0) - p;
		float far = length(d);
		float q = clamp(r / far, 0.0, 1.0);
		open *= 1.0 - q * q * clamp(d.y / far * 1.2, 0.0, 1.0) * 0.92;
	}
	return open;
}

void fragment() {
	vec2 u = at.xz * 0.36;
	vec3 r = texture(relief, u).rgb;
	const float P = 1.0 / 1024.0;
	vec2 slope = vec2(texture(relief, u + vec2(P, 0.0)).r - texture(relief, u - vec2(P, 0.0)).r, texture(relief, u + vec2(0.0, P)).r - texture(relief, u - vec2(0.0, P)).r) / (2.0 * P);
	float damp = smoothstep(0.50, 0.72, r.g + 0.18 * (0.5 - r.r)) ;
	nw = normalize(vec3(-slope.x * 0.036 * 0.36, 1.0, -slope.y * 0.036 * 0.36) * vec3(mix(1.0, 0.25, damp), 1.0, mix(1.0, 0.25, damp)));
	vec3 c = texture(earth, u).rgb * mix(0.85, 1.15, grain(at.xz * 0.9));
	c *= mix(1.0, 0.42, damp);
	float open = below(at) * mix(0.72, 1.0, smoothstep(0.25, 0.55, r.r));
	vec3 v = normalize(CAMERA_POSITION_WORLD - at);
	stuff = c;
	k = vec4(mix(0.85, 0.26, damp), mix(0.03, 0.05, damp), open, damp);
	vec3 a = normalize(rim_a_way);
	vec3 b = normalize(rim_b_way);
	float nv = clamp(dot(nw, v), 0.0, 1.0);
	before = c * mix(floor_color, sky_color, 0.9) * open;
	before += (c * clamp(dot(nw, a), 0.0, 1.0) + vec3(ggx(nw, v, a, k.x, k.y))) * rim_a_color * open * 0.45;
	before += (c * clamp(dot(nw, b), 0.0, 1.0) + vec3(ggx(nw, v, b, k.x, k.y))) * rim_b_color * open * 0.45;
	before += seen(reflect(-v, nw), k.x) * (0.03 + 0.7 * pow(1.0 - nv, 4.0)) * mix(0.12, 1.0, damp) * open;
	veil = smoothstep(-0.9, -2.7, at.z);
	ALBEDO = vec3(0.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = mix(film(before), texture(far_view, SCREEN_UV).rgb, veil);
}

void light() {
	mat3 world = mat3(INV_VIEW_MATRIX);
	vec3 l = world * LIGHT;
	vec3 add = (stuff * clamp(dot(nw, l), 0.0, 1.0) + vec3(ggx(nw, world * VIEW, l, k.x, k.y))) * ATTENUATION * mix(0.45, 1.0, k.z);
	SPECULAR_LIGHT += to_line(clamp((film(before + add * key_color) - film(before)) * (1.0 - veil), 0.0, 1.0));
}
