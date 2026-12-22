shader_type spatial;
// Rain, or embers that rise: many small quads that wrap around in a box, moved by the clock of the fight and by nothing else.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform float clock = 0.0;
uniform float dim = 0.0;
uniform vec3 box = vec3(16.0, 9.0, 16.0);
uniform vec3 fall = vec3(0.6, -13.0, 0.3);           // metres a second
uniform vec2 size = vec2(0.010, 0.50);
uniform float wander = 0.0;
uniform vec4 color : source_color = vec4(0.55, 0.68, 0.85, 0.35);

varying float life;

void vertex() {
	vec3 seed = INSTANCE_CUSTOM.xyz;
	float speed = 0.75 + 0.5 * INSTANCE_CUSTOM.w;
	vec3 p = fract(seed + fall * speed * clock / box);
	life = p.y;
	p = (p - vec3(0.5, 0.0, 0.5)) * box;
	p.x += sin(clock * (0.8 + seed.z) + seed.x * 40.0) * wander;
	p.z += cos(clock * (0.7 + seed.x) + seed.y * 40.0) * wander;
	vec3 along = normalize(fall);
	vec3 view = normalize(INV_VIEW_MATRIX[3].xyz - p);
	vec3 across = normalize(cross(along, view));
	if (wander > 0.0) {
		along = INV_VIEW_MATRIX[1].xyz;
		across = INV_VIEW_MATRIX[0].xyz;
	}
	VERTEX = p + across * VERTEX.x * size.x + along * VERTEX.y * size.y;
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float a = wander > 0.0 ? smoothstep(1.0, 0.2, length(q)) : (1.0 - q.y * q.y) * (1.0 - abs(q.x));
	ALBEDO = color.rgb * (1.0 - dim * 0.7);
	ALPHA = a * color.a * (wander > 0.0 ? smoothstep(0.0, 0.1, life) * smoothstep(1.0, 0.4, life) : 1.0);
}
