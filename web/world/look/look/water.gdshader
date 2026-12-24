shader_type spatial;
// Water that carries the true picture of what stands over it (mirror), broken by small waves that run with the wind.
uniform sampler2D mirror : filter_linear, repeat_disable; uniform sampler2DArray surf_n : filter_linear_mipmap, repeat_enable; uniform sampler2DArray surf_d : filter_linear_mipmap, repeat_enable;
uniform vec3 deep = vec3(0.012, 0.030, 0.036); uniform vec3 sun_to = vec3(0.0, 1.0, 0.0); uniform vec3 sun_color = vec3(3.0, 1.6, 0.7); uniform vec3 haze = vec3(0.5); uniform float waves = 1.0;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
vec2 slope(vec2 p, float t) {      // four trains of small waves, and long swell between them
	vec2 s = vec2(0.0); vec2 d[6] = { vec2(0.9, 0.43), vec2(-0.5, 0.86), vec2(0.2, 0.98), vec2(0.97, -0.24), vec2(-0.8, 0.6), vec2(0.5, 0.87) }; float k[6] = { 0.55, 0.9, 1.7, 2.6, 4.3, 7.1 }; float h[6] = { 0.020, 0.022, 0.024, 0.024, 0.022, 0.020 };
	for (int i = 0; i < 6; i++) { float w = dot(d[i], p) * k[i] + t * sqrt(9.8 * k[i]) + sin(dot(p.yx, d[i]) * k[i] * 0.37 + float(i) * 2.1) * 1.4; s += d[i] * cos(w) * h[i]; }
	return s;
}
void fragment() {
	vec3 eye = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz; float far = length(at - CAMERA_POSITION_WORLD); float calm = texture(surf_d, vec3(at.xz * vec2(0.006, 0.014) + TIME * 0.0008, 15.0)).r; float force = mix(0.45, 1.35, smoothstep(0.25, 0.75, calm)) * waves;
	vec2 fine = (texture(surf_n, vec3(at.xz * 0.23 + vec2(TIME * 0.021, TIME * 0.013), 15.0)).rg + texture(surf_n, vec3(at.zx * 0.41 - vec2(TIME * 0.017, TIME * 0.024), 15.0)).gr - vec2(1.0)) * 0.10 / (1.0 + far * 0.03);
	vec2 s = (slope(at.xz, TIME) / (1.0 + far * 0.006) + fine) * force; vec3 n = normalize(vec3(-s.x, 1.0, -s.y));
	float facing = clamp(dot(n, eye), 0.02, 1.0); float f = 0.02 + 0.98 * pow(1.0 - facing, 5.0); f = min(f, 0.92);
	vec2 uv = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y); vec3 m = vec3(0.0); float j = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453); vec2 push = vec2(s.x * 0.55, s.y * 1.1 + 0.006); 
	for (int i = 0; i < 6; i++) { float o = (float(i) + j) / 6.0; vec2 q = uv + vec2(push.x * (0.6 + 0.4 * o), push.y * (0.3 + o)) + vec2(0.0, o * 0.020 * force); m += texture(mirror, clamp(q, vec2(0.002), vec2(0.998))).rgb; }
	m /= 6.0; vec3 h = normalize(eye + sun_to); float glitter = pow(clamp(dot(normalize(n + vec3(fine.x, 0.0, fine.y) * 2.0), h), 0.0, 1.0), 520.0);
	vec3 c = mix(deep, m, f) + sun_color * glitter * 2.0; float fog = clamp((far - 60.0) / 420.0, 0.0, 0.75); c = mix(c, mix(c, haze, 0.55), fog);
	ALBEDO = vec3(0.0); ROUGHNESS = 1.0; SPECULAR = 0.0; IRRADIANCE = vec4(0.0, 0.0, 0.0, 1.0); EMISSION = c;
}
