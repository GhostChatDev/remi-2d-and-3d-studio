shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// A painted eye: warm white with the shadow of the lid, a clear iris with a dark ring, one square light. uv: direction on the ball, 1 step = 192 degrees.
#include "res://kit/rig/paint/paint_light.gdshaderinc"
uniform vec4 iris : source_color = vec4(0.3, 0.2, 0.1, 1.0);
uniform vec2 gaze = vec2(0.0);
uniform vec4 flash_color : source_color = vec4(1.0, 0.95, 0.85, 1.0);
uniform float flash = 0.0;
varying float lid_;

void vertex() { lid_ = COLOR.r; }

void fragment() {
	vec2 p = (UV - 0.5) * 2.0 / 0.295 - gaze;                 // in iris widths; x to the right of who looks, y up
	float d = length(p);
	vec3 white = mix(vec3(1.0, 0.93, 0.84), vec3(0.80, 0.55, 0.46), smoothstep(1.3, 2.4, abs(p.x)));
	vec3 i = iris.rgb * mix(0.80, 2.3, smoothstep(0.2, -0.75, p.y));
	i = mix(i, iris.rgb * 0.18, smoothstep(0.70, 0.94, d));
	i = mix(vec3(0.015, 0.010, 0.015), i, smoothstep(0.40, 0.50, d));
	vec3 c = mix(i, white, smoothstep(0.94, 1.08, d));
	c *= mix(vec3(0.42, 0.32, 0.34), vec3(1.0), smoothstep(0.25, 0.60, lid_));
	ALBEDO = c;
	ROUGHNESS = 1.0; SPECULAR = 0.0;
	stroke = 0.0; open_ = 0.8; gloss = 0.0; warm_ = 0.5;
	vec3 base = ALBEDO * mix(paint_shade.rgb, paint_sky.rgb, 0.5) * 1.45;                 // eyes stay bright in the shade of a brow
	vec2 g = (UV - 0.5) * 2.0 / 0.295 - vec2(-0.34, 0.36);
	float glint = smoothstep(0.24, 0.18, max(abs(g.x), abs(g.y) * 0.9));
	EMISSION = mix(base + vec3(0.95, 0.92, 0.85) * glint * smoothstep(0.2, 0.5, lid_), flash_color.rgb, flash);
}

#include "res://kit/rig/paint/paint_strokes.gdshaderinc"
