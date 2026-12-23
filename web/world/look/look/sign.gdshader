shader_type spatial;
// Painted boards and glass tubes: colour from made/signs.png, what shines at night from its alpha.
#include "common.gdshaderinc"
uniform sampler2D signs : source_color, filter_linear_mipmap_anisotropic; uniform float glow = 0.25;
void fragment() { vec4 c = texture(signs, UV); ALBEDO = c.rgb * 0.9 * COLOR.rgb; ROUGHNESS = 0.55; SPECULAR = 0.4; IRRADIANCE = vec4(soft_light(UV2), 1.0); EMISSION = c.rgb * smoothstep(0.02, 1.0, c.a) * glow; }
