shader_type spatial;
// Leaves: light goes through them, the crown is dark inside (alpha of the colour), the wind moves the ends of the twigs (UV2.x).
render_mode cull_disabled;
#include "common.gdshaderinc"
uniform sampler2D leaves : source_color, filter_linear_mipmap; uniform float wind = 0.05;
varying vec3 tint; varying float open; varying flat vec3 soft;
void vertex() { tint = COLOR.rgb; open = COLOR.a; soft = has_baked ? textureLod(baked, UV2, 0.0).rgb : vec3(0.35); soft = soft * soft * 4.0; vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float s = sin(TIME * 1.7 + w.x * 0.9 + w.z * 0.7) + 0.5 * sin(TIME * 4.1 + w.x * 3.0 + w.y * 2.0); VERTEX += vec3(s, 0.3 * s, 0.6 * s) * wind * smoothstep(2.0, 6.0, w.y); }
void fragment() {
	vec4 c = texture(leaves, UV); float w = max(fwidth(UV.x), fwidth(UV.y)) * 512.0; ALPHA = clamp((c.a - 0.42) / max(fwidth(c.a), 0.0001) + 0.5, 0.0, 1.0) ; ALPHA_SCISSOR_THRESHOLD = 0.5;
	vec3 n = normalize(NORMAL); vec3 l = c.rgb * tint; l = mix(vec3(dot(l, vec3(0.3, 0.6, 0.1))), l, 0.72) * vec3(0.96, 0.92, 0.95); ALBEDO = l * 0.80; NORMAL = FRONT_FACING ? n : n; ROUGHNESS = 0.7; SPECULAR = 0.2; BACKLIGHT = l * vec3(0.42, 0.42, 0.16) * open; IRRADIANCE = vec4(soft * open * open, 1.0);
}
