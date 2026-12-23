shader_type spatial;
// What LgtThing makes out of a StandardMaterial3D: the same picture, normals, roughness, metal and glow, lit by the one sum.
//WAYS
#include "res://kit/light/lgt_sum.gdshaderinc"

uniform vec4 colour : source_color = vec4(1.0);
uniform sampler2D picture : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float vertex_paint : hint_range(0.0, 1.0) = 0.0;
uniform float bumpy : hint_range(0.0, 4.0) = 0.0;
uniform sampler2D normals : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float rough : hint_range(0.0, 1.0) = 0.9;
uniform sampler2D rough_picture : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 rough_way = vec4(0.0, 1.0, 0.0, 0.0);       // which colour of the picture says it
uniform float metal : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D metal_picture : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 metal_way = vec4(0.0, 0.0, 1.0, 0.0);
uniform sampler2D open_picture : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 open_way = vec4(1.0, 0.0, 0.0, 0.0);
uniform vec4 glow : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float glow_power = 1.0;
uniform sampler2D glow_picture : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 uv_scale = vec3(1.0);
uniform vec3 uv_offset = vec3(0.0);
uniform float cut : hint_range(0.0, 1.0) = 0.5;

void vertex() {
	UV = UV * uv_scale.xy + uv_offset.xy;
}

void fragment() {
	vec4 own = texture(picture, UV) * colour * mix(vec4(1.0), COLOR, vertex_paint);
#ifdef LGT_CUT
	if (own.a < cut) {
		discard;
	}
#endif
#ifdef LGT_GLASS
	ALPHA = own.a;
#endif
	if (bumpy > 0.0) {
		vec3 bend = texture(normals, UV).xyz * 2.0 - 1.0;
		bend.xy *= bumpy;
		bend.z = sqrt(max(1.0 - dot(bend.xy, bend.xy), 0.0));
		NORMAL = normalize(TANGENT * bend.x + BINORMAL * bend.y + NORMAL * bend.z);
	}
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	float r = dot(texture(rough_picture, UV), rough_way) * rough;
	float m = dot(texture(metal_picture, UV), metal_way) * metal;
	vec3 shines = lgt_line(texture(glow_picture, UV).rgb * glow.rgb) * glow_power;
	LGT(own.rgb, shines, r, m, dot(texture(open_picture, UV), open_way));
}
