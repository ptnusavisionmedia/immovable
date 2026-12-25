shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

#include "res://shaders/turret_light.gdshaderinc"

void fragment() {
	vec4 color = lit(COLOR, UV, FRAGCOORD.xy);
	if (color.a < 0.018) discard;
	ALBEDO = color.rgb;
	ALPHA = color.a * glow;
}
