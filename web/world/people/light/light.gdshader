shader_type spatial;
// A light body that hangs on the bones of a CityPerson.
#include "light_look.gdshaderinc"

uniform vec4 coat : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform vec4 legs : source_color = vec4(1.0, 1.0, 1.0, 0.0);

void vertex() {
	v_coat = coat;
	v_legs = legs;
}
