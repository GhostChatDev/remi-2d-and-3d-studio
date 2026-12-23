shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
// Ground and things of a painted stage: one picture (a = stroke), the same broken light as on the people, air that swallows what is far.
#include "res://kit/rig/paint/paint_light.gdshaderinc"
uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec2 times = vec2(1.0);
uniform bool ground = false;
uniform vec4 pool = vec4(0.0, 0.0, 2.2, 5.5);          // where the light lies on the ground: x, z, inner and outer radius
uniform vec4 air : source_color = vec4(0.75, 0.62, 0.50, 1.0);
uniform vec2 air_from = vec2(5.0, 22.0);
uniform float air_much = 0.8;
uniform vec4 feet[9];                                  // x, z, radius, strength: what stands on the ground takes its light
uniform float glow = 0.0;                              // light that comes through (a sail)
uniform vec4 flash_color : source_color = vec4(1.0, 0.95, 0.85, 1.0);
varying vec3 at;
varying float low;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	low = COLOR.r;
}

void fragment() {
	vec2 uv = ground ? at.xz * times : UV * times;
	vec4 t = texture(colour, uv);
	vec3 c = t.rgb * tint.rgb;
	stroke = t.a - 0.5;
	open_ = low; gloss = 0.0; warm_ = 0.5;
	if (dot(NORMAL, VIEW) < 0.0) { NORMAL = -NORMAL; }
	vec3 nw = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	vec3 vw = normalize(mat3(INV_VIEW_MATRIX) * VIEW);
	float lying = 1.0;
	if (ground) {
		float d = length((at.xz - pool.xy) * vec2(0.72, 1.0)) + stroke * 0.9;
		lying = mix(0.10, 1.0, smoothstep(pool.w, pool.z, d));
		for (int i = 0; i < 9; i++) {
			vec2 q = (at.xz - feet[i].xy) / max(feet[i].z, 0.01);
			float k = exp(-dot(q, q) * 1.6) * feet[i].w;
			open_ *= 1.0 - k * (0.75 + stroke * 0.5);
		}
	}
	ALBEDO = c * lying;
	ROUGHNESS = 1.0; SPECULAR = 0.0;
	vec3 base = shade(c, nw, vw, stroke, open_, 0.0, 0.0) * mix(0.55, 1.0, lying);
	if (ground) {                                       // worn planks throw the light of the gate back at us
		float sheen = pow(1.0 - clamp(vw.y, 0.0, 1.0), 3.0);
		base += air.rgb * sheen * (0.20 + 0.35 * smoothstep(-0.05, 0.22, stroke)) * open_ * smoothstep(3.2, 0.5, abs(at.x + 0.7 - at.z * 0.05));
	}
	base += c * glow * paint_rim.rgb * (0.6 + stroke);
	float far = smoothstep(air_from.x, air_from.y, length(VERTEX)) * air_much;
	EMISSION = mix(base, air.rgb, far);
	ALBEDO *= 1.0 - far;
}

#include "res://kit/rig/paint/paint_strokes.gdshaderinc"
