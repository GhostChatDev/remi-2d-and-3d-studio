shader_type spatial;
// Leaves of CityDrift. The instance's matrix is the box they fall in, INSTANCE_CUSTOM: xyz = where in it, w = size.
render_mode cull_disabled, shadows_disabled;
uniform float clock = 0.0;
uniform vec3 wind = vec3(0.0);
varying vec3 tint;
void vertex() {
	tint = COLOR.rgb;
	vec3 box = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	float k = INSTANCE_CUSTOM.y;
	float fall = clock * mix(0.5, 0.85, INSTANCE_CUSTOM.w - 0.7) / box.y + k * 5.0;
	float way = fract(fall) * 1.7;                              // falls, then is blown along the ground for a while
	float down = min(way, 1.0);
	float on_ground = step(1.0, way);
	float gust = 0.6 + 0.4 * sin(clock * 0.5 + k * 3.0);
	vec3 at = vec3(INSTANCE_CUSTOM.x, 0.0, INSTANCE_CUSTOM.z) * box;
	at += wind * (way * box.y / 0.65) * 0.5 + vec3(sin(clock * 1.7 + k * 30.0), 0.0, cos(clock * 1.3 + k * 50.0)) * 0.35 * (1.0 - on_ground);
	at.xz = mod(at.xz, box.xz);
	at.y = (1.0 - down) * box.y + 0.02 + on_ground * abs(sin(clock * 5.0 + k * 20.0)) * 0.10 * gust;
	float size = INSTANCE_CUSTOM.w * smoothstep(0.0, 0.06, way) * (1.0 - smoothstep(1.58, 1.7, way));
	float a = clock * mix(1.5, 4.0, k) + k * 40.0;
	float b = clock * 2.3 + k * 17.0;
	mat3 turn = mat3(vec3(cos(a), 0.0, -sin(a)), vec3(0.0, 1.0, 0.0), vec3(sin(a), 0.0, cos(a))) * mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(b), sin(b)), vec3(0.0, -sin(b), cos(b)));
	vec3 v = turn * (VERTEX * size);
	NORMAL = turn * NORMAL;
	VERTEX = (at + v) / box;
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float w = 0.46 * pow(max(1.0 - p.y * p.y, 0.0), 0.8) * (1.15 - 0.45 * p.y);
	if (step(abs(p.x), w) + step(abs(p.x), 0.035) * step(p.y, 0.0) < 0.5) { discard; }
	ALBEDO = tint * (0.75 + 0.35 * step(0.03, abs(p.x)));
	ROUGHNESS = 0.85; SPECULAR = 0.2; BACKLIGHT = tint * 0.4;
}
