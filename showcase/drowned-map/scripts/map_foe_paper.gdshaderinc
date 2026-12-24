// What the picture of a painted figure needs more in this game: it dies as the drawing it is. Colours run out of it, only paper and lines are left; it burns from one edge, or a heavy blow tears it in
// two. MapFoeSkin puts these two pieces into the shader of kit paint: "words" before its first function, "fire" before its last line.
// --- words
uniform float drain : hint_range(0.0, 1.0) = 0.0;       // 1: only paper and lines
uniform float burnt : hint_range(0.0, 1.0) = 0.0;       // 1: all of it is gone
uniform vec2 fire_way = vec2(0.0, 1.0);                 // the edge it begins at, y down
uniform float side = 0.0;                               // -1 or 1: only this half of a torn figure, 0: all of it
uniform vec2 tear_at = vec2(0.5);
uniform vec2 tear_way = vec2(1.0, 0.0);                 // along the tear
uniform float crumbs = 1.0;                             // px of a figure of 240
uniform vec3 paper_colour = vec3(0.93, 0.86, 0.72);
// --- fire
	if (drain > 0.0 || side != 0.0) {
		vec2 px = UV / TEXTURE_PIXEL_SIZE / crumbs;
		vec3 own = c.rgb / max(c.a, 0.02);
		float light = dot(own, vec3(0.35, 0.5, 0.15));
		float runs = clamp(drain * 1.7 - spot(px * 0.05 + 9.0) * 0.7, 0.0, 1.0);
		vec3 sheet = paper_colour * tone.rgb * (0.92 + 0.10 * spot(px * vec2(0.5, 0.11)));
		vec3 drawn = mix(sheet * 0.22, sheet, smoothstep(0.02, 0.26, light));
		c.rgb = mix(c.rgb, drawn * mix(vec3(1.0), key_colour, 0.4) * c.a, runs * 0.94);
		if (side != 0.0) {
			vec2 q = (UV - tear_at) / TEXTURE_PIXEL_SIZE / crumbs;
			float along = dot(q, tear_way);
			float off = dot(q, vec2(-tear_way.y, tear_way.x)) + 26.0 * (spot(vec2(along * 0.045, 3.0)) - 0.5) + 9.0 * (spot(vec2(along * 0.21, 8.0)) - 0.5);
			off *= side;
			float fibre = 5.0 + 4.0 * spot(vec2(along * 0.33, 1.0 + side));
			c.rgb = mix(c.rgb, sheet * 1.12 * c.a, (1.0 - smoothstep(fibre * 0.6, fibre, off)) * 0.95);
			c *= smoothstep(-0.8, 0.8, off);
		}
	}
	if (burnt > 0.0) {
		vec2 px = UV / TEXTURE_PIXEL_SIZE / crumbs;
		vec2 room = vec2(textureSize(TEXTURE, 0)) / crumbs;
		float way = dot(px - room * 0.5, normalize(fire_way)) / 260.0 + 0.5;            // 1 where it begins
		float eaten = burnt * 1.78 - 0.55 - (1.0 - way) * 0.60 - (spot(px * 0.034) * 0.5 + spot(px * 0.11) * 0.25 + spot(px * 0.34) * 0.10 - 0.42);
		vec3 coal = vec3(0.10, 0.06, 0.06);
		c.rgb = mix(c.rgb, c.rgb * vec3(0.72, 0.48, 0.30), smoothstep(-0.34, -0.12, eaten));
		c.rgb = mix(c.rgb, coal * c.a, smoothstep(-0.13, -0.045, eaten));
		c.rgb = mix(c.rgb, mix(ember.rgb, vec3(1.0, 0.90, 0.55), smoothstep(-0.022, 0.0, eaten)) * c.a, smoothstep(-0.046, -0.026, eaten));
		c *= 1.0 - smoothstep(-0.006, 0.004, eaten);
	}
