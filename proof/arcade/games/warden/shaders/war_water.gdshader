shader_type spatial;
// The sea and the lake: flat waves that catch light, foam where the ground is near (the height of the ground is in the vertex colour).
render_mode diffuse_burley, specular_disabled;

uniform vec3 deep : source_color = vec3(0.10, 0.24, 0.30);
uniform vec3 shallow : source_color = vec3(0.35, 0.60, 0.60);
uniform vec3 foam : source_color = vec3(0.95, 0.97, 0.95);
uniform float glow = 0.0;
uniform float wild = 0.2;

varying vec3 at;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 9458.5453);
}

float wave(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(at.x * 0.35 + TIME * 1.1) * cos(at.z * 0.28 + TIME * 0.8) * (0.05 + 0.25 * wild);
}

void fragment() {
	float near = COLOR.r;       // 0 = deep, 1 = the ground touches the surface
	vec2 p = at.xz * 0.55;
	float n = wave(p + vec2(TIME * 0.32, TIME * 0.11)) * 0.6 + wave(p * 2.1 - vec2(TIME * 0.25, -TIME * 0.2)) * 0.4;
	vec3 c = mix(deep, shallow, smoothstep(0.15, 0.95, near) * 0.85 + 0.10 * n);
	float far = 1.0 - smoothstep(25.0, 80.0, -VERTEX.z);
	c = mix(c, foam * 0.75, smoothstep(0.72, 0.76, n) * 0.35 * far);
	float edge = near + 0.16 * sin(TIME * 1.1 + at.x * 0.4 + n * 4.0) * near;
	c = mix(c, foam, smoothstep(0.80, 0.88, edge + (n - 0.5) * 0.22));
	ALBEDO = c;
	ROUGHNESS = 0.4;
	EMISSION = mix(shallow, foam, smoothstep(0.6, 0.8, n)) * glow * (0.35 + 0.65 * n);
	NORMAL = normalize((VIEW_MATRIX * vec4((n - 0.5) * 0.5, 1.0, (wave(p + 9.0) - 0.5) * 0.5, 0.0)).xyz);
}
