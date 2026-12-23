shader_type canvas_item;
// The loose bits of BngStorm. Where a bit is follows from where it started, how fast and when: nothing is sent while it flies.
render_mode skip_vertex_transform;
uniform float now;            // step
uniform vec2 cells;           // turns, kinds
uniform float side;           // px of a cell on the screen
uniform float pixel;          // px of one pixel; 0: smooth
uniform vec3 embers[4] : source_color;
varying float gone;
varying vec4 tint;

void vertex() {
	// the storm is top level, so this is the transform of the bit alone: speed, (birth, fall), start
	vec2 v = MODEL_MATRIX[0].xy;
	vec2 birth = MODEL_MATRIX[1].xy;
	float t = max(now - birth.x, 0.0);
	vec4 d = INSTANCE_CUSTOM;     // kind, turn at the start, turns a step, how long it lives
	vec2 p = MODEL_MATRIX[3].xy + v * t + vec2(0.0, 0.5 * birth.y * t * t);
	vec2 way = v + vec2(0.0, birth.y * t);
	float turn = d.y + d.z * t;
	if (d.z > 50.0) {             // sparks and drops look where they fly
		turn = atan(way.y, way.x) / TAU * cells.x;
	}
	float old = t / max(d.w, 1.0);
	tint = COLOR;
	if (COLOR.a < 0.6) {          // sparks cool down
		tint = vec4(embers[int(clamp(old * 4.0, 0.0, 3.0))], 1.0);
	}
	gone = now < birth.x || old >= 1.0 ? 1.0 : 0.0;
	vec2 corner = (UV - 0.5) * side;
	float column = 0.0;
	if (pixel > 0.0) {
		column = mod(floor(turn + 0.5), cells.x);
		p = floor(p / pixel + 0.5) * pixel;
	} else {
		float a = turn / cells.x * TAU;
		corner = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * corner;
		tint.a *= smoothstep(1.0, 0.94, old);
	}
	UV = (vec2(column, d.x) + UV) / cells;
	VERTEX = p + corner * (1.0 - gone);
}

void fragment() {
	COLOR = texture(TEXTURE, UV) * tint;
	if (gone > 0.5) {
		discard;
	}
}
