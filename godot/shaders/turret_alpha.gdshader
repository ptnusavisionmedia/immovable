shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

#include "res://shaders/turret_light.gdshaderinc"

void fragment() {
	vec4 color = lit(world, normal, COLOR, UV, FRAGCOORD.xy);
	ALBEDO = color.rgb;
	ALPHA = color.a;
}
