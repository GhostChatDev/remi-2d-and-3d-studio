shader_type canvas_item;
render_mode blend_add;
// A round light in four hard tones; where two tones meet, their pixels mix in a fixed pattern.
const float TONES = 4.0;

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	vec2 p = mod(floor(FRAGCOORD.xy), 2.0);
	float mix_ = (p.x == p.y ? p.x : 3.0 - p.x) / 4.0 + 0.125;
	float bright = clamp(1.0 - d, 0.0, 1.0);
	COLOR = vec4(COLOR.rgb, COLOR.a * floor(bright * TONES + 0.5 + (mix_ - 0.5) * 0.45) / TONES);
}
