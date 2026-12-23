shader_type spatial;
// People, posts and stacks behind the ring: dark against the fires, with a bright edge.
render_mode unshaded, fog_disabled, cull_disabled;
#include "res://games/look1/l1_back.gdshaderinc"
uniform vec4 stuff : source_color = vec4(0.30, 0.20, 0.14, 1.0);
uniform float sway = 0.0;
varying vec3 at;
varying vec3 nw;
varying vec3 own;

void vertex() {
	float a = INSTANCE_CUSTOM.x * 6.28;
	VERTEX.x += sin(clock * 2.1 + a) * 0.030 * sway * VERTEX.y;
	VERTEX.y *= 1.0 + 0.018 * sway * sin(clock * 5.0 + a * 3.0);
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nw = mat3(MODEL_MATRIX) * NORMAL;
	own = INSTANCE_CUSTOM.rgb;
}

void fragment() {
	vec3 n = normalize(nw);
	vec3 v = normalize(CAMERA_POSITION_WORLD - at);
	vec3 c = stuff.rgb * mix(vec3(1.0), 0.4 + own * 1.4, sway);
	c *= 0.8 + 0.4 * grain(at.xy * vec2(30.0, 4.0));
	vec3 light = mix(floor_color, sky_color * 1.4, n.y * 0.5 + 0.5) + fires(at, n) * 1.1;
	light += key_color * 0.16 * clamp(dot(n, normalize(key_way)), 0.0, 1.0) * smoothstep(5.0, -5.0, at.x);
	light += pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 2.2) * vec3(5.5, 2.3, 0.75);
	ALBEDO = to_line(film(veiled(c * light, at, CAMERA_POSITION_WORLD)));
}
