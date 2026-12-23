shader_type canvas_item;
render_mode unshaded, blend_disabled;
// A sheet whose colours are only numbers: green 254 and blue 1 say "a tone", red says which (10 + 6 for each). tools/build.js bakes such sheets.
uniform vec4 tones[40];

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (c.g > 0.99 && c.g < 0.998 && c.b > 0.002 && c.b < 0.006 && c.a > 0.5) {
		c = vec4(tones[clamp(int(c.r * 255.0 - 10.0 + 3.0) / 6, 0, 39)].rgb, 1.0);
	}
	COLOR = c;
}
