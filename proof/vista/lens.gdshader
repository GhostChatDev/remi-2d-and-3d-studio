shader_type spatial;
render_mode unshaded, fog_disabled, depth_test_disabled, depth_draw_never, shadows_disabled;
// Air and lens in one, over the whole picture. Air: what is far loses contrast and colour and goes to blue. Lens: sharp at the eyes, soft before and behind.
uniform sampler2D shot : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 haze : source_color = vec3(0.60, 0.73, 0.90);
uniform float haze_from = 14.0;
uniform float haze_long = 170.0;       // so far until two thirds of it are haze
uniform float haze_most = 0.82;
uniform float focus = 6.0;             // m to the eyes
uniform float sharp = 1.6;             // m before and behind that are sharp
uniform float wide = 0.013;            // blur far behind, in heights of the picture. 0: a small hole, all is sharp
uniform float mist_high = 3.0;
uniform float mist = 0.35;

void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }

float away(vec2 uv, mat4 back) {
	float d = texture(depth_tex, uv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 p = back * vec4(vec3(uv, d) * 2.0 - 1.0, 1.0);
#else
	vec4 p = back * vec4(uv * 2.0 - 1.0, d, 1.0);
#endif
	return -p.z / p.w;
}

float circle(float z) {                // how large a point becomes, as with a real lens: it grows fast behind the focus and then stays
	float off = max(abs(z - focus) - sharp, 0.0);
	return wide * clamp(off / max(z, 0.1) * 1.25, 0.0, 1.0);
}

vec3 air(vec3 c, float z) {
	float much = haze_most * (1.0 - exp(-max(z - haze_from, 0.0) / haze_long));
	float grey = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c, vec3(grey), much * 0.55);
	return mix(c, haze, much);
}

void fragment() {
	float z = away(SCREEN_UV, INV_PROJECTION_MATRIX);
	float r = circle(z);
	vec2 px = vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0);
	vec3 sum = air(textureLod(shot, SCREEN_UV, 0.0).rgb, z);
	float all = 1.0;
	if (wide > 0.0) {
		float turn = 6.2832 * fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));      // another turn for each pixel: no rings, no stripes
		for (int i = 1; i < 56; i++) {
			float k = sqrt((float(i) - 0.5) / 56.0) * wide;
			float a = float(i) * 2.399963 + turn;
			vec2 at = SCREEN_UV + vec2(cos(a), sin(a)) * k * px;
			float zi = away(at, INV_PROJECTION_MATRIX);
			float ri = zi > z ? min(circle(zi), r) : circle(zi);    // what is sharp does not run over what is soft, and what is far not over what is near
			float on = smoothstep(k - 0.0012, k + 0.0004, ri);
			vec3 c = air(textureLod(shot, at, clamp(ri * VIEWPORT_SIZE.y * 0.10, 0.0, 2.0)).rgb, zi);
			on *= 1.0 + 3.0 * smoothstep(0.75, 1.0, dot(c, vec3(0.333)));     // bright points become discs
			sum += c * on;
			all += on;
		}
	}
	vec3 c = sum / all;
	float v = length((SCREEN_UV - 0.5) * vec2(1.0, 0.8));
	ALBEDO = c * (1.0 - 0.55 * smoothstep(0.35, 0.80, v));
}
