shader_type spatial;
// Hair, second pass: the fine ends, half seen through, over what the first pass has drawn.
render_mode cull_disabled, blend_mix, depth_draw_never, ambient_light_disabled, fog_disabled;
#define FINE
#include "res://kit/rig/flesh/flesh_hair.gdshaderinc"
