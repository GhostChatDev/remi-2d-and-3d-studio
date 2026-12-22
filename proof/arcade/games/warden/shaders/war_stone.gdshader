shader_type spatial;
// Everything that does not move: stone, earth, plants. Flat faces, light in two steps, coloured shadows, moss on what looks up.
render_mode diffuse_burley, cull_back;

uniform vec4 shadow_tint : source_color = vec4(0.30, 0.33, 0.46, 1.0);
uniform float wet : hint_range(0.0, 1.0) = 0.0;       // the storm makes stone dark and shiny
uniform vec4 moss : source_color = vec4(0.36, 0.45, 0.22, 1.0);

varying vec3 at;
varying vec3 way;

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float cloud(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y);
	float b = mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y);
	return mix(a, b, f.z);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 own = pow(COLOR.rgb, vec3(2.2));
	vec3 c = own;
	float big = cloud(at * 0.45);
	float small = cloud(at * 3.1);
	c *= 0.86 + 0.20 * big + 0.10 * (small - 0.5);
	float mossy = 0.8 * COLOR.a * smoothstep(0.55, 0.85, way.y) * smoothstep(0.30, 0.62, big + 0.25 * small);
	c = mix(c, moss.rgb * (0.8 + 0.4 * small), mossy * 0.8);
	if (UV.y > 0.0 && abs(way.y) < 0.5) {
		// courses of stone, drawn; they fade with the distance so that they do not flicker
		float along = abs(way.x) > abs(way.z) ? at.z : at.x;
		float row = floor(at.y / 0.52);
		vec2 g = vec2(fract(along / 1.15 + 0.5 * mod(row, 2.0) + 0.13 * hash(vec3(row, 3.0, 1.0))), fract(at.y / 0.52));
		float gap = min(min(g.x, 1.0 - g.x) * 1.15, min(g.y, 1.0 - g.y) * 0.52);
		float fade = 1.0 - smoothstep(18.0, 42.0, -VERTEX.z);
		c *= 1.0 - 0.34 * (1.0 - smoothstep(0.012, 0.045, gap)) * fade * UV.y;
		c *= 1.0 + 0.10 * (hash(vec3(floor(along / 1.15 + 0.5 * mod(row, 2.0) + 0.13 * hash(vec3(row, 3.0, 1.0))), row, 5.0)) - 0.5) * UV.y;
	}
	c *= mix(1.0, 0.62, wet);
	ALBEDO = c;
	ROUGHNESS = mix(0.95, 0.35, wet);
	SPECULAR = mix(0.1, 0.5, wet);
	EMISSION = own * UV.x * (0.85 + 0.15 * sin(TIME * 1.3 + at.x + at.z));
}

void light() {
	float raw = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float drawn = smoothstep(0.46, 0.56, raw) * 0.70 + smoothstep(0.70, 0.92, raw) * 0.30;
	float lit = drawn * ATTENUATION;
	DIFFUSE_LIGHT += mix(shadow_tint.rgb * 0.55 * ATTENUATION, vec3(1.0), lit) * LIGHT_COLOR / PI;
	vec3 h = normalize(VIEW + LIGHT);
	SPECULAR_LIGHT += LIGHT_COLOR * pow(max(dot(NORMAL, h), 0.0), 48.0) * wet * 0.02 * ATTENUATION;
}
