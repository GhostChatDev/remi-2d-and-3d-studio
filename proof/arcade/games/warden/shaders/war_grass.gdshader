shader_type spatial;
// Blades of grass that lean in the wind and step aside for the hero.
render_mode cull_disabled, diffuse_burley, specular_disabled;

uniform vec3 war_hero = vec3(0.0, -100.0, 0.0);
uniform float war_wind = 0.2;      // 0 still .. 1 storm

varying float up;

void vertex() {
	up = UV.y;
	vec3 at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float t = TIME * (1.2 + 2.6 * war_wind) + at.x * 0.35 + at.z * 0.22;
	vec3 lean = vec3(sin(t) + 0.4 * sin(t * 2.7), 0.0, cos(t * 0.8)) * (0.05 + 0.13 * war_wind);
	lean.x += 0.16 * war_wind;
	vec3 off = at - war_hero;
	float near = 1.0 - smoothstep(0.2, 0.95, length(off));
	lean += normalize(vec3(off.x, 0.0, off.z) + vec3(0.001)) * near * 0.35;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz + lean * up;
	world.y -= near * 0.12 * up;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
}

void fragment() {
	vec3 own = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = own * mix(0.55, 1.25, up);
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}

void light() {
	float raw = clamp(dot(NORMAL, LIGHT) * 0.6 + 0.4, 0.0, 1.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * raw * ATTENUATION / PI;
}
