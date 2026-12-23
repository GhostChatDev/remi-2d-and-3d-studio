// The colours of the light, the same for everyone in the picture. The stage sets them once.
uniform vec4 paint_shade : source_color = vec4(0.42, 0.45, 0.66, 1.0);       // colour of what the key light does not reach
uniform vec4 paint_sky : source_color = vec4(0.62, 0.66, 0.82, 1.0);         // from above
uniform vec4 paint_ground : source_color = vec4(0.62, 0.42, 0.34, 1.0);      // light that the ground throws back
uniform vec4 paint_rim : source_color = vec4(1.0, 0.80, 0.58, 1.0);         // light from behind
uniform vec3 paint_rim_from = vec3(0.6, 0.5, 0.7);    // direction it comes from, in the world
uniform float paint_rim_much = 0.8;
varying float stroke;
varying float open_;
varying float gloss;
varying float warm_;                                  // 1 on skin: the border of its light glows

vec3 shade(vec3 c, vec3 n, vec3 v, float s, float open, float shine, float skin) {
	float up = n.y * 0.5 + 0.5 + s * 0.22;
	vec3 light = mix(paint_ground.rgb, paint_shade.rgb, smoothstep(0.02, 0.45, up));
	light = mix(light, paint_sky.rgb, smoothstep(0.45, 0.95, up));
	vec3 out_ = c * light * mix(0.45, 1.0, open);
	out_ = max(mix(vec3(dot(out_, vec3(0.3, 0.6, 0.1))), out_, 1.28), vec3(0.0));      // a painter's shade is darker, not greyer
	// thin places and furrows of skin stay warm in the shade
	out_ += c * vec3(0.10, 0.018, 0.010) * skin * (1.0 - open) * 0.8;
	// the soft broken edge from behind: it follows the strokes and ends where the form turns to us
	float edge = 1.0 - clamp(dot(n, v), 0.0, 1.0);
	float toward = clamp(dot(n, normalize(paint_rim_from)) * 0.85 + 0.15, 0.0, 1.0);
	float rim = smoothstep(0.52, 0.80, edge * (0.55 + 0.65 * toward) + s * 0.30) * toward * smoothstep(0.15, 0.6, open);
	out_ += paint_rim.rgb * paint_rim_much * rim * (c * 0.75 + 0.25);
	return out_;
}
