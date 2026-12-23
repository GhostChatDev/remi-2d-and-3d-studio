// The line around a shape: the shape once more, a little bigger, only its far side. Its width is that of a brush: thick in the shade and below, thin or gone in the light.
#include "res://kit/rig/ink/ink.gdshaderinc"
uniform float wide = 3.4;                // pixels of a picture 1080 high, at its thickest
uniform float back_off = 0.006;          // metres it stands behind the shape, so that small folds give no lines
uniform vec4 line_colour : source_color = vec4(0.055, 0.035, 0.075, 1.0);

void draw_line(inout vec4 position, vec3 vertex, vec3 normal, float own, mat4 model, mat4 view, mat4 projection, vec2 window) {
	vec3 w = (model * vec4(vertex, 1.0)).xyz;
	vec3 n = normalize(mat3(model) * normal);
	vec4 eye = view * vec4(w, 1.0);
	float far = -eye.z;
	eye.xyz += normalize(eye.xyz) * back_off;
	vec4 at = projection * eye;
	vec3 ne = mat3(view) * n;
	vec2 way = normalize(ne.xy + vec2(1e-5));
	float lit = dot(n, key);
	float hand = grain1(w.x * 9.0 + w.y * 13.0 + w.z * 7.0 + drawing * 3.7);
	float much = mix(1.0, 0.24, smoothstep(-0.10, 0.75, lit)) * mix(0.62, 1.25, hand);
	much *= clamp(5.2 / max(far, 0.4), 0.55, 3.2);        // from near the pen is as thick as the picture is big
	float pixels = much * own * wide * window.y / 1080.0;
	if (pixels < 1.1) {
		much *= 1.1 / max(pixels, 0.01);
	}
	if (pixels / mix(0.62, 1.25, hand) < 0.62) {                                     // thinner than a pen can be: gone, not dotted
		much = 0.0;
		at.z -= 0.02 * at.w;
	}
	at.xy += way * vec2(window.y / window.x, 1.0) * much * own * wide / 1080.0 * 2.0 * at.w;
	position = at;
}
