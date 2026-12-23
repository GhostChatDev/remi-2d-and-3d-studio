// What skin, cloth, hair and eyes of a RigFlesh share: the light of the place, a flash when hit, dust.
// The renderer adds a light with shadows AFTER the gamma, on a picture of 8 bits: two lights would count too much and wash out. So every light is
// worked out here, in true (linear) light: fragment() shows what comes from sky, floor and the two edge lights; light() adds exactly what is
// missing to "all of that and the main light", so the sum on the screen is the true one. The one light with a shadow in the scene must point like key_way.
uniform vec4 flash_color : source_color = vec4(1.0);
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 rim_color : source_color = vec4(0.75, 0.85, 1.0, 1.0);
uniform float rim : hint_range(0.0, 2.0) = 0.55;
uniform vec4 tint : source_color = vec4(1.0);
uniform float dust : hint_range(0.0, 1.0) = 0.0;
uniform float sweat : hint_range(0.0, 1.0) = 0.0;
uniform vec4 dust_color : source_color = vec4(0.42, 0.36, 0.29, 1.0);

uniform vec3 key_way = vec3(-0.60, 0.62, 0.50);          // to the light, in the world
uniform vec3 key_color = vec3(3.6, 3.25, 2.75);
uniform vec3 rim_a_way = vec3(0.62, 0.45, -0.64);
uniform vec3 rim_a_color = vec3(0.9, 1.9, 3.4);
uniform vec3 rim_b_way = vec3(-0.75, 0.25, -0.62);
uniform vec3 rim_b_color = vec3(3.0, 1.15, 0.35);
uniform vec3 sky_color = vec3(0.16, 0.21, 0.30);
uniform vec3 floor_color = vec3(0.20, 0.13, 0.085);
uniform vec3 back_color = vec3(0.55, 0.26, 0.11);        // what stands bright behind them, seen in wet and polished things
uniform float exposure = 1.0;
uniform vec4 caps_a[32];                                 // limbs of everybody near: place and radius
uniform vec4 caps_b[32];
uniform int caps = 0;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float grain(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Turns the normal by the slope of a height (metres for one unit of uv), without tangents in the mesh.
vec3 bumped(vec3 n, vec3 at, vec2 uv, vec2 slope) {
	vec3 px = dFdx(at);
	vec3 py = dFdy(at);
	vec3 a = cross(py, n);
	vec3 b = cross(n, px);
	float d = dot(px, a);
	vec3 g = sign(d) * (dot(slope, dFdx(uv)) * a + dot(slope, dFdy(uv)) * b);
	return normalize(abs(d) * n - g + n * 1e-9);
}

vec3 to_line(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

vec3 to_screen(vec3 c) {
	return mix(c * 12.92, 1.055 * pow(max(c, vec3(1e-6)), vec3(1.0 / 2.4)) - 0.055, step(0.0031308, c));
}

// Light of the scene -> what the screen shows, 0..1: a curve like film, bright colours go to white and do not turn hue.
vec3 film(vec3 x) {
	x *= exposure;
	x = vec3(dot(x, vec3(0.59719, 0.35458, 0.04823)), dot(x, vec3(0.07600, 0.90834, 0.01566)), dot(x, vec3(0.02840, 0.13383, 0.83777)));
	x = (x * (x + 0.0245786) - 0.000090537) / (x * (0.983729 * x + 0.4329510) + 0.238081);
	x = vec3(dot(x, vec3(1.60475, -0.53108, -0.07367)), dot(x, vec3(-0.10208, 1.10813, -0.00605)), dot(x, vec3(-0.00327, -0.07276, 1.07602)));
	return to_screen(clamp(x, 0.0, 1.0));
}

// What light() must give so that the screen shows `all` where it has shown `before`.
vec3 missing(vec3 all, vec3 before) {
	return to_line(clamp(film(all) - film(before), 0.0, 1.0));
}

float shine(float nh, float nl, float nv, float rough) {
	float a = rough * rough;
	float d = nh * nh * (a * a - 1.0) + 1.0;
	float vis = 0.5 / max(mix(2.0 * nl * nv, nl + nv, a), 0.02);
	return min(a * a / (3.14159 * d * d) * vis * nl, 40.0);
}

float ggx(vec3 n, vec3 view, vec3 light, float rough, float f0) {
	vec3 h = normalize(view + light);
	float f = f0 + (1.0 - f0) * pow(1.0 - max(dot(view, h), 0.0), 5.0);
	return f * shine(max(dot(n, h), 0.0), max(dot(n, light), 0.0), max(dot(n, view), 0.05), rough);
}

// What a wet or polished thing sees in this direction: a dark sky, a band of light behind the fighters, the big main lamp, the floor.
vec3 seen(vec3 d, float rough) {
	float soft = 0.06 + rough * 0.9;
	vec3 c = mix(floor_color, sky_color * 1.6, smoothstep(-soft, soft, d.y));
	c += back_color * exp(-pow((d.y - 0.10) / (0.10 + rough * 0.5), 2.0)) * (0.55 - 0.45 * d.z);
	c += rim_a_color * 0.30 * smoothstep(0.80 - rough * 0.8, 0.98, dot(d, normalize(rim_a_way)));
	c += rim_b_color * 0.30 * smoothstep(0.80 - rough * 0.8, 0.98, dot(d, normalize(rim_b_way)));
	return c;
}

// How open a place is to the sky when arms, legs and the other fighter stand around it. Cheap enough for every point of a body.
float room(vec3 at, vec3 n) {
	float open = 1.0;
	for (int i = 0; i < caps; i++) {
		vec3 a = caps_a[i].xyz;
		vec3 ba = caps_b[i].xyz - a;
		float r = caps_a[i].w;
		vec3 d = a + ba * clamp(dot(at - a, ba) / dot(ba, ba), 0.0, 1.0) - at;
		float far = length(d);
		float q = clamp(r / far, 0.0, 1.0);
		open *= 1.0 - q * q * clamp(dot(n, d) / far * 1.1 - 0.10, 0.0, 1.0) * smoothstep(1.2, 0.3, far) * 0.95;
	}
	return open;
}
