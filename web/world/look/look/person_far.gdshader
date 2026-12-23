shader_type spatial;
// The far body of a city person, in the soft light of its place.
render_mode cull_disabled;
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D bumps : hint_normal, filter_linear_mipmap; uniform bool has_bumps = false; instance uniform vec3 street_soft : instance_index(5) = vec3(0.4);
void fragment() { ALBEDO = texture(skin, UV).rgb; ROUGHNESS = 0.8; SPECULAR = 0.25; if (has_bumps) NORMAL_MAP = texture(bumps, UV).rgb; IRRADIANCE = vec4(street_soft * mix(vec3(0.46, 0.43, 0.40), vec3(1.0), clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y * 0.5 + 0.5, 0.0, 1.0)), 1.0); }
