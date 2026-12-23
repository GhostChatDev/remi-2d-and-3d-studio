uniform float paint_key = 0.66;        // how much the light adds, as seen on the screen (this renderer adds a light with a shadow after the picture is in screen values)

vec3 seen(vec3 v) { return pow(max(v, vec3(0.0)), vec3(2.2)); }

void light() {
	float facing = dot(NORMAL, LIGHT);
	float s = stroke;
	// form shadow and cast shadow meet in one border that runs along the strokes
	float lit = smoothstep(-0.10, 0.34, facing + s * mix(0.26, 0.17, warm_) - 0.08);
	float cast = smoothstep(0.22, 0.62, ATTENUATION + s * 0.40);
	float both = lit * cast * mix(0.45, 1.0, smoothstep(0.1, 0.7, open_));
	float full = 0.66 + 0.34 * smoothstep(0.35, 0.95, facing + s * 0.30);
	vec3 turn = mix(mix(vec3(0.96, 0.88, 0.90), vec3(1.0, 0.62, 0.48), warm_), vec3(1.0), smoothstep(0.10, 0.90, both));      // the border itself is warm, on skin most of all
	DIFFUSE_LIGHT += seen(LIGHT_COLOR * 0.3183 * both * full * turn * paint_key);
	vec3 h = normalize(LIGHT + VIEW);
	float k = clamp(dot(NORMAL, h), 0.0, 1.0);
	float spot = pow(k, mix(10.0, 60.0, gloss));
	float dab = smoothstep(0.42, 0.85, spot + s * 0.45 * smoothstep(0.15, 0.6, spot)) * gloss * both;
	SPECULAR_LIGHT += seen(LIGHT_COLOR * 0.3183 * dab * 0.34 * (0.35 + 0.65 * gloss));
}
