shader_type spatial;
// The loose bits of a blast in 3D. Where one is follows from how it was thrown and when: it flies, hops once and lies on the floor.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D sheet : source_color, filter_linear_mipmap;
uniform float rows;
uniform float turns;
uniform float now;            // step
uniform float life;           // steps
uniform float fall;           // metres a step and step
uniform float ground;         // how high the floor is
uniform float side;           // metres of a cell
uniform float ball;           // metres from the middle of the blast to its edge
uniform vec3 embers[8] : source_color;
varying vec4 tint;
varying flat float row;

void vertex() {
	vec3 v = MODEL_MATRIX[0].xyz;                    // the bit alone: its speed, and where it starts
	vec3 p = MODEL_MATRIX[3].xyz;
	float base = ground + side * 0.12;
	float t = now;
	float turn = INSTANCE_CUSTOM.y + INSTANCE_CUSTOM.z * t;
	float down = (v.y + sqrt(max(v.y * v.y + 2.0 * fall * (p.y - base), 0.0))) / fall;          // when it comes down
	vec3 way = v - vec3(0.0, fall * t, 0.0);
	if (t < down) {
		p += v * t - vec3(0.0, 0.5 * fall * t * t, 0.0);
	} else {
		float hop = 0.35 * (fall * down - v.y);
		float u = min(t - down, 2.0 * hop / fall);
		p += v * down + vec3(v.x, 0.0, v.z) * 0.4 * u;
		p.y = base + hop * u - 0.5 * fall * u * u;
		way = vec3(v.x, 0.0, v.z);
		turn = INSTANCE_CUSTOM.y + INSTANCE_CUSTOM.z * (down + u);
	}
	float old = t / (life * INSTANCE_CUSTOM.w);
	row = floor(INSTANCE_CUSTOM.x + 0.5);
	tint = COLOR;
	float a = turn * TAU;
	if (COLOR.a < 0.5) {                             // sparks look where they fly and cool down
		vec3 seen = mat3(VIEW_MATRIX) * way;
		a = atan(seen.y, seen.x);
		old *= 1.6;
		tint = vec4(embers[int(clamp(old * 6.0 + 1.0, 0.0, 6.0))], 1.0);
	}
	tint.a *= smoothstep(1.0, 0.9, old);
	vec3 off = (VIEW_MATRIX * vec4(p - NODE_POSITION_WORLD - vec3(0.0, ball * 0.5, 0.0), 0.0)).xyz;
	tint.a *= off.z > 0.0 ? 1.0 : max(smoothstep(0.7, 0.9, length(off.xy) / ball), smoothstep(life * 0.5, life * 0.7, t));          // behind the fire
	vec2 corner = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * side * step(old, 1.0);
	MODELVIEW_MATRIX = VIEW_MATRIX;
	MODELVIEW_MATRIX[3] = vec4((VIEW_MATRIX * vec4(p, 1.0)).xyz, 1.0);
	MODELVIEW_MATRIX[0] = vec4(1.0, 0.0, 0.0, 0.0);
	MODELVIEW_MATRIX[1] = vec4(0.0, 1.0, 0.0, 0.0);
	MODELVIEW_MATRIX[2] = vec4(0.0, 0.0, 1.0, 0.0);
	VERTEX = vec3(corner, 0.0);
	UV = (vec2(0.0, row) + UV) / vec2(turns, rows);
}

void fragment() {
	vec4 c = texture(sheet, UV) * tint;
	ALBEDO = c.rgb;
	ALPHA = c.a;
}
