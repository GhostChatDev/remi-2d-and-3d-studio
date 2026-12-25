shader_type canvas_item;
render_mode unshaded;
// What a blow leaves in the air: air. It has no colour of its own. Many fine rings of light lie beside each other, as if somebody had cut through it and it closes again: brightest at the edge that was
// cut last, a breath of shade between them, nothing at all towards his hand. It flashes up, tears into single hairs from its old end, and is gone.
// UV.x: 0 where the blow began, 1 at the point; UV.y: 0 towards the hand, 1 at the point. UV.x of 2 to 3: the pencil itself once more, as a breath.

uniform vec4 edge : source_color = vec4(0.23, 0.21, 0.27, 1.0);       // PntSmear sets these three; this one paints without colour
uniform vec4 blade : source_color = vec4(0.90, 0.47, 0.16, 1.0);
uniform vec4 band : source_color = vec4(1.0, 0.80, 0.50, 1.0);
uniform vec4 light : source_color = vec4(1.0, 0.95, 0.86, 1.0);       // of the place
uniform float old : hint_range(0.0, 1.0) = 0.0;
uniform float dark : hint_range(0.0, 1.0) = 0.0;
uniform float weight = 2.0;

float grain(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7)), dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7)), dot(i + vec2(1.0), vec2(127.1, 311.7)))) * 43758.5);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void fragment() {
	float heavy = clamp((weight - 1.0) / 3.0, 0.0, 1.0);
	vec3 white = mix(vec3(1.0), light.rgb, 0.45);                                             // only the light of the place is in it
	if (UV.x > 1.5) {
		COLOR = vec4(white, 0.16 * (1.0 - old) * smoothstep(0.3, 0.8, grain(vec2(UV.x * 40.0, UV.y * 6.0))) * COLOR.a);
	} else {
		float x = clamp(UV.x, 0.0, 1.0);
		float y = UV.y + 0.020 * (grain(vec2(x * 6.0, 3.0)) - 0.5);
		float inner = mix(0.80, 0.22 - 0.14 * heavy, smoothstep(0.0, 0.85, x));                  // a sickle: a hair at its old end, broad where the pencil is
		float in_ = clamp((y - inner) / (0.965 - inner), 0.0, 1.0);                              // 0 its inner rim, 1 the edge that cuts
		float inside = step(inner, y) * (1.0 - smoothstep(0.955, 0.975, y));

		float fine = grain(vec2(x * 2.2, in_ * 15.0 + 3.0));                                      // rings, no two alike, each fades in and out along its way
		float finer = grain(vec2(x * 3.6 + 5.0, in_ * 38.0));
		float rings = smoothstep(0.52, 0.86, fine) * 0.60 + smoothstep(0.60, 0.90, finer) * 0.40;
		float shade = smoothstep(0.52, 0.20, fine) * smoothstep(0.35, 0.7, in_);

		float body = pow(in_, 1.4) * 0.40;                                                       // the pressed air itself, hardly there
		float cut = smoothstep(0.84 - 0.07 * heavy, 0.965, in_);                                  // the edge: a clean flash
		float head = smoothstep(0.35, 1.0, x);
		float flash = 1.0 - smoothstep(0.0, 0.45, old);
		float a = body * (0.55 + 0.45 * head) + rings * smoothstep(0.05, 0.6, in_) * (0.30 + 0.45 * head) + cut * (0.52 + 0.48 * head) * (0.45 + 0.55 * flash);

		float torn = grain(vec2(x * 3.0 + 2.0, y * 52.0));                                        // it tears into hairs, the old end first
		float gone = old * (1.45 - 0.6 * x) + 0.55 * (1.0 - smoothstep(0.0, 0.30, x));
		a *= smoothstep(gone - 0.16, gone + 0.16, torn * 0.85 + 0.12);
		vec3 c = mix(white, vec3(0.16, 0.18, 0.24), shade * 0.70 * (1.0 - cut));
		a = max(a, shade * 0.30 * (0.35 + 0.65 * head) * (1.0 - old));
		c = mix(c, c * vec3(0.62, 0.62, 0.80), dark);
		a *= inside * smoothstep(0.0, 0.06, x) * (1.0 - smoothstep(0.95, 1.0, x) * 0.6);
		COLOR = vec4(c, clamp(a, 0.0, 0.94) * COLOR.a * (1.0 - smoothstep(0.80, 1.0, old)));
	}
}
