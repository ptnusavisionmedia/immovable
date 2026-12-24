extends Control
## Tuas tembak: seret gagang ke ujung kanan. Dilepas sebelum sampai, pegas mengembalikannya.

signal moved(value: float)
signal pulled

const GRIP := 130.0

var enabled := false
var value := 0.0
var dragging := false
var start := 0.0


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	draw_rect(box, Color("#2a1f1a") if enabled else Color("#1c211c"))
	draw_rect(box, Color("#8a5a45") if enabled else Color("#41463a"), false, 2.0)
	var x := value * (size.x - GRIP)
	draw_rect(Rect2(x + 6.0, 6.0, GRIP - 12.0, size.y - 12.0), Color("#b8543d") if enabled else Color("#555a4c"))
	var font := get_theme_default_font()
	var text := "Seret tuas untuk menembak  ›››" if enabled else "Tuas terkunci"
	draw_string(font, Vector2(GRIP, size.y / 2.0 + 7.0), text, HORIZONTAL_ALIGNMENT_CENTER, size.x - GRIP, 20,
		Color("#f1efdf") if enabled else Color("#8b8f80"))


func _set_value(next: float) -> void:
	value = clampf(next, 0.0, 1.0)
	moved.emit(value)
	queue_redraw()


func _process(delta: float) -> void:
	if not dragging and value > 0.0:
		_set_value(value - delta * 2.6)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		# Harus dimulai dari gagang, supaya sentuhan tak sengaja tidak menembak.
		var x := value * (size.x - GRIP)
		if event.pressed and enabled and event.position.x >= x and event.position.x <= x + GRIP:
			dragging = true
			start = event.position.x - x
		else:
			dragging = false
		accept_event()
	elif event is InputEventMouseMotion and dragging:
		_set_value((event.position.x - start) / (size.x - GRIP))
		if value >= 0.98:
			dragging = false
			pulled.emit()
		accept_event()
