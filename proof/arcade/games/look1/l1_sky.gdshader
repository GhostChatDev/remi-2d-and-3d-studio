shader_type spatial;
// The evening behind everything, two chimneys and their smoke.
render_mode unshaded, fog_disabled, cull_disabled;
#include "res://games/look1/l1_back.gdshaderinc"
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float y = at.y / 22.0;
	vec3 c = mix(vec3(0.95, 0.50, 0.26), vec3(0.40, 0.42, 0.50), smoothstep(0.0, 0.28, y));
	c = mix(c, vec3(0.10, 0.155, 0.27), smoothstep(0.18, 0.75, y));
	vec2 p = at.xy * vec2(0.10, 0.28);
	float cloud = grain(p + clock * 0.02) * 0.5 + grain(p * 2.3) * 0.3 + grain(p * 5.1) * 0.2;
	c *= mix(0.55, 1.25, smoothstep(0.30, 0.75, cloud));
	for (int i = 0; i < 2; i++) {
		float x = at.x - (i == 0 ? -9.5 : 7.5);
		float top = i == 0 ? 12.5 : 10.0;
		float wide = mix(1.25, 0.85, clamp(at.y / top, 0.0, 1.0));
		float stack = smoothstep(wide + 0.1, wide - 0.1, abs(x)) * smoothstep(top + 0.1, top - 0.1, at.y);
		c = mix(c, vec3(0.13, 0.10, 0.10), stack * 0.85);
		float up = max(at.y - top, 0.0);
		float bend = x - up * 0.75 - up * up * 0.03;
		float puff = exp(-pow(bend / (0.8 + up * 0.34), 2.0)) * smoothstep(0.0, 0.6, up) * exp(-up * 0.07);
		puff *= 0.55 + 0.75 * grain(vec2(bend * 0.8, up * 0.7 - clock * 0.8) + float(i) * 5.0);
		c = mix(c, vec3(0.42, 0.30, 0.25), clamp(puff, 0.0, 0.85));
	}
	ALBEDO = to_line(film(c * 1.1));
}
