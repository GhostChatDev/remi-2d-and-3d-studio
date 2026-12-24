shader_type spatial;
// A whole car in one piece: the graphics card turns and steers its wheels, leans the body and lights the lamps.
// INSTANCE colour: soft light of the place, alpha = paint + 16 x plate + 64 x dirt. INSTANCE_CUSTOM: turn of the wheels, steering, lamps + 16 x (lean + 31), dive.
// CUSTOM0: own colour; alpha 1 = painted, + 2, 4, 6, 8 for the four wheels. UV2: roughness, metal (2 head lamp, 3 tail lamp, 4 turn lamp, 5 roof light).
render_mode cull_back;
uniform vec4 axles = vec4(-1.42, 1.38, 0.325, 0.81);     // front axle, back axle, radius, middle of the wheel to the side
uniform vec3 paints[16];                                 // linear
uniform float wet = 0.0;
uniform sampler2D signs : source_color, filter_linear_mipmap_anisotropic;
uniform bool has_signs = false;
uniform sampler2DArray surf_d : filter_linear_mipmap, repeat_enable, hint_default_white;
varying flat vec3 soft;
varying flat vec3 paint;
varying flat vec4 lights;                                // lamps, brake, left, right
varying flat vec2 plate_dirt;
varying vec3 at;
varying vec4 own;

void vertex() {
	soft = COLOR.rgb;
	int code = int(COLOR.a + 0.5);
	paint = paints[code % 16];
	plate_dirt = vec2(float((code / 16) % 4) * 0.09375, 0.18 + 0.075 * float(code / 64));
	int more = int(INSTANCE_CUSTOM.z + 0.5);
	int bits = more % 16;
	lights = vec4(float(bits % 2), float((bits / 2) % 2), float((bits / 4) % 2), float(bits / 8));
	at = VERTEX;
	own = CUSTOM0;
	int wheel = int(CUSTOM0.a + 0.25) / 2;               // 0 body, 1 and 2 in front, 3 and 4 behind
	vec3 p = VERTEX;
	vec3 n = NORMAL;
	if (wheel > 0) {
		vec3 mid = vec3((wheel % 2 == 1 ? -1.0 : 1.0) * axles.w, axles.z, wheel < 3 ? axles.x : axles.y);
		float a = -INSTANCE_CUSTOM.x;
		mat2 r = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
		p -= mid;
		p.yz = r * p.yz;
		n.yz = r * n.yz;
		if (wheel < 3) {
			float s = INSTANCE_CUSTOM.y;
			mat2 t = mat2(vec2(cos(s), -sin(s)), vec2(sin(s), cos(s)));
			p.xz = t * p.xz;
			n.xz = t * n.xz;
		}
		p += mid;
	} else {
		float lean = (float(more / 16) - 31.0) * 0.002;
		float dive = INSTANCE_CUSTOM.w;
		float up = p.y - axles.z;
		p += vec3(-lean * up, p.x * lean + p.z * dive, -dive * up);
	}
	VERTEX = p;
	NORMAL = n;
}

float calm(vec3 n, float r) {                            // an edge thinner than a dot would sparkle: there the shine is made wider
	vec3 a = dFdx(n);
	vec3 b = dFdy(n);
	return sqrt(min(r * r + min((dot(a, a) + dot(b, b)) * 0.5, 0.30), 1.0));
}

void fragment() {
	float r = UV2.x;
	float m = UV2.y;
	vec3 c = pow(own.rgb, vec3(2.2));
	bool painted = mod(own.a + 0.25, 2.0) > 1.0;
	float open = UV.x < 0.0 ? UV.y : 1.0;
	vec3 up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 e = vec3(0.0);
	if (UV.x >= 0.0) {
		c = has_signs ? texture(signs, UV + (m < 1.0 ? vec2(plate_dirt.x, 0.0) : vec2(0.0))).rgb : vec3(0.7);
	}
	if (painted) {
		float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
		c = paint * mix(0.74, 0.50, f);
		m = 0.0;
		r = 0.27;
		CLEARCOAT = 0.55;
		CLEARCOAT_ROUGHNESS = 0.12;
	}
	bool rubber = !painted && r > 0.8 && m < 0.5 && max(c.r, c.g) < 0.012;
	float turns = at.x < 0.0 ? lights.z : lights.w;
	vec3 amber = vec3(1.0, 0.36, 0.02) * turns * 3.2;
	bool orange = !painted && ((abs(at.z) > 1.9 && at.z < 0.0 && m > 0.70 && m < 0.86 && r < 0.17) || (at.z > 1.9 && m < 0.12 && r > 0.12 && r < 0.17 && c.r > 0.2 && c.g < 0.03));
	if (m > 4.5) {
		e = c * lights.x * 1.6;
		m = 0.0;
	} else if (m > 3.5) {
		e = c * 0.02 + amber;
		m = 0.0;
	} else if (m > 2.5) {
		e = vec3(1.0, 0.03, 0.01) * (0.05 + lights.x * 1.1 + lights.y * 3.4);
		m = 0.0;
	} else if (m > 1.5) {
		e = c * (0.3 + lights.x * 9.0);
		m = 0.0;
	} else if (orange) {
		e = amber;
	}
	vec3 n1 = texture(surf_d, vec3(at.zy * 0.9 + at.x * 0.2, 15.0)).rgb;
	vec3 n2 = texture(surf_d, vec3(at.xz * 0.6, 15.0)).rgb;
	float low = 1.0 - smoothstep(0.14, 0.50, at.y + n1.r * 0.18);
	float d = clamp((low * (0.5 + 0.5 * n1.g) + 0.08 * n2.r * smoothstep(0.5, 0.95, up.y)) * plate_dirt.y * 1.4, 0.0, 0.85);
	c = mix(c, vec3(0.115, 0.108, 0.10), d * (painted ? 0.45 : 0.35));
	r = mix(r, 0.85, d);
	CLEARCOAT *= 1.0 - d * 0.9;
	if (wet > 0.0 && painted) {
		r = mix(r, 0.14, wet);
		m = 0.05 * wet;
	}
	if (rubber) {
		c = mix(vec3(0.020, 0.020, 0.021), vec3(0.055, 0.052, 0.048), d * 0.5 * (1.0 - wet));
		r = 0.95;
	} else if (!painted) {
		c = max(c, vec3(0.010));
	}
	CLEARCOAT_ROUGHNESS = calm(NORMAL, 0.12);
	ALBEDO = mix(c, vec3(0.75), painted ? m * 0.7 : 0.0);
	ROUGHNESS = calm(NORMAL, r);
	METALLIC = m;
	SPECULAR = rubber ? 0.15 : (painted ? 0.42 : 0.5);
	AO = open;
	AO_LIGHT_AFFECT = 0.15;
	IRRADIANCE = vec4(soft * mix(vec3(0.34, 0.32, 0.30), vec3(1.0), up.y * 0.5 + 0.5) * open, 1.0);
	EMISSION = e;
}
