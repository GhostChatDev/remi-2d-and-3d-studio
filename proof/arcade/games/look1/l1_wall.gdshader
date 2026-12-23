shader_type spatial;
// The kiln wall: one flat piece. Bricks from a picture, three arches with fire in them, all cut out by code.
render_mode unshaded, fog_disabled, cull_disabled;
#include "res://games/look1/l1_back.gdshaderinc"
uniform sampler2D bricks : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bricks_h : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float arch(vec2 p) {                                      // < 0 inside
	float top = length(vec2(p.x, max(p.y - 1.40, 0.0))) - 1.12;
	return p.y < 1.40 ? abs(p.x) - 1.12 : top;
}

void fragment() {
	vec2 uv = at.xy / 2.4 * vec2(1.0, -1.0);
	float d = 9.0;
	vec2 own = vec2(0.0);
	int which = 0;
	for (int i = 0; i < 3; i++) {
		vec2 q = at.xy - vec2(FIRE[i].x, 0.0);
		float e = arch(q);
		if (e < d) { d = e; own = q; which = i; }
	}
	vec3 n = vec3(0.0, 0.0, 1.0);
	vec3 c;
	float ring = step(0.0, d) * step(d, 0.30);
	if (ring > 0.5) {                                     // bricks that stand around the arch
		vec2 v = own - vec2(0.0, 1.40);
		float along = own.y > 1.40 ? atan(v.x, v.y) * 1.2 : (own.x > 0.0 ? 1.885 + 1.40 - own.y : -1.885 - 1.40 + own.y);
		uv = vec2(d / 0.30 * 0.111, along / 2.4 * 3.2);
	}
	c = texture(bricks, uv).rgb;
	const float P = 1.0 / 1024.0;
	float h = texture(bricks_h, uv).r;
	n = normalize(vec3((h - texture(bricks_h, uv + vec2(P * 2.0, 0.0)).r) * 2.2, -(h - texture(bricks_h, uv + vec2(0.0, P * 2.0)).r) * 2.2, 1.0));
	float edge = 3.05 + 0.35 * (grain(vec2(at.x * 1.3, 4.0)) - 0.5) + 0.25 * step(0.5, grain(vec2(floor(at.x * 2.2), 1.0)));
	if (at.y > edge) discard;
	c *= mix(0.45, 1.0, smoothstep(0.0, 1.6, at.y));       // soot and damp from below
	c *= mix(0.25, 1.0, smoothstep(0.30, 1.4, d));
	vec3 light = sky_color * 4.0 + vec3(2.6, 1.45, 0.62) * exp(-pow((at.y - 2.55) / 1.2, 2.0)) * (0.55 + 0.45 * cos((at.x + 0.35) * 4.05)) + fires(at + vec3(0.0, 0.0, 0.9), n) * 0.9 + key_color * 0.10 * clamp(dot(n, normalize(vec3(-0.8, 0.5, 0.35))), 0.0, 1.0) * smoothstep(6.0, -6.0, at.x);
	c *= light * 1.6;
	if (d < 0.0) {                                        // the fire
		vec2 q = own;
		float t = clock * 1.6;
		float low = grain(vec2(q.x * 3.0 + float(which) * 7.0, q.y * 1.8 - t * 1.6)) * 0.6 + grain(vec2(q.x * 7.0, q.y * 4.0 - t * 3.1)) * 0.4;
		float hot = smoothstep(3.0, 0.0, q.y + abs(q.x) * 0.55 + (low - 0.5) * 1.1);
		c = mix(vec3(0.55, 0.075, 0.012), vec3(4.8, 1.75, 0.40), hot * hot) * (0.35 + 1.0 * low) * flicker(which) * 2.6;
		c *= smoothstep(0.0, -0.30, d) * 0.85 + 0.15;
		c *= mix(0.25, 1.0, smoothstep(-0.05, 0.25, q.y));
	}
	ALBEDO = to_line(film(veiled(c, at, CAMERA_POSITION_WORLD)));
}
