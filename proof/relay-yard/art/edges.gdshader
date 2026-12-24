shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_test_disabled, depth_draw_never, shadows_disabled;
// Draws lines where the depth bends: outlines and creases, for any mesh. 1/distance is straight
// across a flat face, so only real edges show.
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec4 line_color : source_color = vec4(0.1, 0.06, 0.1, 1.0);
uniform float width = 1.5;      // px at 1080p
uniform float limit = 0.02;     // lower = more lines
uniform float far_fade = 60.0;  // m

float inv_dist(vec2 uv, mat4 inv_proj) {
	vec4 v = inv_proj * vec4(vec3(uv, texture(depth_tex, uv).r) * 2.0 - 1.0, 1.0);
	return v.w / -v.z;
}

void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }

void fragment() {
	vec2 px = width / VIEWPORT_SIZE * (VIEWPORT_SIZE.y / 1080.0);
	float c = inv_dist(SCREEN_UV, INV_PROJECTION_MATRIX);
	float a = 0.0;
	vec2 dirs[4] = {vec2(1, 0), vec2(0, 1), vec2(0.7, 0.7), vec2(0.7, -0.7)};
	for (int i = 0; i < 4; i++)
		a = max(a, 2.0 * c - inv_dist(SCREEN_UV + dirs[i] * px, INV_PROJECTION_MATRIX) - inv_dist(SCREEN_UV - dirs[i] * px, INV_PROJECTION_MATRIX));
	float dist = 1.0 / max(c, 0.0001);
	ALBEDO = line_color.rgb;
	ALPHA = smoothstep(limit, limit * 2.0, a / max(c, 0.0001)) * line_color.a * (1.0 - smoothstep(far_fade * 0.4, far_fade, dist));
}
