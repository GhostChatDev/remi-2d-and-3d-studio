shader_type sky;
// The sky of the look "finished". What one sees is the soft sky of the game; what shiny things mirror is a photo studio: a large warm window in front, a cool
// strip behind, a warm floor. So metal and eyes have something to show, and no shade is ever black.
uniform vec3 top : source_color = vec3(0.5, 0.75, 0.88);
uniform vec3 low : source_color = vec3(0.91, 0.95, 0.89);
uniform vec3 water : source_color = vec3(0.25, 0.62, 0.81);
uniform vec3 sun : source_color = vec3(1.0, 0.95, 0.88);
uniform vec3 to_key = vec3(-0.5, 0.6, 0.6);      // where the key light stands
uniform float room = 1.0;                        // how bright the studio is
uniform float seen = 1.0;                        // how bright the sky itself is

/// A soft box: how much of this way lies in a window of this half width and height, in radians, seen from the middle.
float window(vec3 way, vec3 middle, vec2 half_size, float soft) {
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), middle));
	vec3 up = cross(middle, side);
	float before = dot(way, middle);
	vec2 at = abs(vec2(dot(way, side), dot(way, up)) / max(before, 0.001));
	vec2 in_it = 1.0 - smoothstep(half_size - soft, half_size + soft, at);
	return before > 0.0 ? in_it.x * in_it.y : 0.0;
}

void sky() {
	float high = EYEDIR.y;
	vec3 out_ = mix(low, top, pow(clamp(high, 0.0, 1.0), 0.42));
	out_ = mix(out_, mix(low, water, 0.75), smoothstep(0.0, 0.12, -high));
	out_ = pow(out_, vec3(1.35)) * seen;             // tone mapping takes colour away: here it comes back
	if (AT_CUBEMAP_PASS) {
		vec3 key = normalize(to_key);
		vec3 across = normalize(vec3(-key.x, 0.35, -key.z));
		vec3 beside = normalize(vec3(key.z, 0.3, -key.x));
		out_ = mix(vec3(dot(out_, vec3(0.33))), out_, 0.45) * mix(0.42, 0.72, smoothstep(-0.3, 0.8, high));
		out_ = mix(out_, vec3(0.40, 0.31, 0.24), smoothstep(0.05, 0.5, -high));
		out_ += sun * 5.0 * window(EYEDIR, normalize(vec3(key.x, max(key.y, 0.45), key.z)), vec2(0.42, 0.55), 0.05);
		out_ += vec3(0.75, 0.88, 1.0) * 2.6 * window(EYEDIR, beside, vec2(0.14, 0.9), 0.05);
		out_ += vec3(0.55, 0.74, 1.0) * 3.2 * window(EYEDIR, across, vec2(0.30, 0.7), 0.08);
		out_ *= room;
	}
	COLOR = out_;
}
