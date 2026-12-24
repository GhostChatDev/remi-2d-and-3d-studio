shader_type spatial;
// Things that shine. COLOR.a: how strongly; below .5 only at night (street lamps), above .85 always (signals).
uniform float glow = 0.0; uniform float always = 2.0;
void fragment() { vec3 c = pow(COLOR.rgb, vec3(2.2)); float on = COLOR.a > 0.85 ? always : glow * COLOR.a; ALBEDO = c * 0.35; ROUGHNESS = 0.25;
	// white glass with a light in it: bright in the middle, deep orange at the rim. Coloured glass (signals) stays as it is.
	float white = smoothstep(0.20, 0.45, min(c.r, c.g)); float mid = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6); vec3 g = mix(c, mix(vec3(1.0, 0.40, 0.10) * 0.55, vec3(1.0, 0.74, 0.40) * 1.25, mid), white); EMISSION = g * on + c * 0.10; }
