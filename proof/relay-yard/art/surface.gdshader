shader_type spatial;
// One shader for every style's surfaces. The mesh gives the colour (vertex colours).
uniform float bands = 0.0;          // 0 = smooth light, 2-4 = cartoon steps
uniform float rough = 0.9;
uniform float gloss = 0.0;
uniform float rim = 0.0;
uniform vec3 rim_color : source_color = vec3(1.0, 0.85, 0.7);
uniform float rim_glow = 0.0;       // neon: the edge shines by itself
uniform float grain = 0.0;          // paint / paper / stone texture, by position in the world
uniform float grain_size = 6.0;
uniform float bump = 0.0;           // clay: soft dents
uniform float saturation = 1.0;
uniform float value = 1.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform float tint_amount = 0.0;
uniform float snap = 0.0;           // old console: vertices jump on a grid of this many steps
varying vec3 world_pos;
varying vec3 base;
varying float upright;

float hash(vec3 p) { p = fract(p * 0.3183 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float noise(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	base = pow(COLOR.rgb, vec3(2.2));
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	if (snap > 0.0) clip.xy = floor(clip.xy / clip.w * snap + 0.5) / snap * clip.w;
	POSITION = clip;  // always set: a POSITION written only inside an if draws nothing
}

void fragment() {
	vec3 c = base;
	float n = noise(world_pos * grain_size) * 0.6 + noise(world_pos * grain_size * 2.7) * 0.4;
	c *= 1.0 + (n - 0.5) * 2.0 * grain;
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, saturation) * value;
	c = mix(c, tint * (0.4 + dot(c, vec3(0.6))), tint_amount);
	ALBEDO = max(c, vec3(0.0));
	if (bump > 0.0) {
		vec3 p = world_pos * grain_size;
		vec3 d = vec3(noise(p + vec3(0.2, 0, 0)), noise(p + vec3(0, 0.2, 0)), noise(p + vec3(0, 0, 0.2))) - noise(p);
		NORMAL = normalize(NORMAL - (VIEW_MATRIX * vec4(d, 0.0)).xyz * bump);
	}
	ROUGHNESS = rough;
	SPECULAR = gloss;
	// Flat ground seen from low down is all "rim": keep the edge light for upright shapes.
	upright = 1.0 - smoothstep(0.35, 0.85, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
	EMISSION = rim_color * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5) * rim_glow * upright;
}

void light() {
	float d = dot(NORMAL, LIGHT);
	float k = clamp(d, 0.0, 1.0) * ATTENUATION;
	if (bands > 0.0) {
		k = clamp(d * 0.5 + 0.5, 0.0, 1.0) * ATTENUATION;
		k = floor(k * bands + 0.45) / bands;
		k = max(0.0, k * 1.15 - 0.15);
	}
	DIFFUSE_LIGHT += k * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	float shine = pow(clamp(dot(NORMAL, h), 0.0, 1.0), mix(160.0, 6.0, ROUGHNESS));
	SPECULAR_LIGHT += shine * SPECULAR_AMOUNT * LIGHT_COLOR * ATTENUATION * gloss * mix(2.0, 0.25, ROUGHNESS);  // rough = a wide but weak shine
	SPECULAR_LIGHT += 0.25 * rim * upright * rim_color * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * clamp(d + 0.4, 0.0, 1.0) * LIGHT_COLOR * ATTENUATION;
}
