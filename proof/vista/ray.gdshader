shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// One shaft of sunlight: a long sheet that turns round its own axis to whoever looks. Bright where it comes through the leaves, gone where it meets the mist.
uniform vec3 light : source_color = vec3(1.0, 0.78, 0.44);
uniform float strength = 0.35;
uniform float seed = 0.0;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
varying float far;

void vertex() {
	vec3 axis = normalize(MODEL_MATRIX[1].xyz);
	vec3 mid = MODEL_MATRIX[3].xyz;
	vec3 side = normalize(cross(axis, CAMERA_POSITION_WORLD - mid));
	vec3 at = mid + side * VERTEX.x * length(MODEL_MATRIX[0].xyz) + MODEL_MATRIX[1].xyz * VERTEX.y;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(at, 1.0));
	far = -(VIEW_MATRIX * vec4(at, 1.0)).z;
}

float hash(float n) { return fract(sin(n * 91.7 + seed * 13.1) * 43758.5); }
float noise(float p) { float i = floor(p); float f = fract(p); return mix(hash(i), hash(i + 1.0), f * f * (3.0 - 2.0 * f)); }

void fragment() {
	float across = UV.x * 2.0 - 1.0;
	float edge = pow(max(1.0 - across * across, 0.0), 1.6);
	float strands = 0.35 + 0.65 * noise(UV.x * 7.0 + TIME * 0.05) * noise(UV.x * 19.0 - TIME * 0.08 + 7.0) * 2.0;
	float down = UV.y;                                              // 0 at the leaves, 1 at the ground
	float fade = smoothstep(0.0, 0.10, down) * pow(1.0 - down, 1.15);
	float depth = texture(depth_tex, SCREEN_UV).r;
	vec4 p = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, depth) * 2.0 - 1.0, 1.0);
	float behind = -p.z / p.w;
	float soft = clamp((behind - far) / 1.5, 0.0, 1.0);             // no hard edge where it meets a trunk
	float near = smoothstep(1.0, 5.0, far);
	ALBEDO = light;
	ALPHA = edge * strands * fade * soft * near * strength;
}
