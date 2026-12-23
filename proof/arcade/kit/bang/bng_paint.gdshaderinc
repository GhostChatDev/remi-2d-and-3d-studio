// The painted blast: turns the numbers of a baked sheet (red heat, green light, blue earth, alpha how thick) into colours.
// The edge and the steps between two colours are made here, at the size of the screen: it stays sharp when it is drawn large.
uniform vec3 fire[8] : source_color;
uniform vec3 smoke[5] : source_color;
uniform vec3 earth[5] : source_color;
uniform sampler2D sheet : filter_linear;
uniform sampler2D grain : filter_linear, repeat_enable;
uniform vec2 cells = vec2(24.0, 4.0);
uniform float rows = 1.0;     // for one throw
uniform vec4 at;              // picture, throw, next picture, how far on the way to it
uniform float side = 128.0;
uniform float soft = 0.10;    // of the edge
uniform float clear = 0.0;    // how much of what is behind it shows through its dark places: water
uniform float brush = 1.0;    // how much the strokes break up the forms

vec3 smoke_tone(float lit, float is_earth) {
	float f = clamp(2.8 - lit * 2.6, 0.0, 3.999);
	int i = int(f);
	float part = smoothstep(0.2, 0.8, fract(f));
	return mix(mix(smoke[i], smoke[i + 1], part), mix(earth[i], earth[i + 1], part), is_earth);
}

vec4 cell(float picture, vec2 px) {
	return texture(sheet, (vec2(mod(picture, cells.x), at.y * rows + floor(picture / cells.x)) + clamp(px, vec2(0.5), vec2(side - 0.5)) / side) / cells);
}

// Four looks at the sheet, weighed so that a picture drawn three times as large shows round forms and no squares.
vec4 seen(float picture, vec2 uv) {
	vec2 px = uv * side - 0.5;
	vec2 f = fract(px);
	px -= f - 0.5;
	vec2 f2 = f * f;
	vec2 f3 = f2 * f;
	vec2 w0 = 1.0 - 3.0 * f + 3.0 * f2 - f3;
	vec2 w1 = 4.0 - 6.0 * f2 + 3.0 * f3;
	vec2 w3 = f3;
	vec2 near = (w0 + w1) / 6.0;
	vec2 low = px - 1.0 + w1 / (w0 + w1);
	vec2 high = px + 1.0 + w3 / (6.0 - w0 - w1);
	return mix(mix(cell(picture, high), cell(picture, vec2(low.x, high.y)), near.x), mix(cell(picture, vec2(high.x, low.y)), cell(picture, low), near.x), near.y);
}

vec4 bang(vec2 uv) {
	vec4 d = mix(seen(at.x, uv), seen(at.z, uv), at.w);
	vec2 g = texture(grain, uv * vec2(1.7, 2.1) + at.y * 0.37).rg - 0.5;
	vec2 fine = texture(grain, uv * vec2(4.2, 3.4) + g * 0.2).rg - 0.5;
	float heat = d.r * 1.8 - 0.4;
	float calm = brush * (1.0 - 0.75 * smoothstep(0.9, 1.3, heat));                     // what is white hot has no strokes: its spikes stay straight
	float glows = smoothstep(0.0, 0.45, heat);                                          // and what is nearly out has no sparks strewn over it
	heat += (g.x * 0.3 + fine.x * 0.3 * glows) * calm;
	float lit = d.g * 2.0 - 1.0 + (g.y * 0.35 + fine.y * 0.4) * calm;
	float thick = d.a + (g.x * 0.10 + fine.y * 0.14) * calm;
	float f = clamp((1.12 - heat) * 7.0 - (lit - 0.4) * 0.8, 0.0, 6.999);
	int i = int(f);
	vec3 hot = mix(fire[i], fire[i + 1], smoothstep(0.1, 0.9, fract(f)));
	vec3 cold = smoke_tone(lit, smoothstep(0.3, 0.7, d.b));
	return vec4(mix(cold, hot, smoothstep(0.02, 0.3, heat) * (1.0 - smoothstep(0.3, 0.7, d.b))), smoothstep(0.5 - soft, 0.5 + soft, thick) * (1.0 - clear * smoothstep(1.0, 5.0, f)));
}
