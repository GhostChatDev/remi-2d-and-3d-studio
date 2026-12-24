shader_type spatial;
// Birds of CityBirds. INSTANCE_CUSTOM: x = part of the beat, y = 1 wings spread, 0 folded. Vertex colour a = 1 for the wings.
render_mode cull_disabled;
uniform vec3 tint = vec3(0.5);
varying vec3 own;
void vertex() {
	own = COLOR.rgb * mix(1.0, 0.8, smoothstep(0.02, 0.12, VERTEX.z));
	if (COLOR.a > 0.5) {
		float x = abs(VERTEX.x) - 0.03;
		float beat = sin(INSTANCE_CUSTOM.x * 6.2832) * 0.85;
		float outer = max(x - 0.13, 0.0);
		float lag = sin(INSTANCE_CUSTOM.x * 6.2832 - 1.0) * 0.9;
		vec3 flat_ = VERTEX;
		VERTEX.y += (x * beat + outer * lag) * INSTANCE_CUSTOM.y;
		// folded: the wings lie along the back
		vec3 shut = vec3(sign(VERTEX.x) * (0.03 + 0.016 * step(0.01, x)), 0.118 - x * 0.02, flat_.z * 0.6 + x * 0.42);
		VERTEX = mix(shut, VERTEX, INSTANCE_CUSTOM.y);
	}
}
void fragment() { ALBEDO = tint * own; ROUGHNESS = 0.9; SPECULAR = 0.15; BACKLIGHT = tint * 0.15; }
