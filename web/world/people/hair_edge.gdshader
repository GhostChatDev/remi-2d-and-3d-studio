shader_type spatial;
// Drawn once more after hair.gdshader: only for the thin soft ends of the strands that the first turn left out.
// Hair, brows, lashes and beard: cards with holes, and a soft band of light across the strands.
render_mode cull_disabled, depth_draw_never;

uniform sampler2D hair : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float cut : hint_range(0.0, 1.0) = 0.42;
uniform float sheen : hint_range(0.0, 2.0) = 0.55;

varying float v_shade;
varying float v_sheen;
varying vec3 v_fall;

void vertex() {
	v_shade = COLOR.r;
	v_sheen = 1.0 - smoothstep(0.1, 0.4, COLOR.g);
	v_fall = normalize((MODELVIEW_MATRIX * vec4(0.0, -1.0, 0.12, 0.0)).xyz);
}

void fragment() {
	vec4 c = texture(hair, UV);
	// far away the holes would eat the strands: sharpen the edge by how small the picture is shown
	vec2 s = vec2(textureSize(hair, 0)) * max(fwidth(UV.x), fwidth(UV.y));
	float level = max(0.0, log2(max(s.x, s.y)));
	float a = c.a * (1.0 + level * 0.20 * v_sheen);
	ALPHA = clamp((a - cut + 0.30) / 0.60, 0.0, 1.0);        // soft: the edge smoothing of the screen turns it into fine steps
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ALBEDO = c.rgb * mix(0.45, 1.0, v_shade);
	ROUGHNESS = 0.62;
	SPECULAR = 0.25;
	AO = v_shade;
	AO_LIGHT_AFFECT = 0.3;
}

void light() {
	float raw = dot(NORMAL, LIGHT);
	float d = clamp((raw + 0.35) / 1.82, 0.0, 1.0);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
	vec3 t = normalize(v_fall - NORMAL * dot(v_fall, NORMAL) + vec3(0.0001));
	vec3 h = normalize(LIGHT + VIEW);
	float a = dot(normalize(t + NORMAL * 0.10), h);
	float b = dot(normalize(t - NORMAL * 0.18), h);
	float one = pow(sqrt(max(0.0, 1.0 - a * a)), 110.0);
	float two = pow(sqrt(max(0.0, 1.0 - b * b)), 30.0);
	float strand = dot(ALBEDO, vec3(6.0));              // light strands shine, the dark between them does not
	vec3 s = vec3(0.05) * one * min(strand, 1.5) + ALBEDO * 0.45 * two;
	SPECULAR_LIGHT += s * sheen * v_sheen * clamp(raw + 0.25, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
}
