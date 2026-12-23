shader_type canvas_item;
// The light of a blast in a picture of pixels: a few steps of brightness, and between two of them a woven edge instead of a hard ring.
render_mode blend_add, unshaded;
uniform float strength = 1.0;
uniform float size = 256.0;    // px of the whole light
const float WEAVE[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

void fragment() {
	ivec2 p = ivec2(UV * size) % 4;
	float lit = texture(TEXTURE, UV).r * strength * 5.0;
	COLOR = vec4(vec3(1.0, 0.56, 0.30) * floor(lit + (WEAVE[p.y * 4 + p.x] + 0.5) / 16.0) / 5.0 * 0.55, 1.0);
}
