// Shared by all still surfaces: the two stacks of surfaces and the baked light.
uniform sampler2DArray surf_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray surf_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D baked : filter_linear, repeat_disable;      // all light that does not come straight from the sun, root taken, 1 = 4
uniform float baked_gain = 1.0;
uniform bool has_baked = false; uniform vec3 no_baked = vec3(0.3, 0.33, 0.38);
vec3 soft_light(vec2 at) { if (!has_baked) return no_baked; vec3 c = texture(baked, at).rgb; return c * c * 4.0 * baked_gain; }
vec3 to_linear(vec3 c) { return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045))); }
