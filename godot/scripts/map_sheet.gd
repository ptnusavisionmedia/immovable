extends Control
## Meja peta: sentuh atau seret untuk merentangkan benang dari turret.

const Ballistics := preload("res://scripts/ballistics.gd")
const SHEET := Vector2(700, 480)
const INK := Color("#8c2f1d")

var game
var texture: Texture2D = load("res://assets/map.png")


func _draw() -> void:
	draw_texture_rect(texture, Rect2(Vector2.ZERO, size), false)
	var scale := size / SHEET
	var start := Ballistics.TURRET * scale
	var end := Ballistics.map_point(game.plot_bearing, game.plot_range) * scale
	draw_line(start, end, INK, 3.0, true)
	draw_circle(end, 7.0, Color(INK, 0.35))
	draw_arc(end, 12.0, 0.0, TAU, 32, INK, 2.5, true)
	var font := get_theme_default_font()
	for shot in game.shots:
		if shot.report == "":
			continue
		var at: Vector2 = Ballistics.to_map(shot.impact) * scale
		draw_line(at + Vector2(-8, -8), at + Vector2(8, 8), Color.BLACK, 3.0, true)
		draw_line(at + Vector2(-8, 8), at + Vector2(8, -8), Color.BLACK, 3.0, true)
		draw_string(font, at + Vector2(11, -8), "T%d" % shot.n, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.BLACK)


func _gui_input(event: InputEvent) -> void:
	var press: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	var drag: bool = event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT
	if not (press or drag):
		return
	var at: Vector2 = event.position / size * SHEET
	var aim := Ballistics.polar(at.x, at.y)
	game.set_plot(aim.bearing, aim.range)
	accept_event()
