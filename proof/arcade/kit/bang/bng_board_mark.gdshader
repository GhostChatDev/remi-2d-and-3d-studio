shader_type spatial;
// Soot on the floor under a blast in 3D, with embers that go out.
render_mode unshaded, shadows_disabled, depth_draw_never;
uniform sampler2D grain : filter_linear, repeat_enable;
uniform float other;          // so that no two are the same
uniform float now;            // step

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float rough = texture(grain, p * 0.35 + other).r - 0.5;
	float fine = texture(grain, p * 1.4 + other * 3.0).g - 0.5;
	float rays = texture(grain, vec2(atan(p.y, p.x) / TAU * 3.0, other)).r - 0.5;
	float deep = 1.0 - length(p) + (rough + rays * length(p)) * 0.4 + fine * 0.12;
	float there = smoothstep(0.1, 0.7, deep) * smoothstep(900.0, 840.0, now) * smoothstep(0.0, 6.0, now);
	float specks = texture(grain, p * 2.3 + other * 5.0).r - 0.5;
	float glow = smoothstep(0.16, 0.3, specks + 0.1 - now * 0.002) * smoothstep(0.4, 0.8, deep) * smoothstep(110.0, 10.0, now);
	ALBEDO = mix(vec3(0.012, 0.007, 0.012), vec3(1.0, 0.25, 0.03), glow);
	ALPHA = there * 0.82;
}
