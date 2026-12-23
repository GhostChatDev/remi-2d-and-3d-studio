shader_type canvas_item;
// The mirrored picture pulled long from top to bottom, as a rough wet road shows it. Done once on a small picture, so the road needs few looks at it.
uniform float tall = 0.12; uniform float wide = 0.006;
void fragment() { vec3 c = vec3(0.0); float n = 0.0; for (int i = -14; i <= 14; i++) { float t = float(i) / 14.0; float w = exp(-t * t * 2.2); for (int k = -1; k <= 1; k++) { float q = w * (k == 0 ? 1.0 : 0.6); c += min(texture(TEXTURE, clamp(UV + vec2(float(k) * wide, t * tall), vec2(0.003), vec2(0.997))).rgb, vec3(6.0)) * q; n += q; } } COLOR = vec4(c / n, 1.0); }
