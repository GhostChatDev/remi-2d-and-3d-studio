shader_type sky;
// A soft sky: a low colour at the edge of the world, a high one above, the sun with a wide shine. A little noise hides the steps of dark skies.

uniform vec3 low : source_color = vec3(0.80, 0.72, 0.62);
uniform vec3 high : source_color = vec3(0.45, 0.56, 0.74);
uniform float sun = 0.0;

void sky() {
	vec3 c = mix(low, high, pow(smoothstep(-0.05, 0.75, EYEDIR.y), 0.7));
	c = mix(c, low * 0.75, 1.0 - smoothstep(-0.4, 0.0, EYEDIR.y));
	if (sun > 0.0 && LIGHT0_ENABLED) {
		float near = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
		c += LIGHT0_COLOR * sun * (smoothstep(0.9990, 0.9994, near) * 1.4 + pow(near, 60.0) * 0.30 + pow(near, 6.0) * 0.16);
	}
	float grain = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	COLOR = c + grain / 255.0;
}
