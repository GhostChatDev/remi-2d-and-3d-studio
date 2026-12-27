shader_type spatial;
render_mode unshaded, shadows_disabled;
// Water that mirrors: `mirror` is the picture of a second camera under the surface (mirror.gd). Ripples push the picture about, more so nearby.
uniform sampler2D mirror : source_color, filter_linear, repeat_disable;
uniform sampler2D ripple : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 deep : source_color = vec3(0.03, 0.10, 0.11);
uniform vec3 shallow : source_color = vec3(0.10, 0.22, 0.18);
uniform vec3 sun_way = vec3(0.0, -1.0, 0.0);
uniform vec3 sun_colour : source_color = vec3(1.0, 0.85, 0.6);
uniform float push = 0.035;
varying vec3 spot;

void vertex() { spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec3 a = texture(ripple, spot.xz * 0.090 + vec2(TIME * 0.010, TIME * 0.016)).xyz * 2.0 - 1.0;
	vec3 b = texture(ripple, spot.zx * 0.231 - vec2(TIME * 0.018, TIME * 0.007)).xyz * 2.0 - 1.0;
	vec2 slope = a.xy * 0.65 + b.xy * 0.35;
	vec3 look = normalize(spot - CAMERA_POSITION_WORLD);
	float away = length(spot - CAMERA_POSITION_WORLD);
	vec3 up = normalize(vec3(slope.x * 0.22, 1.0, slope.y * 0.22));
	vec2 uv = vec2(1.0 - SCREEN_UV.x, SCREEN_UV.y) + slope * push * vec2(1.0, 2.2) * clamp(9.0 / away, 0.12, 1.0);
	vec3 seen = texture(mirror, clamp(uv, 0.002, 0.998)).rgb;
	float much = 0.06 + 0.94 * pow(1.0 - clamp(dot(-look, up), 0.0, 1.0), 3.2);
	vec3 body = mix(deep, shallow, 0.5 + 0.5 * slope.x);
	float glint = pow(max(dot(reflect(look, up), -sun_way), 0.0), 420.0);
	ALBEDO = mix(body, seen, clamp(much, 0.0, 0.94)) + sun_colour * glint * 1.6;
}
