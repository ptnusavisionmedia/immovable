shader_type spatial;
// Bidang padat hanya digambar dari satu sisi. Urutan titik data web kebalikan dari
// Godot, jadi yang dibuang "front". Tanpa discard, GPU ponsel bisa melewati piksel
// yang tertutup.
render_mode unshaded, cull_front;

#include "res://shaders/turret_light.gdshaderinc"

void fragment() {
	ALBEDO = lit(COLOR, UV, FRAGCOORD.xy).rgb;
}
