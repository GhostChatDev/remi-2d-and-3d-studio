shader_type spatial;
// Rain, seeds in the morning air, sparks of the cave: one mesh of small quads that lives in a box around the camera and costs one draw call.
// A quad's place in the box is in INSTANCE_CUSTOM.xyz (0..1), its own random number in w.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

uniform vec3 eye = vec3(0.0);
uniform vec3 box = vec3(22.0, 14.0, 22.0);
uniform vec3 fall = vec3(3.0, -22.0, 1.0);     // metres per second
uniform vec2 size = vec2(0.012, 0.75);
uniform float sway = 0.0;
uniform vec4 color : source_color = vec4(0.8, 0.9, 1.0, 0.35);
uniform float amount : hint_range(0.0, 1.0) = 1.0;

varying float seen;
varying float round_one;

void vertex() {
	vec3 home = INSTANCE_CUSTOM.xyz * box + fall * TIME * (0.8 + 0.4 * INSTANCE_CUSTOM.w);
	home += vec3(sin(TIME * 0.7 + INSTANCE_CUSTOM.w * 40.0), sin(TIME * 0.5 + INSTANCE_CUSTOM.w * 70.0) * 0.6, cos(TIME * 0.6 + INSTANCE_CUSTOM.w * 55.0)) * sway;
	vec3 at = eye + mod(home - eye, box) - box * 0.5;
	vec3 along = length(fall) > 5.0 ? normalize(fall) : vec3(0.0, 1.0, 0.0);
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD - at);
	vec3 side = normalize(cross(along, to_eye));
	vec3 world = at + side * VERTEX.x * size.x + along * VERTEX.y * size.y;
	seen = step(INSTANCE_CUSTOM.w, amount) * smoothstep(0.6, 2.0, distance(at, CAMERA_POSITION_WORLD));
	round_one = length(fall) > 5.0 ? 0.0 : 1.0;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}

void fragment() {
	float soft = 1.0 - smoothstep(0.2, 0.5, distance(UV, vec2(0.5)));
	ALBEDO = color.rgb;
	ALPHA = color.a * seen * mix(1.0 - abs(UV.y - 0.5) * 1.6, soft, round_one);
}
