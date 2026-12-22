shader_type spatial;
// Light in the air: strong at the lamp, gone at the far end, soft at the edges. Used by the beacon and by the mist that shuts the arena.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_add, fog_disabled;

uniform vec4 color : source_color = vec4(1.0, 0.8, 0.5, 0.5);
uniform float swirl = 0.0;                          // 0 = a beam, 1 = moving mist

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 9458.5453);
}

float mist(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6);
	float beam = edge * pow(1.0 - UV.y, 1.5);
	float n = mist(vec2(UV.x * 7.0 + TIME * 0.3, UV.y * 4.0 + TIME * 0.5)) * 0.6 + mist(vec2(UV.x * 15.0 - TIME * 0.5, UV.y * 9.0 + TIME)) * 0.4;
	float wall = n * smoothstep(0.0, 0.45, UV.y) * smoothstep(0.0, 0.15, UV.x) * smoothstep(1.0, 0.85, UV.x);
	ALBEDO = color.rgb;
	ALPHA = color.a * mix(beam, wall, swirl);
}
