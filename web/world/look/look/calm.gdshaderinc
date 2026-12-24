// A shiny edge that is thinner than a dot on the screen would sparkle: where the form turns fast, the shine is made wider.
float calm(vec3 n, float r) { vec3 a = dFdx(n); vec3 b = dFdy(n); return sqrt(min(r * r + min((dot(a, a) + dot(b, b)) * 0.5, 0.30), 1.0)); }
