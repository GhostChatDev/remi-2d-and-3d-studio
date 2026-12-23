// The whole light of a place in ONE pass: sky, floor light, lamps, own glow, the sun with its shadow and the haze are added while they are still light.
// Why: this renderer turns every shadowed light into screen values alone and adds it then. Floors burn out, the shade next to them looks black.
//
//   shader_type spatial;
//   #include "res://kit/light/lgt_sum.gdshaderinc"
//   void fragment() { LGT(COLOR.rgb, vec3(0.0), 0.8, 0.0, 1.0); }      // paint (a screen colour), own glow (light), rough, metal, open 0..1
//
// Names in here begin with lgt_ or l_, so that a shader can have a "paint" or a "shine" of its own.
// It brings its own light() and the render modes it needs; a shader adds others in a line of its own. NORMAL is set before LGT.
// Light in steps:  #define LGT_SHAPE(raw) smoothstep(0.45, 0.55, raw)  before the include; raw = dot(NORMAL, LIGHT), -1..1.
// All uniforms that begin with lgt_ are light, not colours of a screen: LgtPlace turns them and hands them over. Never pow(colour, 2.2) before LGT.
// Exactly one DirectionalLight3D may shine on it, else the sum is written twice: LgtPlace sees to that.

render_mode ambient_light_disabled, fog_disabled;

#ifndef LGT_SHAPE
#define LGT_SHAPE(raw) max(raw, 0.0)
#endif
#ifndef LGT_SHADE
#define LGT_SHADE vec3(0.0)                              // share of the sun that is left in its shadow, by colour
#endif

uniform vec3 lgt_sky = vec3(0.30, 0.38, 0.55);           // light from above
uniform vec3 lgt_floor = vec3(0.16, 0.13, 0.10);         // light that comes back from the ground
uniform vec3 lgt_haze = vec3(0.5);
uniform vec4 lgt_haze_way = vec4(0.0, 0.0, 0.0, 0.0);    // from, to, how thick at the end, how much the sun shines in it; to 0: thick is for each metre
uniform int lgt_lamps : hint_range(0, 8) = 0;
uniform vec4 lgt_lamp_at[8];                             // place in the world, reach
uniform vec4 lgt_lamp_light[8];                          // light, 1 / falloff of the engine (0 = ours, without a hot spot)
#ifndef LGT_MATT
#define LGT_MATT 0.04
#endif
uniform float lgt_matt : hint_range(0.0, 0.2) = LGT_MATT;      // what a thing without metal throws back; 0 = chalk
uniform bool lgt_alone = false;                          // no sun: all is said in the base pass, and lamps of the engine are welcome

varying vec3 lgt_rest;                                   // everything but the sun
varying vec3 lgt_paint;
varying vec3 lgt_shine;                                  // light a surface throws back at once, looked at from the front
varying vec2 lgt_gloss;                                  // how narrow, how strong a highlight is
varying float lgt_off;                                   // how much of it is haze

vec3 lgt_line(vec3 l_c) {                                  // screen value -> light
	return mix(l_c / 12.92, pow((l_c + 0.055) / 1.055, vec3(2.4)), step(0.04045, l_c));
}

vec3 lgt_screen(vec3 l_c) {                                // and back, for EMISSION, which the engine turns itself
	return mix(l_c * 12.92, 1.055 * pow(l_c, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, l_c));
}

float lgt_far(float l_metres) {
	if (lgt_haze_way.y <= 0.0) {
		return 1.0 - exp(-l_metres * lgt_haze_way.z);
	}
	return smoothstep(lgt_haze_way.x, lgt_haze_way.y, l_metres) * lgt_haze_way.z;
}

vec2 lgt_narrow(float l_rough) {
	float l_r = max(l_rough * l_rough, 0.06);
	return vec2(2.0 / (l_r * l_r) - 1.9, 0.25 / (l_r * l_r));
}

vec3 lgt_lit(vec3 l_light, vec3 l_paint, vec3 l_shine, vec2 l_gloss, vec3 l_n, vec3 l_to, vec3 l_view, float l_shape) {     // what the paint gives back, and the highlight
	float l_narrow = pow(max(dot(l_n, normalize(l_to + l_view)), 0.0), l_gloss.x) * l_gloss.y;
	return l_light * (l_paint * l_shape + l_shine * l_narrow * min(l_shape * 2.0, 1.0));
}

// Sky, floor light and lamps on a point of the world.
vec3 lgt_all_but_sun(vec3 l_paint, vec3 l_shine, vec2 l_gloss, float l_rough, float l_open, vec3 l_n, vec3 l_at, vec3 l_view) {
	vec3 l_back = mix(lgt_floor, lgt_sky, smoothstep(-0.5, 0.5, reflect(-l_view, l_n).y));
	vec3 l_thrown = l_shine + (max(vec3(1.0 - l_rough), l_shine) - l_shine) * pow(1.0 - max(dot(l_n, l_view), 0.0), 5.0);
	vec3 l_sum = (l_paint * mix(lgt_floor, lgt_sky, l_n.y * 0.5 + 0.5) + l_thrown * l_back) * l_open;
	for (int l_i = 0; l_i < lgt_lamps; l_i++) {
		vec3 l_to = lgt_lamp_at[l_i].xyz - l_at;
		float l_far = length(l_to);
		float l_x = l_far / lgt_lamp_at[l_i].w;
		if (l_x < 1.0) {
			float l_decay = lgt_lamp_light[l_i].w;
			float l_part = l_decay > 0.0 ? pow(1.0 - l_x * l_x * l_x * l_x, 2.0) * pow(max(l_far, 0.35), -l_decay) : pow(1.0 - l_x * l_x, 2.0) / (1.0 + 4.0 * l_x * l_x);
			l_to /= max(l_far, 0.001);
			l_sum += lgt_lit(lgt_lamp_light[l_i].rgb * l_part, l_paint, l_shine, l_gloss, l_n, l_to, l_view, max(LGT_SHAPE(dot(l_n, l_to)) * 0.85 + 0.15, 0.0) * mix(l_open, 1.0, 0.5));
		}
	}
	return l_sum;
}

#define LGT(paint, glow, rough, metal, open) \
	lgt_paint = lgt_line(max(paint, vec3(0.0))); \
	lgt_shine = mix(vec3(lgt_matt), lgt_paint, metal); \
	lgt_paint *= 1.0 - (metal); \
	lgt_gloss = lgt_narrow(rough); \
	lgt_rest = lgt_all_but_sun(lgt_paint, lgt_shine, lgt_gloss, rough, open, normalize(mat3(INV_VIEW_MATRIX) * NORMAL), (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(mat3(INV_VIEW_MATRIX) * VIEW)) + glow; \
	lgt_off = lgt_far(length(VERTEX)); \
	EMISSION = lgt_alone ? lgt_screen(mix(lgt_rest, lgt_haze, lgt_off)) : vec3(0.0); \
	ALBEDO = vec3(0.0); \
	SPECULAR = 0.0; \
	ROUGHNESS = 1.0; \
	METALLIC = 0.0

void light() {
	float l_shape = LGT_SHAPE(dot(NORMAL, LIGHT));
	if (LIGHT_IS_DIRECTIONAL) {
		vec3 l_sun = LIGHT_COLOR / PI;
		vec3 l_sum = lgt_rest + lgt_lit(l_sun * ATTENUATION, lgt_paint, lgt_shine, lgt_gloss, NORMAL, LIGHT, VIEW, l_shape) + lgt_paint * l_sun * LGT_SHADE * (1.0 - l_shape * ATTENUATION);
		vec3 l_haze = lgt_haze + l_sun * lgt_haze_way.w * pow(max(-dot(VIEW, LIGHT), 0.0), 8.0);
		SPECULAR_LIGHT += mix(l_sum, l_haze, lgt_off);
	} else if (lgt_alone) {
		SPECULAR_LIGHT += lgt_lit(LIGHT_COLOR / PI * ATTENUATION, lgt_paint, lgt_shine, lgt_gloss, NORMAL, LIGHT, VIEW, l_shape * 0.85 + 0.15) * (1.0 - lgt_off);
	}
}
