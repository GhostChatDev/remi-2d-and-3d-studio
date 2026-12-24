shader_type canvas_item;
render_mode blend_add;
// Light in the air. COLOR: r by chance, g power, b kind: 0 a round shine, 0.35 a window with a round top, 0.5 a square one, 1 the sun in slanting shafts over the whole picture.
uniform float clock = 0.0;
uniform vec3 colour = vec3(1.0, 0.68, 0.32);
uniform vec3 sun_colour = vec3(1.0, 0.85, 0.6);
uniform vec2 sun = vec2(500.0, 300.0);
uniform vec2 view = vec2(1920.0, 1080.0);
uniform vec2 scroll = vec2(0.0);
uniform float power = 0.0;                  // of the lamps
uniform float shafts = 0.0;
uniform float still = 0.0;                  // calm mode: no flicker
varying vec4 own;
varying vec2 px;

void vertex() {
	own = COLOR;
	px = VERTEX;
}

float ray(float a) {
	return 0.5 + 0.5 * sin(a * 23.0 + 0.9 * sin(a * 9.0 + clock * 0.05) + clock * 0.06) * sin(a * 41.0 - clock * 0.045 + 1.3);
}

void fragment() {
	if (own.b > 0.75) {
		vec2 d = px - sun;
		float a = atan(d.x, d.y);
		float far = length(d) / view.y;
		float s = smoothstep(0.42, 0.95, ray(a)) * smoothstep(0.10, 0.45, far) * (1.0 - smoothstep(0.7, 1.7, far)) * smoothstep(0.0, 0.35, d.y / view.y);
		COLOR = vec4(sun_colour * s * shafts, 1.0);
	} else {
		vec2 q = UV * 2.0 - 1.0;
		float beat = 1.0 - (1.0 - still) * 0.07 * (1.0 + sin(clock * 9.0 + own.r * 50.0) * sin(clock * 5.3 + own.r * 20.0));
		float r = length(q);
		float round_ = own.b < 0.42 && q.y < -0.1 ? sqrt(max(1.0 - pow((q.y + 0.1) / 0.9, 2.0), 0.004)) : 1.0;
		float s = own.b > 0.25 ? 1.0 - smoothstep(0.55, 1.0, max(abs(q.x) / round_, own.b < 0.42 ? q.y : abs(q.y))) : 0.34 * exp(-r * r * 5.0) + 0.6 * exp(-r * r * 60.0);
		COLOR = vec4(colour * s * own.g * power * beat * (1.0 - smoothstep(0.75, 1.0, r * (1.0 - step(0.25, own.b)))), 1.0);
	}
}
