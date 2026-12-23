shader_type spatial;
// Things that shine. COLOR.a: how strongly; below .5 only at night (street lamps), above .85 always (signals).
uniform float glow = 0.0; uniform float always = 2.0;
void fragment() { vec3 c = pow(COLOR.rgb, vec3(2.2)); float on = COLOR.a > 0.85 ? always : glow * COLOR.a; ALBEDO = c * 0.35; ROUGHNESS = 0.25; EMISSION = c * on + c * 0.10; }
