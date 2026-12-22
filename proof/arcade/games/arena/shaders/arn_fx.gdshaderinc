// Shapes of all sparks, drawn by maths. INSTANCE_CUSTOM: x shape, y a number of its own, z how far it is through its life.

varying flat vec3 mark;
varying vec4 tint;

void vertex() {
	mark = INSTANCE_CUSTOM.xyz;
	tint = COLOR;
}

float shape_of(vec2 q, out float white) {
	float r = length(q);
	float a = atan(q.y, q.x);
	int kind = int(mark.x + 0.5);
	white = 0.0;
	if (kind == 0) {                                  // soft light
		float s = max(0.0, 1.0 - r);
		white = s * s * s;
		return s * s;
	}
	if (kind == 1) {                                  // spark: a thin drop of light along x
		float s = max(0.0, 1.0 - abs(q.x)) * smoothstep(1.0, 0.0, abs(q.y) / max(0.05, 0.5 + 0.5 * q.x));
		white = s;
		return min(1.0, s * 1.8);
	}
	if (kind == 2) {                                  // star of a blow: long and short rays
		float n = 5.0 + floor(mark.y * 3.0);
		float ray = pow(abs(cos(a * n * 0.5 + mark.y * 6.0)), 14.0);
		float small = pow(abs(cos(a * n + mark.y * 9.0)), 10.0) * 0.55;
		float reach = 0.17 + 0.83 * max(ray, small) * (1.0 - 0.35 * mark.z);
		float s = smoothstep(reach, reach * 0.35, r);
		white = smoothstep(0.62, 0.25, r / reach) * (1.0 - mark.z);
		return s;
	}
	if (kind == 3) {                                  // ring
		float thick = mix(0.11, 0.025, mark.z);
		float s = smoothstep(thick, 0.0, abs(r - 0.90 + thick));
		white = s * 0.4;
		return s;
	}
	if (kind == 6) {                                  // guard: a plate of light with six edges
		vec2 h = abs(q);
		float six = max(h.x * 0.866 + h.y * 0.5, h.y);
		float edge = smoothstep(0.10, 0.0, abs(six - 0.82));
		vec2 g = q * 4.2;
		vec2 row = vec2(g.x + 0.5 * mod(floor(g.y), 2.0), g.y);
		float net = smoothstep(0.36, 0.5, max(abs(fract(row.x) - 0.5), abs(fract(row.y) - 0.5)));
		white = edge * 0.7;
		return step(six, 0.9) * (edge + net * 0.30 * (1.0 - r) + 0.04);
	}
	if (kind == 7) {                                  // half ring: a guarded blow slides off
		float s = smoothstep(0.14, 0.0, abs(r - 0.8)) * smoothstep(-0.1, 0.8, q.x);
		white = s * 0.5;
		return s;
	}
	if (kind == 10) {                                 // the core of a blow: a hot point with a soft edge, a little ragged
		float edge = 0.62 + 0.16 * sin(a * 5.0 + mark.y * 20.0) * sin(a * 3.0 + mark.y * 7.0);
		white = smoothstep(edge, edge * 0.35, r) * 1.3;
		return smoothstep(1.0, edge * 0.7, r);
	}
	if (kind == 11) {                                 // needle: thickest near its beginning, pointed at both ends
		float along = q.x * 0.5 + 0.5;
		float wide = smoothstep(0.0, 0.22, along) * (1.0 - along);
		float s = smoothstep(1.0, 0.25, abs(q.y) / max(wide, 0.02));
		white = s * (1.0 - mark.z) * 0.9;
		return s;
	}
	if (kind == 12) {                                 // a thin ring that breaks up as it grows
		float thick = mix(0.07, 0.02, mark.z);
		float s = smoothstep(thick, 0.0, abs(r - 0.92));
		white = s * 0.5;
		return s * (1.0 - mark.z * smoothstep(0.2, 0.7, sin(a * 4.0 + mark.y * 30.0) * 0.5 + 0.5));
	}
	return 0.0;
}
