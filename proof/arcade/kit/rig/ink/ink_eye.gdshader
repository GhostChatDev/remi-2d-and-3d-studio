shader_type spatial;
// An eye as it is drawn: white with the shadow of the lid, a dark ring, one light.
render_mode unshaded, cull_back;
#include "res://kit/rig/ink/ink.gdshaderinc"
uniform vec4 iris : source_color = vec4(0.36, 0.24, 0.14, 1.0);
uniform vec4 white : source_color = vec4(0.97, 0.94, 0.88, 1.0);
uniform vec4 white_shade : source_color = vec4(0.55, 0.50, 0.58, 1.0);
uniform vec2 gaze = vec2(0.0);
uniform float iris_size = 0.52;
varying float open;

void vertex() {
	open = COLOR.r;
}

void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float r = length(q) * 1.6755;
	vec2 dir = q / max(length(q), 1e-5) * r - gaze;
	float a = length(dir) / iris_size;
	float away = smoothstep(0.0010, 0.0045, fwidth(r) * 0.0125);      // metres of one pixel: far off an eye is white and black, no more
	vec3 c = mix(white_shade.rgb, white.rgb, cut(open - mix(0.62, 0.34, away)));
	vec3 i = mix(iris.rgb, iris.rgb * 0.35, cut(dir.y + 0.02));
	i = mix(i, ink_colour.rgb, max(cut(mix(0.46, 0.80, away) - a), cut(a - 0.80)));
	c = mix(c, i, cut(1.0 - a));
	float lamp = (1.0 - away) * cut(0.15 - length(dir - vec2(-0.16, 0.17)));
	c = mix(c, vec3(1.0), lamp);
	ALBEDO = finish(c);
}
