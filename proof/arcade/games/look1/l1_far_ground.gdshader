shader_type spatial;
// The earth behind the ring, up to the wall.
render_mode unshaded, fog_disabled;
#include "res://games/look1/l1_back.gdshaderinc"
uniform sampler2D earth : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = texture(earth, at.xz * 0.36).rgb;
	vec3 light = sky_color + fires(at, vec3(0.0, 1.0, 0.0)) * 1.3 + key_color * 0.45 * smoothstep(-4.6, -1.5, at.z);
	light *= 1.0 - 0.6 * exp(-pow((at.z + 4.7) / 0.6, 2.0));
	ALBEDO = to_line(film(veiled(c * light, at, CAMERA_POSITION_WORLD)));
}
