shader_type canvas_item;
// Something large that is hit: lighter, not white. Full white over a third of the screen hurts the eyes.
uniform float light = 0.4;

void fragment() {
	COLOR.rgb = mix(COLOR.rgb, vec3(1.0), light);
}
