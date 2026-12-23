// What skin, cloth and hair of a RigFlesh share: the light of the place, a flash when hit, dust.
uniform vec4 flash_color : source_color = vec4(1.0);
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 rim_color : source_color = vec4(0.75, 0.85, 1.0, 1.0);
uniform float rim : hint_range(0.0, 2.0) = 0.55;
uniform vec4 tint : source_color = vec4(1.0);
uniform float sun : hint_range(0.0, 1.0) = 0.46;         // Compatibility adds a light with shadow after the gamma, where it counts double
uniform float dust : hint_range(0.0, 1.0) = 0.0;
uniform float sweat : hint_range(0.0, 1.0) = 0.0;
uniform vec4 dust_color : source_color = vec4(0.42, 0.36, 0.29, 1.0);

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

// Light from behind and above draws the edge of the body, never its underside.
float edge_light(vec3 n, vec3 view, mat4 to_world) {
	float above = clamp((mat3(to_world) * n).y * 0.6 + 0.55, 0.0, 1.0);
	return pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 3.6) * rim * above;
}

float ggx(vec3 n, vec3 view, vec3 light, float rough, float f0) {
	vec3 h = normalize(view + light);
	float nh = max(dot(n, h), 0.0);
	float a = rough * rough;
	float d = nh * nh * (a * a - 1.0) + 1.0;
	float nl = max(dot(n, light), 0.0);
	float nv = max(dot(n, view), 0.05);
	float vis = 0.5 / max(mix(2.0 * nl * nv, nl + nv, a), 0.02);
	float f = f0 + (1.0 - f0) * pow(1.0 - max(dot(view, h), 0.0), 5.0);
	return a * a / (3.14159 * d * d) * vis * f * nl;
}

// How bright a place is that the light meets at `nl`; `around` = how far it creeps into the shade.
vec3 lit_by(float nl, vec3 around, bool far) {
	vec3 l = clamp((vec3(nl) + around) / (1.0 + around), 0.0, 1.0);
	return far ? l * l * sun : l;
}
