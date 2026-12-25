shader_type canvas_item;
// act_upscale.gdshader with five samples in place of nine, for the smallest pictures on the weakest machines: the same curve, held by its four neighbours, a little sharper.
uniform float crisp : hint_range(0.0, 1.0) = 0.5;

void fragment() {
	vec2 at = UV / TEXTURE_PIXEL_SIZE;
	vec2 middle = floor(at - 0.5) + 0.5;
	vec2 f = at - middle;
	vec2 w0 = f * (-0.5 + f * (1.0 - 0.5 * f));
	vec2 w1 = 1.0 + f * f * (-2.5 + 1.5 * f);
	vec2 w2 = f * (0.5 + f * (2.0 - 1.5 * f));
	vec2 w3 = f * f * (-0.5 + 0.5 * f);
	vec2 w12 = w1 + w2;
	vec2 p0 = (middle - 1.0) * TEXTURE_PIXEL_SIZE;
	vec2 p12 = (middle + w2 / w12) * TEXTURE_PIXEL_SIZE;
	vec2 p3 = (middle + 2.0) * TEXTURE_PIXEL_SIZE;
	vec3 c = texture(TEXTURE, p12).rgb;
	vec3 up = texture(TEXTURE, vec2(p12.x, p0.y)).rgb;
	vec3 left = texture(TEXTURE, vec2(p0.x, p12.y)).rgb;
	vec3 right = texture(TEXTURE, vec2(p3.x, p12.y)).rgb;
	vec3 down = texture(TEXTURE, vec2(p12.x, p3.y)).rgb;
	float wc = w12.x * w12.y;
	float wu = w12.x * w0.y;
	float wl = w0.x * w12.y;
	float wr = w3.x * w12.y;
	float wd = w12.x * w3.y;
	vec3 soft = (c * wc + up * wu + left * wl + right * wr + down * wd) / (wc + wu + wl + wr + wd);
	vec3 least = min(c, min(min(up, down), min(left, right)));
	vec3 most = max(c, max(max(up, down), max(left, right)));
	vec3 room = clamp(1.0 - (most - least) * 1.6, 0.15, 1.0);
	COLOR = vec4(clamp(soft + (soft - (up + left + right + down) * 0.25) * crisp * room, least, most), 1.0);
}
