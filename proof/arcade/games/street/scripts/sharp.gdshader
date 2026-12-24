shader_type canvas_item;
render_mode unshaded;
// Scales pixel art by any factor: flat inside each pixel, one soft window pixel at the seams. At whole factors it is exact.
uniform vec2 pixels = vec2(480.0, 270.0);

void fragment() {
	vec2 at = UV * pixels;
	vec2 seam = floor(at + 0.5);
	vec2 off = clamp((at - seam) / max(fwidth(at), vec2(0.0001)), -0.5, 0.5);
	COLOR = vec4(texture(TEXTURE, (seam + off) / pixels).rgb, 1.0);
}
