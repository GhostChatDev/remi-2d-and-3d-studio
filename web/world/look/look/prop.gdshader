shader_type spatial;
// Street things of polyhaven.com on one sheet. Soft light from one baked place for each thing (UV2).
#include "common.gdshaderinc"
#include "calm.gdshaderinc"
uniform sampler2D props_d : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D props_n : filter_linear_mipmap_anisotropic; uniform float wet = 0.0;
void fragment() {
	vec4 n = texture(props_n, UV); ALBEDO = texture(props_d, UV).rgb * COLOR.rgb * mix(1.0, 0.7, wet); NORMAL_MAP = vec3(n.rg, 1.0); ROUGHNESS = calm(NORMAL, max(n.b, 0.38) * mix(1.0, 0.75, wet)); SPECULAR = 0.35; METALLIC = 1.0 - n.a;
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y; IRRADIANCE = vec4(soft_light(UV2) * mix(0.42, 1.0, up * 0.5 + 0.5), 1.0);
}
