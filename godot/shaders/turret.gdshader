shader_type spatial;
render_mode unshaded, cull_disabled;

#include "res://shaders/turret_light.gdshaderinc"

void fragment() {
	ALBEDO = lit(world, normal, COLOR, UV, FRAGCOORD.xy).rgb;
}
