shader_type spatial;
// A light body of a crowd. No bones in the scene: all moves lie in one small picture, and the graphics card bends the body itself.
// Picture of moves: three dots for every bone, one row for every moment of every move.
#include "light_look.gdshaderinc"

uniform sampler2D moves : filter_nearest, repeat_disable;
uniform vec4 row[4];                                    // walk and three ways to stand: first row, number of steps, turns a second
uniform float clock = 0.0;                              // the same for the whole crowd, set once a frame
uniform vec4 leg_dyes[8];                               // colour and strength

// One line of what the bones do at a point, between two moments.
vec4 line(ivec4 x, vec4 much, float y) {
	int r = int(y);
	vec4 a = texelFetch(moves, ivec2(x.x, r), 0) * much.x + texelFetch(moves, ivec2(x.y, r), 0) * much.y;
	vec4 b = texelFetch(moves, ivec2(x.x, r + 1), 0) * much.x + texelFetch(moves, ivec2(x.y, r + 1), 0) * much.y;
	if (much.z > 0.0) {
		a += texelFetch(moves, ivec2(x.z, r), 0) * much.z + texelFetch(moves, ivec2(x.w, r), 0) * much.w;
		b += texelFetch(moves, ivec2(x.z, r + 1), 0) * much.z + texelFetch(moves, ivec2(x.w, r + 1), 0) * much.w;
	}
	return mix(a, b, y - float(r));
}

void vertex() {
	ivec4 bone = ivec4(CUSTOM0 + 0.5) * 3;
	int code = int(INSTANCE_CUSTOM.w + 0.5);
	float stand = INSTANCE_CUSTOM.z;                    // 0 walks, 1 stands, between: changes over
	vec4 a = vec4(0.0);
	vec4 b = vec4(0.0);
	vec4 c = vec4(0.0);
	if (stand < 1.0) {
		float y = row[0].x + fract(clock * INSTANCE_CUSTOM.y + INSTANCE_CUSTOM.x) * row[0].y;
		vec4 much = CUSTOM1 * (1.0 - stand);
		a += line(bone, much, y);
		b += line(bone + 1, much, y);
		c += line(bone + 2, much, y);
	}
	if (stand > 0.0) {
		vec4 r = row[1 + code % 4];
		float y = r.x + fract(clock * r.z + INSTANCE_CUSTOM.x) * r.y;
		vec4 much = CUSTOM1 * stand;
		a += line(bone, much, y);
		b += line(bone + 1, much, y);
		c += line(bone + 2, much, y);
	}
	vec4 p = vec4(VERTEX, 1.0);
	VERTEX = vec3(dot(a, p), dot(b, p), dot(c, p));
	NORMAL = normalize(vec3(dot(a.xyz, NORMAL), dot(b.xyz, NORMAL), dot(c.xyz, NORMAL)));
	TANGENT = normalize(vec3(dot(a.xyz, TANGENT), dot(b.xyz, TANGENT), dot(c.xyz, TANGENT)));
	BINORMAL = normalize(vec3(dot(a.xyz, BINORMAL), dot(b.xyz, BINORMAL), dot(c.xyz, BINORMAL)));
	v_coat = COLOR;
	v_legs = leg_dyes[code / 4];
}
