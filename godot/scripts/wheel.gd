extends Control
## Roda tangan: putar dengan jari. turned membawa bagian satu putaran.

signal turned(revolutions: float)
signal released

var angle := 0.0
var enabled := true
var dragging := false
var last := 0.0


func _draw() -> void:
	var center := size / 2.0
	var radius := minf(size.x, size.y) / 2.0 - 8.0
	var metal := Color("#b8b39a") if enabled else Color("#6b6a5c")
	draw_circle(center, radius, Color("#20261f"))
	draw_arc(center, radius - 4.0, 0.0, TAU, 64, metal, 9.0, true)
	for i in 6:
		var way := Vector2.from_angle(angle + i * TAU / 6.0)
		draw_line(center, center + way * (radius - 8.0), metal, 7.0, true)
	draw_circle(center, radius * 0.2, metal)
	draw_circle(center + Vector2.from_angle(angle) * (radius - 4.0), 13.0, Color("#c9553a"))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and enabled:
			dragging = true
			last = (event.position - size / 2.0).angle()
		elif dragging:
			dragging = false
			released.emit()
		accept_event()
	elif event is InputEventMouseMotion and dragging and enabled:
		var now: float = (event.position - size / 2.0).angle()
		var step := wrapf(now - last, -PI, PI)
		last = now
		angle += step
		queue_redraw()
		turned.emit(step / TAU)
		accept_event()
