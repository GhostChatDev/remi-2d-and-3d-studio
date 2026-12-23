shader_type spatial;
// Towers far away. The windows are worked out from the place on the wall, softened by how small they are on the screen, so they never flicker.
// COLOR.a: (kind + .5) / 10 = wall with windows, .92 plain, .945 small red lamp, .97 glass, .99 our lantern. UV: metres on the wall. UV2: seed, length of the wall.
uniform float lit_part = 0.0; uniform float home_light = 0.0;
uniform vec3 soft = vec3(0.34, 0.38, 0.44);                                           // light of the sky on the walls
uniform vec3 sky_low = vec3(0.55, 0.60, 0.64); uniform vec3 sky_high = vec3(0.22, 0.34, 0.52);      // what the panes mirror
uniform vec3 sun_to = vec3(0.0, 1.0, 0.0); uniform vec3 sun_glint = vec3(0.0);
uniform sampler2DArray surf_d : filter_linear_mipmap, repeat_enable; uniform vec4 beacon = vec4(0.0, -900.0, 0.0, 0.0);      // place of our lantern and how strongly it lights its own tower
varying vec3 tint; varying vec3 at;
void vertex() { tint = pow(COLOR.rgb, vec3(2.2)); at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float rnd(vec2 p) { p = fract(p * vec2(0.1031, 0.1130)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * (p.x * 7.3 + p.y)); }
float bar(float x, float w, float s) { return smoothstep(-s, s, x) * (1.0 - smoothstep(w - s, w + s, x)); }   // soft stripe from 0 to w
const vec2 SIZE[8] = { vec2(2.3, 3.3), vec2(2.7, 3.4), vec2(4.2, 3.8), vec2(2.0, 3.6), vec2(1.5, 3.7), vec2(1.7, 3.5), vec2(3.4, 3.0), vec2(2.5, 3.4) };
const vec2 OPEN[8] = { vec2(0.46, 0.58), vec2(0.48, 0.60), vec2(0.78, 0.66), vec2(0.56, 0.72), vec2(0.90, 0.90), vec2(0.94, 0.52), vec2(0.74, 0.72), vec2(0.42, 0.52) };
const vec2 PANES[8] = { vec2(1.0, 2.0), vec2(2.0, 1.0), vec2(4.0, 4.0), vec2(1.0, 2.0), vec2(1.0, 1.0), vec2(1.0, 1.0), vec2(3.0, 1.0), vec2(2.0, 2.0) };
void fragment() {
	vec3 c = tint; vec3 e = vec3(0.0); float r = 0.9; vec3 eye = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz; vec3 up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz; float stain = rnd(vec2(floor(at.x / 3.0) + floor(at.z / 3.0) * 7.0, 3.0)); float g = at.y; float foot = mix(0.42, 1.0, smoothstep(0.0, 22.0, g));
	float edge = pow(1.0 - clamp(dot(up, eye), 0.0, 1.0), 4.0);
	if (COLOR.a > 0.98) { vec2 q = abs(fract(UV) - 0.5); float f = smoothstep(0.41, 0.46, max(q.x, q.y)); e = tint * mix(home_light * 1.0 + 0.30, 0.03, f) * mix(0.55, 1.25, 1.0 - max(q.x, q.y) * 1.4); c *= 0.3; r = 0.2; }
	else if (COLOR.a > 0.96) { c = vec3(0.02, 0.025, 0.03); r = 0.12; e = mix(mix(sky_low, sky_high, 0.3) * (0.06 + 0.6 * edge), vec3(1.0, 0.86, 0.6) * 0.9, clamp(home_light, 0.0, 1.0)); }
	else if (COLOR.a > 0.935) { e = tint * (0.4 + home_light * 6.0); }
	else if (COLOR.a < 0.9) {
		int kind = int(COLOR.a * 10.0); vec2 z = SIZE[kind]; float n = max(1.0, round(UV2.y / z.x)); vec2 q = vec2(UV.x / UV2.y * n, UV.y / z.y); vec2 id = floor(q); vec2 f = fract(q); vec2 s = clamp(fwidth(q) * 0.7, vec2(0.001), vec2(0.5)); vec2 o = OPEN[kind]; vec2 m = (1.0 - o) * vec2(0.5, 0.42);
		float seed = UV2.x * 91.0; float win = bar(f.x - m.x, o.x, s.x) * bar(f.y - m.y, o.y, s.y); vec2 w = (f - m) / o; float fade = clamp(1.25 - max(s.x, s.y) * 2.0, 0.0, 1.0); win = mix(o.x * o.y, win, fade); float near = clamp(1.7 - max(s.x, s.y) * 14.0, 0.0, 1.0); float k = rnd(id + seed); float room = rnd(floor(id / vec2(3.0, 1.0)) + seed * 1.7);
		// the wall: courses, rain, the odd paler floor
		c *= mix(1.0, 0.90 + 0.20 * rnd(vec2(floor(UV.x / 5.0), seed)), 0.8); c *= 1.0 - 0.14 * step(mod(id.y, 7.0), 0.5); if (kind < 3 || kind == 7) c *= mix(1.0, 0.88 + 0.24 * fract(sin(dot(floor(UV * vec2(1.2, 3.0)), vec2(12.99, 78.23))) * 43758.5), near * 0.7);
		c *= 1.0 - 0.34 * near * bar(f.x - m.x, o.x, 0.03) * (1.0 - smoothstep(0.0, 0.16, m.y - f.y)) * step(f.y, m.y);      // dirt below the sills
		if (kind == 0 || kind == 1 || kind == 7) { float ledge = bar(f.x - m.x + 0.03, o.x + 0.06, s.x) * (bar(m.y - f.y, 0.05, s.y) + bar(f.y - m.y - o.y, 0.07, s.y)); c = mix(c, vec3(0.42, 0.38, 0.32), clamp(ledge, 0.0, 1.0) * near * 0.8); }
		vec3 d1 = texture(surf_d, vec3(UV.x / 9.0 + seed, UV.y / 40.0, 15.0)).rgb; vec3 d2 = texture(surf_d, vec3(UV / 41.0 + seed * 0.3, 15.0)).rgb; c *= 1.0 - 0.34 * smoothstep(0.25, 0.85, d1.g); c *= mix(0.80, 1.14, d2.r); c = mix(c, vec3(dot(c, vec3(0.33))), 0.25 * d2.b);      // rain has run down, no two pieces of wall the same
		// the pane: dark room, blinds, and the sky in it; every pane is set a little differently
		vec3 pane = mix(vec3(0.016, 0.019, 0.022), vec3(0.055, 0.055, 0.052), k * k); float drawn = step(0.45, rnd(id * 1.3 + seed + 3.0)); float down = 1.0 - rnd(id + seed + 9.0) * 0.85; float pulled = smoothstep(down - s.y * 2.0 - 0.01, down + s.y * 2.0 + 0.01, w.y); pane = mix(pane, mix(vec3(0.42, 0.39, 0.33), vec3(0.30, 0.31, 0.32), room), drawn * pulled * (kind == 4 ? 0.12 : 0.55));
		float shade = max(smoothstep(0.84, 0.88, w.y), smoothstep(0.88, 0.92, w.x)); pane *= 1.0 - 0.8 * shade * near;
		vec2 tilt = vec2(rnd(id + seed + 1.0), rnd(id + seed + 5.0)) - 0.5; vec3 nn = normalize(up + (kind == 4 ? 0.030 : 0.05) * vec3(tilt.x, tilt.y, -tilt.x)); vec3 v = reflect(-eye, nn); float high = clamp(v.y * 1.3 + 0.06 + tilt.y * 0.10, 0.0, 1.0); vec3 seen = mix(sky_low, sky_high, sqrt(high)) * mix(0.35, 1.0, smoothstep(8.0, 45.0, g + v.y * 60.0));
		float f0 = kind == 4 ? 0.20 : 0.07; vec3 mirror_ = seen * (f0 + (1.0 - f0) * edge) * (1.0 - 0.8 * shade * near); mirror_ += sun_glint * pow(clamp(dot(v, sun_to), 0.0, 1.0), kind == 4 ? 60.0 : 160.0);
		vec2 bars = abs(fract(w * PANES[kind]) - 0.5); vec2 thin = vec2(0.035, 0.03) * PANES[kind]; float frame = max(smoothstep(0.5 - thin.x, 0.5 - thin.x * 0.6, bars.x), smoothstep(0.5 - thin.y, 0.5 - thin.y * 0.6, bars.y)) * near; vec3 wood = kind == 2 || kind == 4 ? vec3(0.05, 0.055, 0.06) : tint * 0.5 + 0.18; pane = mix(pane, wood, frame); mirror_ *= 1.0 - frame;
		if (kind == 4) { float floor_ = 1.0 - bar(f.y - 0.16, 0.84, s.y); pane = mix(pane, vec3(0.05, 0.06, 0.065), floor_ * 0.8); mirror_ *= 1.0 - 0.35 * floor_ * fade; }
		c = mix(c, pane, win); e = mirror_ * win; r = mix(0.9, 0.25, win);
		float awake = step(0.62, rnd(vec2(id.y, seed))) * (kind >= 3 && kind <= 5 ? 1.0 : 0.35); float on = step(1.0 - lit_part * mix(0.35, 2.2, awake) * mix(0.6, 1.5, room), k); vec3 lamp = mix(vec3(1.0, 0.60, 0.28), vec3(0.80, 0.90, 0.86), step(0.62, rnd(vec2(id.y, seed + 2.0))) * (kind >= 3 ? 1.0 : 0.2)); e += mix(lit_part * 0.55, on, fade) * lamp * win * home_light * (0.25 + 0.9 * rnd(id + 7.0)) * (1.0 - 0.7 * frame) * (1.0 - 0.6 * drawn * pulled);
	} else c *= 0.90 + 0.20 * stain;
	vec3 lamp_way = beacon.xyz - at; float ld = length(lamp_way * vec3(1.0, 0.75, 1.0)); if (COLOR.a < 0.98) e += c * vec3(1.0, 0.62, 0.30) * beacon.w * exp(-ld / 6.5) * (0.35 + 0.65 * abs(dot(up, lamp_way / max(ld, 0.1))));
	ALBEDO = c * foot; ROUGHNESS = r; SPECULAR = 0.15; EMISSION = e * mix(0.7, 1.0, foot); IRRADIANCE = vec4(soft * mix(0.45, 1.0, clamp(up.y * 0.5 + 0.55, 0.0, 1.0)) * mix(0.6, 1.1, clamp(g / 60.0, 0.0, 1.0)), 1.0);
}
