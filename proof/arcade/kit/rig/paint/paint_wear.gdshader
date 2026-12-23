shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
// The same for clothes and hair: seen from inside too. Loose cloth (COLOR.r) is pushed out of the legs point by point, so that no thigh looks through it.
#define LOOSE
#include "res://kit/rig/paint/paint_body.gdshaderinc"
