shader_type spatial;
// Teeth: two flat shapes, one shade under the lip, hardly a line between the teeth. Only their front is drawn.
render_mode unshaded, cull_back;
#include "res://kit/rig/ink/ink.gdshaderinc"
uniform vec4 white : source_color = vec4(0.98, 0.95, 0.88, 1.0);
uniform vec4 white_shade : source_color = vec4(0.62, 0.55, 0.64, 1.0);

void fragment() {
	if (abs(UV.x - 0.5) > (COLOR.r > 0.75 ? 0.40 : 0.21)) {
		discard;                                     // the back teeth only make a mouth unquiet
	}
	vec3 c = mix(white_shade.rgb, white.rgb, cut(UV.y - 0.38));
	float gap = 0.5 - abs(fract(UV.x * 12.0) - 0.5);
	c = mix(c, white_shade.rgb, cut(0.035 - gap));
	ALBEDO = finish(c);
}
