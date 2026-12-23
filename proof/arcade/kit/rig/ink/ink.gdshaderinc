// Ink and light: what every drawn surface shares. No lamp of the engine is asked: one key light for each picture, chosen like a painter does.
uniform vec3 key = vec3(-0.45, 0.72, 0.52);              // the way to the light, in the world
uniform vec3 back_key = vec3(0.85, 0.35, -0.45);         // the way to the light behind
uniform vec4 back_colour : source_color = vec4(1.0, 0.93, 0.74, 1.0);
uniform float back_much : hint_range(0.0, 1.0) = 1.0;
uniform vec4 ink_colour : source_color = vec4(0.055, 0.035, 0.075, 1.0);
uniform float turn_at = 0.10;                            // where light turns to shade
uniform float black_at = -0.42;                          // where shade turns to ink
uniform float black_much : hint_range(0.0, 1.0) = 1.0;
uniform float drawing = 0.0;                             // the number of this drawing: lines tremble from one to the next
uniform vec4 bars_a[24];                                 // limbs as round bars, for the shadow they throw: one end and how thick
uniform vec4 bars_b[24];
uniform int bars = 0;
uniform vec4 flash_colour : source_color = vec4(1.0);
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float swap : hint_range(0.0, 1.0) = 0.0;         // the one picture of a great blow: black and paper only

varying vec3 at_world;
varying vec3 n_world;

float hash1(float p) {
	return fract(sin(p * 127.1) * 43758.5453);
}

float grain1(float x) {
	float i = floor(x);
	float f = x - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(hash1(i), hash1(i + 1.0), f);
}

// A hard edge, as smooth as a pen: 0 below, 1 above, one pixel between.
float cut(float v) {
	return clamp(v / clamp(fwidth(v), 1e-5, 0.30) + 0.5, 0.0, 1.0);        // where two pictures meet the step is no edge
}

// The same for the edge of a tone: where a flat place lies right at the threshold it must not crumble.
float turn(float v) {
	return clamp(v / clamp(fwidth(v), 0.006, 0.30) + 0.5, 0.0, 1.0);
}

// A line of half width w at the distance d from its middle: never thinner than a pen (one pixel), or not there at all.
float pen(float w, float d) {
	float px = max(fwidth(d), 1e-5);
	return w < px * 0.30 ? 0.0 : clamp((max(w, px * 0.55) - d) / px + 0.5, 0.0, 1.0);
}

// Spikes along the edge of a black place, as a brush leaves them: 0..1.
float spikes(float s, float often) {
	float x = s * often + grain1(s * often * 0.37) * 1.3;
	float i = floor(x);
	float f = abs(fract(x) - 0.5) * 2.0;
	float group = smoothstep(0.42, 0.62, grain1(s * often * 0.17 + 5.0));
	return pow(1.0 - f, 1.6) * (0.35 + 0.65 * hash1(i + 3.0)) * group * (1.0 - smoothstep(0.10, 0.22, fwidth(x)));
}

// How far a place is from the edge of the shadow that the limbs throw, metres: < 0 in the shadow.
float thrown(vec3 p, vec3 way) {
	float best = 0.015;                      // no more than that: where a limb stops being asked there must be no step
	for (int i = 0; i < bars; i++) {
		vec3 a = bars_a[i].xyz;
		float r = bars_a[i].w;
		vec3 d = bars_b[i].xyz - a;
		vec3 w = a - p;
		float dd = dot(d, d) + 1e-6;
		// not the shadow of the limb this place belongs to
		float u0 = clamp(-dot(w, d) / dd, 0.0, 1.0);
		if (length(w + d * u0) < r * 1.75 + 0.012) {
			continue;
		}
		float b = dot(d, way);
		float wd = dot(w, d);
		float ww = dot(w, way);
		float den = dd - b * b;
		float u = den > 1e-5 ? clamp((b * ww - wd) / den, 0.0, 1.0) : 0.0;
		float t = ww + b * u;
		if (t < r) {
			continue;
		}
		best = min(best, length(w + d * u - way * t) - r * 0.92);
	}
	return best;
}

vec3 finish(vec3 c) {
	c = mix(c, flash_colour.rgb, flash);
	// one drawing of a great blow has two tones only
	float bright = dot(c, vec3(0.30, 0.55, 0.15));
	c = mix(c, mix(vec3(0.006, 0.003, 0.009), vec3(0.95, 0.88, 0.72), cut(bright - 0.16)), swap);
	return c;
}
