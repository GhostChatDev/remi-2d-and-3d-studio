shader_type spatial;
// Fire that clings to a body: the same skin once more, a little bigger and seen from inside, so that only a rim round the
// outline shows. It is brightest at the skin, fades outward and licks upward.
render_mode unshaded, blend_mix, cull_front, depth_draw_never, shadows_disabled, fog_disabled;

uniform float strength = 0.0;
uniform float clock = 0.0;
uniform vec4 tone : source_color = vec4(1.0, 0.62, 0.2, 1.0);

varying float lick;

void vertex() {
	float wave = sin(VERTEX.x * 17.0 + clock * 7.0) * sin(VERTEX.z * 15.0 - clock * 5.0) * sin(VERTEX.y * 11.0 - clock * 10.0);
	lick = 0.5 + 0.5 * wave;
	VERTEX += NORMAL * (0.016 + 0.026 * lick) * strength;
	VERTEX.y += max(NORMAL.y + 0.25, 0.0) * 0.075 * lick * strength;
}

void fragment() {
	float inward = abs(dot(normalize(NORMAL), normalize(VIEW)));       // 0 at the outer line
	ALBEDO = mix(tone.rgb * vec3(1.0, 0.62, 0.35), mix(tone.rgb, vec3(1.0, 0.88, 0.55), 0.55), smoothstep(0.25, 0.85, inward));
	ALPHA = clamp(smoothstep(0.0, 0.55, inward) * (0.35 + 0.50 * lick) * strength, 0.0, 1.0);
}
