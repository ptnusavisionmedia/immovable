extends Control
## Tabel tembak: tujuh baris di sekitar jarak benang, dua baris pengapit ditandai.

const Kit := preload("res://scripts/ui/kit.gd")
const Game := preload("res://scripts/game.gd")
const CAPTION := 22.0
const ROW := 22.0

var rows: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	custom_minimum_size = Vector2(0, CAPTION + ROW * 8 + 1)


func show_range(distance: float) -> void:
	rows = Game.fire_table(distance)
	queue_redraw()


func _draw() -> void:
	var mono := Kit.font("mono", 600)
	draw_rect(Rect2(Vector2.ZERO, size), Kit.PAPER)
	draw_rect(Rect2(0, 0, size.x, CAPTION), Color("#36392a"))
	draw_string(mono, Vector2(0, 16), "TABEL TEMBAK · elevasi (°)", HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, Color("#dfbd79"))
	var column := size.x / 4.0
	var table: Array = [["Jarak m", "Isian 1", "Isian 2", "Isian 3", false]] + rows
	for i in table.size():
		var y := CAPTION + i * ROW
		var row: Array = table[i]
		if row[4]:
			draw_rect(Rect2(0, y, size.x, ROW), Color("#ece5c2"))
			draw_rect(Rect2(0, y, column, ROW), Color("#e1b366"))
		for c in 4:
			draw_string(mono, Vector2(c * column, y + 16.0), row[c], HORIZONTAL_ALIGNMENT_CENTER, column, 15, Color("#2c3327"))
		draw_line(Vector2(0, y + ROW), Vector2(size.x, y + ROW), Color("#8f8b6d"), 1.0)
	for c in range(1, 4):
		draw_line(Vector2(c * column, CAPTION), Vector2(c * column, size.y), Color("#8f8b6d"), 1.0)
