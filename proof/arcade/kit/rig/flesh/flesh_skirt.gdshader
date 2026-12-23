shader_type spatial;
// A cloth that hangs: like flesh_cloth, but no leg ever comes through it, and it lags behind the hips.
render_mode cull_disabled, ambient_light_disabled, fog_disabled;
#define SWING
#include "res://kit/rig/flesh/flesh_cloth.gdshaderinc"
