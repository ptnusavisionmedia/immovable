extends Control
## Roda engkol (.dial): putar dengan jari. Gambarnya mengikuti posisi meriam.

signal turned(revolutions: float)

var angle := 0.0
var enabled := true
var dragging := false
var last := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func set_state(next_angle: float, can_turn: bool) -> void:
	if is_equal_approx(next_angle, angle) and can_turn == enabled:
		return
	angle = next_angle
	enabled = can_turn
	queue_redraw()


func _draw() -> void:
	var center := size / 2.0
	var radius := minf(size.x, size.y) / 2.0 - 6.0
	var alpha := 1.0 if enabled else 0.48
	draw_circle(center + Vector2(0, 3), radius, Color(0, 0, 0, 0.4 * alpha))
	draw_circle(center, radius, Color(Color("#232a20"), alpha))
	draw_arc(center, radius - 4.0, 0.0, TAU, 64, Color(Color("#7c7e62"), alpha), 8.0, true)
	for i in 3:
		var way := Vector2.from_angle(angle + i * TAU / 6.0)
		draw_line(center - way * (radius - 8.0), center + way * (radius - 8.0), Color(Color("#69705a"), alpha), 6.0, true)
	draw_circle(center, radius * 0.18, Color(Color("#69705a"), alpha))
	draw_circle(center + Vector2.from_angle(angle - PI / 2.0) * (radius - 3.0), 9.0, Color(Color("#c4603f"), alpha))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		dragging = event.pressed and enabled
		last = (event.position - size / 2.0).angle()
		accept_event()
	elif event is InputEventMouseMotion and dragging:
		var now: float = (event.position - size / 2.0).angle()
		turned.emit(wrapf(now - last, -PI, PI) / TAU)
		last = now
		accept_event()
