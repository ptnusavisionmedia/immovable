extends PanelContainer
## Dasar panel stasiun: bingkai, gulir, kepala, dan tombol perbaikan.
## Elemen dibuat sekali; refresh() hanya memperbarui isinya supaya seretan jari tidak terputus.

const Kit := preload("res://scripts/ui/kit.gd")
const Game := preload("res://scripts/game.gd")

var main
var game
var box: VBoxContainer
var heading: VBoxContainer
var fix_button: Button
var scroll: ScrollContainer


func setup(owner_node) -> void:
	main = owner_node
	game = owner_node.game
	add_theme_stylebox_override("panel", Kit.box(Color("#1f261df8"), Color("#63694f"), 16, 12, 1, 3))
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	box = Kit.column(scroll, 8)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_build()


func to_top() -> void:
	scroll.scroll_vertical = 0


func head(number: String, title: String) -> void:
	heading = Kit.column(box, 0)
	Kit.eyebrow(heading, "Stasiun " + number, Kit.AMBER, 13)
	Kit.label(heading, title, 28, Kit.CREAM, Kit.font("sans", 700))


func add_fix() -> void:
	fix_button = Kit.button(box, "", main.act.bind("fix"), "Alert", "", 56)


func refresh() -> void:
	if fix_button != null:
		var label: String = game.fix_label(game.m.view)
		fix_button.visible = label != ""
		fix_button.text = label
	_refresh()
	# Lampu padam: isi panel nyaris tak terlihat kecuali kepala dan tombol perbaikan.
	var dark: bool = game.blackout()
	for child in box.get_children():
		child.modulate.a = 0.16 if dark and child != heading and child != fix_button else 1.0


func _build() -> void:
	pass


func _refresh() -> void:
	pass


## Dipanggil tiap bingkai selama panel terlihat.
func tick(_delta: float) -> void:
	pass
