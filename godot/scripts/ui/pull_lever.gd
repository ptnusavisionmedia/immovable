extends Control
## "Tarik tuas tembak": ketuk untuk tarikan otomatis, atau geser ke bawah seperti tuas sungguhan.

const Kit := preload("res://scripts/ui/kit.gd")
const TRAVEL := 64.0

var game
var start := Vector2.ZERO
var shown := [-1.0, false]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(0, Kit.TOUCH)


func _process(_delta: float) -> void:
	if game == null or not is_visible_in_tree():
		return
	var next := [game.lever.value, game.ready() or game.lever.mode != "idle"]
	if next != shown:
		shown = next
		queue_redraw()


func _draw() -> void:
	var active: bool = shown[1]
	var value: float = maxf(0.0, shown[0])
	draw_style_box(Kit.box(Kit.GOLD if active else Color("#6d5730"), Color("#eebe6c") if active else Color("#6d5730")), Rect2(Vector2.ZERO, size))
	var face := Kit.font("sans", 600)
	var text := "Tarik tuas tembak"
	var width := face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
	var left := (size.x - width - 36.0) / 2.0
	var ink := Color("#1a1d13", 1.0 if active else 0.55)
	draw_string(face, Vector2(left + 36.0, size.y / 2.0 + 8.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, ink)
	var slot := Rect2(left, size.y / 2.0 - 19.0, 20.0, 38.0)
	draw_style_box(Kit.box(Color("#484636"), Color("#77715a")), slot)
	var grip := Rect2(slot.position.x - 4.0, slot.position.y + 3.0 + value * 20.0, 28.0, 12.0)
	draw_style_box(Kit.box(Color("#a35d45"), Color("#47291d")), grip)


func _gui_input(event: InputEvent) -> void:
	if game == null:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if game.lever_press(false):
				start = event.position
		else:
			game.lever_release()
		accept_event()
	elif event is InputEventMouseMotion and game.lever.mode == "drag" and not game.lever.physical:
		if game.lever.moved or event.position.distance_to(start) > 6.0:
			game.lever_drag(clampf((event.position.y - start.y) / TRAVEL, 0.0, 1.0))
		accept_event()
