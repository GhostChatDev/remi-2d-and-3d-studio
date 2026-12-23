// The lamps of StgLamps, for the shaders of layers and actors. StgLamps.lit() puts these words into them.
uniform vec4 lamps[6];             // place in the world, px of reach now, the first of its rows of colours
uniform vec3 lamp_edges[6];        // the colour it gives to the edge of an actor
uniform int n_lamps = 0;
uniform int lamp_less = 0;          // rings less, for a wall far behind

const float SOFT = 9.0;            // px in which one ring goes over into the next, in small dots

// 0 to 1, in a pattern of 4 x 4 px that stays where it is in the world.
float lamp_dots(vec2 world) {
	ivec2 p = ivec2(mod(world, 4.0));
	int x = p.x ^ p.y;
	return (float(((x & 1) << 3) | ((p.y & 1) << 2) | (x & 2) | ((p.y & 2) >> 1)) + 0.5) / 16.0;
}

// The lamp that is strongest here, or -1; how near: 0 at the end of its reach, 1 at the flame.
int lamp_at(vec2 world, out float how) {
	int best = -1;
	how = 0.0;
	float dots = (lamp_dots(world) - 0.5) * SOFT;
	for (int i = 0; i < n_lamps; i++) {
		float k = 1.0 - (distance(world, lamps[i].xy) + dots) / lamps[i].z;
		if (k > how) {
			how = k;
			best = i;
		}
	}
	return best;
}

// 1: nearly dark, 2: as painted, 3 to 5: a step more, then two, each in warmer colours. A wall far behind gets one less, but for a spot at the flame.
int lamp_ring(float how) {
	return how > 0.89 ? 5 + lamp_less : (how > 0.82 ? 5 : (how > 0.6 ? 4 : (how > 0.34 ? 3 : (how > 0.16 ? 2 : (how > 0.0 ? 1 : 0)))));
}
