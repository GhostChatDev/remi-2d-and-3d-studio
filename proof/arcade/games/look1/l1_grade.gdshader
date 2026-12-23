shader_type canvas_item;
// The last glass before the eye: light that spills over from bright places, cold shadows and warm lights, dark corners, a little grain.
uniform sampler2D shot : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float clock = 0.0;
uniform float bloom = 0.55;
uniform float hurt = 0.0;                                 // colours tear a little for some steps after a blow
void fragment() {
	vec2 u = SCREEN_UV;
	vec2 mid = u - 0.5;
	vec3 c = texture(shot, u).rgb;
	if (hurt > 0.0) {
		c.r = texture(shot, u - mid * hurt * 0.012).r;
		c.b = texture(shot, u + mid * hurt * 0.012).b;
	}
	vec3 g = max(textureLod(shot, u, 3.0).rgb - 0.55, 0.0) * 0.30 + max(textureLod(shot, u, 4.0).rgb - 0.50, 0.0) * 0.34 + max(textureLod(shot, u, 5.5).rgb - 0.40, 0.0) * 0.42;
	c = 1.0 - (1.0 - c) * (1.0 - g * bloom * vec3(1.0, 0.86, 0.72));
	float y = dot(c, vec3(0.30, 0.59, 0.11));
	c = mix(vec3(y), c, 1.06);
	c += mix(vec3(-0.006, 0.006, 0.022), vec3(0.018, 0.004, -0.016), smoothstep(0.05, 0.75, y));
	c = mix(c, c * c * (3.0 - 2.0 * c), 0.28);
	c *= 1.0 - 0.52 * smoothstep(0.18, 0.62, dot(mid, mid) * 1.55);
	float r = fract(sin(dot(floor(u / SCREEN_PIXEL_SIZE), vec2(12.9898, 78.233)) + clock * 61.7) * 43758.5453);
	c += (r - 0.5) * 0.026 * (1.0 - y * 0.6);
	COLOR = vec4(c, 1.0);
}
