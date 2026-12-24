shader_type spatial;
// The shine that hangs round a lamp in damp air: one soft card for each lamp, all in one call. Colour and size come with each card.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
varying vec3 tint;
void vertex() { tint = COLOR.rgb; vec3 way = INSTANCE_CUSTOM.xyz; if (dot(way, way) > 0.1) tint *= pow(clamp(dot(way, normalize(CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz)) * 1.1, 0.0, 1.0), 1.5);      // a lamp with a face shines ahead only
	 float s = length(MODEL_MATRIX[0].xyz); vec4 c = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0); MODELVIEW_MATRIX = mat4(1.0); VERTEX = c.xyz + vec3(VERTEX.xy * s, 0.25); }
void fragment() { float d = length(UV * 2.0 - 1.0); float a = pow(max(1.0 - d, 0.0), 2.6) * 0.55 + 0.45 * exp(-d * d * 60.0); ALBEDO = tint * a * step(d, 1.0); }
