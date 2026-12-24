shader_type spatial;
// Everything of a car that is not glass. COLOR alpha: painted in the car's colour. UV2: roughness, metal (2 head lamp, 3 tail lamp, 4 turn lamp, 5 roof light).
render_mode cull_back;
#include "calm.gdshaderinc"
uniform vec3 paint : source_color = vec3(0.1, 0.2, 0.4); uniform float dirt = 0.4; uniform float lamps = 0.0; uniform float wet = 0.0; uniform float brake = 0.0;
uniform sampler2D signs : source_color, filter_linear_mipmap_anisotropic; uniform sampler2DArray surf_d : filter_linear_mipmap, repeat_enable; uniform vec4 plate = vec4(0.0);
instance uniform vec3 soft = vec3(0.4, 0.45, 0.5); varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	float r = UV2.x; float m = UV2.y; vec3 c = pow(COLOR.rgb, vec3(2.2)); bool painted = COLOR.a > 0.5; float open = UV.x < 0.0 ? UV.y : 1.0; vec3 up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz; vec3 e = vec3(0.0);
	if (UV.x >= 0.0) c = texture(signs, UV + (m < 1.0 ? plate.xy : vec2(0.0))).rgb;
	if (painted) { float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0); c = paint * mix(0.74, 0.50, f); m = 0.0; r = 0.27; CLEARCOAT = 0.55; CLEARCOAT_ROUGHNESS = 0.12; }
	bool rubber = !painted && r > 0.8 && m < 0.5 && max(c.r, c.g) < 0.012;
	if (m > 4.5) { e = c * lamps * 1.6; m = 0.0; } else if (m > 3.5) { e = c * 0.02; m = 0.0; } else if (m > 2.5) { e = vec3(1.0, 0.03, 0.01) * (0.05 + lamps * 1.5 + brake * 3.0); m = 0.0; } else if (m > 1.5) { e = c * (0.3 + lamps * 9.0); m = 0.0; }
	vec3 n1 = texture(surf_d, vec3(at.zy * 0.9 + at.x * 0.2, 15.0)).rgb; vec3 n2 = texture(surf_d, vec3(at.xz * 0.6, 15.0)).rgb; float low = 1.0 - smoothstep(0.14, 0.50, at.y + n1.r * 0.18); float splash = low * (0.5 + 0.5 * n1.g) + 0.08 * n2.r * smoothstep(0.5, 0.95, up.y); float d = clamp(splash * dirt * 1.4, 0.0, 0.85);
	c = mix(c, vec3(0.115, 0.108, 0.10), d * (painted ? 0.45 : 0.35)); r = mix(r, 0.85, d); CLEARCOAT *= 1.0 - d * 0.9; if (wet > 0.0 && painted) { r = mix(r, 0.14, wet); m = 0.05 * wet; }
	if (rubber) { c = mix(vec3(0.020, 0.020, 0.021), vec3(0.055, 0.052, 0.048), d * 0.5 * (1.0 - wet)); r = 0.95; } else if (!painted) c = max(c, vec3(0.010));
	r = calm(NORMAL, r); CLEARCOAT_ROUGHNESS = calm(NORMAL, 0.12);
	ALBEDO = mix(c, vec3(0.75), painted ? m * 0.7 : 0.0); ROUGHNESS = r; METALLIC = m; SPECULAR = rubber ? 0.15 : (painted ? 0.42 : 0.5); AO = open; AO_LIGHT_AFFECT = 0.15; IRRADIANCE = vec4(soft * mix(vec3(0.34, 0.32, 0.30), vec3(1.0), up.y * 0.5 + 0.5) * open, 1.0); EMISSION = e;
}
