shader_type spatial;
// A pane with a room behind it that is not there: the shader works out where the look would hit a box and asks a picture (shops) or paints it (flats).
// UV = place in the room in metres, UV2 = (width of the room, how far the pane stands back), COLOR = room, chance, frame drawn or not, where the front looks.
uniform sampler2DArray rooms : source_color, filter_linear_mipmap_anisotropic, repeat_disable; uniform bool has_rooms = false;
uniform float shop_light = 0.55; uniform float home_light = 0.0;        // night: 1 and up
uniform float lit_part = 0.0;                                            // how many flats have the light on
varying vec3 at; varying flat vec4 card;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; card = vec4(COLOR.r, floor(COLOR.g * 255.0 + 0.5) / 255.0, COLOR.ba); }
float rnd(float s, float k) { return fract(sin(s * 91.7 + k * 47.3) * 43758.5453); }
void fragment() {
	float a = floor(card.a * 4.0) * 1.5707963; vec3 out_n = vec3(sin(a), 0.0, cos(a)); vec3 right = vec3(cos(a), 0.0, -sin(a)); vec3 look = normalize(at - CAMERA_POSITION_WORLD); vec3 d = vec3(dot(look, right), look.y, max(-dot(look, out_n), 0.02));
	int kind = int(card.r * 16.0); bool shop = kind > 0; float W = UV2.x; float H = shop ? 3.2 : 3.0; float D = shop ? 5.0 : 3.6; vec3 p = vec3(UV, UV2.y); vec3 c; float s = card.g;
	vec3 t = vec3(((d.x > 0.0 ? W : 0.0) - p.x) / (abs(d.x) < 0.0001 ? 0.0001 : d.x), ((d.y > 0.0 ? H : 0.0) - p.y) / (abs(d.y) < 0.0001 ? 0.0001 : d.y), (D - p.z) / d.z); float m = min(t.x, min(t.y, t.z)); vec3 h = p + d * m;
	float tilt = 0.0;
	if (shop) {
		vec2 q = (h.xy / vec2(W, H) - 0.5) * D / (D + h.z) + 0.5; c = has_rooms ? texture(rooms, vec3(q.x, 1.0 - q.y, float(kind - 1))).rgb : vec3(0.3, 0.22, 0.14); c *= shop_light;
	} else {
		vec2 q = UV - vec2(W * 0.5 - 0.68, 0.70);  // place in the pane, 1.36 x 2.1
		vec3 paper = mix(vec3(0.42, 0.36, 0.28), vec3(0.24, 0.30, 0.32), rnd(s, 1.0)); vec3 wall = m == t.z ? paper : (m == t.y ? (d.y > 0.0 ? vec3(0.62) : vec3(0.16, 0.10, 0.06)) : paper * 0.75);
		float away = exp(-h.z * 0.55); bool on = rnd(s, 2.0) < lit_part; vec3 lamp = mix(vec3(1.0, 0.66, 0.34), vec3(0.92, 0.86, 0.70), rnd(s, 3.0) * rnd(s, 8.0)); c = wall * away * 0.10; if (m == t.z && abs(h.x - W * rnd(s, 9.0)) < 0.5 && abs(h.y - 1.5) < 0.4) wall *= 0.4;
		if (on) c += wall * lamp * home_light * (0.5 + 0.7 * smoothstep(0.0, 3.0, h.y));
		float kind2 = rnd(s, 4.0); vec3 day = vec3(0.34); float blind = 0.0;
		if (kind2 < 0.42) { float to = 2.1 * (1.0 - 0.75 * rnd(s, 5.0)); blind = step(to, q.y); float slat = 0.82 + 0.18 * sin(q.y * 120.0) * clamp(1.0 - fwidth(q.y) * 40.0, 0.0, 1.0); c = mix(c, vec3(0.72, 0.68, 0.58) * slat * (0.16 + (on ? home_light * 0.30 : 0.0) * lamp), blind * 0.94); }
		else if (kind2 < 0.74) { float open = 0.16 + 0.30 * rnd(s, 6.0); float x = abs(q.x - 0.68) - (0.68 - 0.34 * (1.0 - open)); float fold = 0.72 + 0.28 * sin(q.x * 46.0 + sin(q.y * 3.0)); vec3 cloth = mix(vec3(0.70, 0.64, 0.54), vec3(0.42, 0.24, 0.18), step(0.6, rnd(s, 7.0))); blind = smoothstep(-0.02, 0.02, x + q.y * 0.05); c = mix(c, cloth * fold * (0.15 + (on ? home_light * 0.35 : 0.0) * lamp), blind); }
		tilt = (rnd(s, floor(q.y / 1.05) + 11.0) - 0.5) * 0.035;
		if (card.b > 0.5) {    // far away the frame is only painted
			vec2 e = min(q, vec2(1.36, 2.1) - q); float w = fwidth(q.x) + 0.004; float f = 1.0 - smoothstep(0.075 - w, 0.075 + w, min(min(e.x, e.y), abs(q.y - 1.05) + 0.04)); if (f > 0.0) { c = mix(c, vec3(0.34, 0.32, 0.28) * 0.5, f); }
		}
	}
	vec3 n = normalize(out_n + right * tilt + vec3(0.0, tilt * 0.6, 0.0)); NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(right * tilt + vec3(0.0, tilt * 0.6, 0.0), 0.0)).xyz); float f = 0.055 + 0.945 * pow(1.0 - clamp(dot(-look, n), 0.0, 1.0), 5.0); f = min(f * 1.6, 1.0);
	ALBEDO = vec3(shop ? 0.08 : 0.15); METALLIC = 1.0; EMISSION = c * (1.0 - f); ROUGHNESS = 0.05;      // two panes, one behind the other, mirror about so much
}
