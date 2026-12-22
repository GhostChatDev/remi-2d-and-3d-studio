shader_type spatial;
// Things that flow: 0 the sea, 1 molten metal, 2 a stream of molten metal that falls, 3 steam.
render_mode cull_disabled;

uniform int kind = 0;
uniform float clock = 0.0;
uniform float dim = 0.0;
uniform vec4 deep : source_color = vec4(0.02, 0.09, 0.13, 1.0);
uniform vec4 light : source_color = vec4(1.0, 0.55, 0.3, 1.0);
uniform vec3 sun = vec3(0.42, 0.075, -0.90);

varying vec3 at;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = at.xz;
	vec3 shine = vec3(0.0);
	vec3 c = vec3(0.0);
	float a = 1.0;
	if (kind == 0) {
		float far = length(p - CAMERA_POSITION_WORLD.xz);
		float t = clock;
		float w1 = noise(vec2(p.x * 0.55 + t * 0.35, p.y * 1.1 - t * 0.5));
		float w2 = noise(vec2(p.x * 1.9 - t * 0.6, p.y * 3.3 + t * 0.8));
		float w3 = noise(vec2(p.x * 0.10, p.y * 0.35 + t * 0.12));
		vec2 slope = vec2(w1 - 0.5, w2 - 0.5) * mix(0.55, 0.16, smoothstep(8.0, 60.0, far));
		vec3 n = normalize(vec3(slope.x, 1.0, slope.y));
		vec3 look = normalize(at - CAMERA_POSITION_WORLD);
		vec3 back = reflect(look, n);
		float rim = pow(1.0 - max(dot(-look, n), 0.0), 4.0);
		c = deep.rgb * (0.7 + 0.6 * w3);
		vec3 sky = mix(light.rgb, vec3(0.16, 0.18, 0.34), smoothstep(0.0, 0.5, back.y));
		float glint = pow(max(dot(back, normalize(sun)), 0.0), 60.0);
		float path = pow(max(dot(normalize(vec3(look.x, 0.0, look.z)), normalize(vec3(sun.x, 0.0, sun.z))), 0.0), 40.0);
		shine = c + sky * rim * 0.62 + light.rgb * (glint * 1.5 + path * smoothstep(0.58, 0.75, w2 * 0.6 + w1 * 0.4) * 0.8);
		shine += vec3(0.65, 0.7, 0.75) * smoothstep(0.70, 0.78, w1) * smoothstep(12.0, 5.0, max(abs(p.x), abs(p.y))) * 0.35;
	} else if (kind == 1) {
		float n1 = noise(p * 0.55 + vec2(clock * 0.22, 0.0));
		float n2 = noise(p * 1.7 + vec2(clock * 0.4, clock * 0.11));
		float crust = smoothstep(0.42, 0.62, n1 * 0.65 + n2 * 0.35);
		shine = mix(vec3(2.2, 0.75, 0.13), vec3(0.16, 0.022, 0.008), crust);
	} else if (kind == 2) {
		float n1 = noise(vec2(UV.x * 7.0, at.y * 1.4 + clock * 7.0));
		float core = 1.0 - pow(abs(UV.x * 2.0 - 1.0), 2.0);
		shine = mix(vec3(1.6, 0.35, 0.05), vec3(2.6, 1.7, 0.7), core * (0.5 + 0.5 * n1));
	} else {
		vec2 q = UV * 2.0 - 1.0;
		float n1 = noise(vec2(q.x * 1.6 + at.x, q.y * 1.3 + clock * 0.7)) * 0.6 + noise(vec2(q.x * 3.7, q.y * 3.0 + clock * 1.3)) * 0.4;
		a = smoothstep(0.35, 0.8, n1) * smoothstep(1.0, 0.1, abs(q.x)) * smoothstep(1.0, 0.0, abs(q.y)) * 0.34;
		shine = light.rgb;
	}
	ALBEDO = vec3(0.0);
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
	EMISSION = shine * (1.0 - dim * 0.9);
	ALPHA = a;
}
