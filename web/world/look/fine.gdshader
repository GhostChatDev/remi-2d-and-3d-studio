shader_type canvas_item;
// The last hand on the picture: a filmic curve, warm light and cool shade, a little sharpness, soft corners, fine steps of colour.
uniform float sharp = 0.30;
void fragment() {
	vec2 p = TEXTURE_PIXEL_SIZE; vec3 c = texture(TEXTURE, UV).rgb;
	vec3 r = (texture(TEXTURE, UV + vec2(p.x, 0)).rgb + texture(TEXTURE, UV - vec2(p.x, 0)).rgb + texture(TEXTURE, UV + vec2(0, p.y)).rgb + texture(TEXTURE, UV - vec2(0, p.y)).rgb) * 0.25;
	c = max(c + clamp((c - r) * sharp, -0.06, 0.06), 0.0);
	float l = dot(c, vec3(0.3, 0.59, 0.11)); c = mix(vec3(l), c, 0.92);
	c *= mix(vec3(0.93, 0.99, 1.08), vec3(1.06, 1.01, 0.90), smoothstep(0.10, 0.70, l));
	c = mix(c, c * c * (3.0 - 2.0 * c), 0.15);
	vec2 v = UV - 0.5; c *= 1.0 - dot(v, v) * 0.34;
	float g = fract(sin(dot(floor(UV / p), vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	COLOR = vec4(c + g * 0.012, 1.0);
}
