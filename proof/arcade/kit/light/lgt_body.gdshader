shader_type spatial;
// Skin and cloth of a RigBody3 in the light of a place: the same words as kit/rig/rig_body.gdshader, but sky, lamps, rim and sun are one sum.
// LgtPlace puts it in the place of that shader; colours, flash and rim that a game has set stay.
render_mode cull_disabled;

uniform vec4 flash_color : source_color = vec4(1.0);
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 rim_color : source_color = vec4(0.75, 0.85, 1.0, 1.0);
uniform float rim : hint_range(0.0, 2.0) = 0.55;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 shadow_tint : source_color = vec4(0.30, 0.26, 0.38, 1.0);
uniform float steps : hint_range(0.0, 1.0) = 0.65;   // 0 = soft light, 1 = drawn light
uniform float shine : hint_range(0.0, 1.0) = 0.0;     // 1 = metal body

float drawn(float raw) {
	float half_way = raw * 0.5 + 0.5;
	float hard = smoothstep(0.46, 0.60, half_way) * 0.72 + smoothstep(0.72, 0.92, half_way) * 0.28;
	return mix(max(raw, 0.0), hard, steps);
}

#define LGT_SHAPE(raw) drawn(raw)
#define LGT_SHADE lgt_line(shadow_tint.rgb)
#define LGT_MATT 0.015
#include "res://kit/light/lgt_sum.gdshaderinc"

varying float glow;
varying float open_fold;

void vertex() {
	glow = UV.x;
	open_fold = UV.y;
}

void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	vec3 c = (COLOR.rgb * COLOR.rgb * 0.18 + COLOR.rgb * 0.70) * tint.rgb;
	vec3 paint = mix(c, flash_color.rgb, flash);
	vec3 n = mat3(INV_VIEW_MATRIX) * NORMAL;
	// light from behind and above draws the edge of the body, never its underside
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.2) * clamp(n.y * 0.6 + 0.55, 0.0, 1.0);
	vec3 own = lgt_line(rim_color.rgb) * edge * rim * (0.3 + lgt_line(c)) + lgt_line(c) * glow * 3.0 + lgt_line(flash_color.rgb) * flash;
	LGT(paint, own, mix(0.75, 0.35, shine), shine * 0.6, mix(0.45, 1.0, open_fold));
}
