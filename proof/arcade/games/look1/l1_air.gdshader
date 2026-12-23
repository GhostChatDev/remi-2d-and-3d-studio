shader_type spatial;
// Dust and smoke that hang in the light: soft cards that turn to the eye. COLOR = light and strength.
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, blend_mix;
uniform float clock = 0.0;
uniform float kind = 0.0;                                 // 0 dust cloud, 1 shaft of light, 2 mote, 3 drop, 4 flash
uniform vec4 paint = vec4(1.0);                        // for one card that is not of a multimesh
varying vec4 own;
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float grain(vec2 p) { vec2 i = floor(p); vec2 f = p - i; f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y); }
void vertex() {
	own = INSTANCE_CUSTOM;
}
void fragment() {
	vec2 p = UV - 0.5;
	float r = length(p) * 2.0;
	float a;
	vec3 c = COLOR.rgb * paint.rgb;
	if (kind < 0.5) {
		vec2 q = UV * 2.6 + own.xy * 17.0 + vec2(clock * 0.05 * (own.z - 0.5), -clock * 0.04);
		float n = grain(q) * 0.5 + grain(q * 2.3 + 3.0) * 0.3 + grain(q * 5.1) * 0.2;
		a = smoothstep(1.0, 0.15, r) * smoothstep(0.30, 0.78, n);
	} else if (kind < 1.5) {
		float n = grain(vec2(UV.x * 7.0 + own.x * 9.0, clock * 0.15)) * 0.6 + grain(vec2(UV.x * 19.0, clock * 0.2 + 5.0)) * 0.4;
		a = n * smoothstep(0.0, 0.25, UV.x) * smoothstep(1.0, 0.75, UV.x) * smoothstep(0.0, 0.2, UV.y) * smoothstep(1.0, 0.45, UV.y);
	} else if (kind < 2.5) {
		a = exp(-r * r * 4.0) * (0.55 + 0.45 * sin(clock * 3.0 + own.x * 40.0));
	} else if (kind < 3.5) {
		a = smoothstep(1.0, 0.2, r) * mix(1.0, 0.45, smoothstep(0.0, 0.5, p.x));
		c *= 0.75 + 1.2 * smoothstep(0.45, 0.0, length(p - vec2(-0.05, -0.18)));
	} else {
		float ray = pow(abs(cos(atan(p.y, p.x) * 4.0 + own.x * 6.0)), 14.0);
		a = exp(-r * r * 9.0) + 0.5 * ray * exp(-r * 4.0) * smoothstep(1.0, 0.7, r);
	}
	ALBEDO = c;
	ALPHA = clamp(a * COLOR.a * paint.a, 0.0, 1.0);
}
