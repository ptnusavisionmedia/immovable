extends Control
## Layar awal gaya game ponsel: sampul penuh, judul di kiri atas, kartu misi di
## jempol kiri, dan tombol main di jempol kanan.

const Kit := preload("res://scripts/ui/kit.gd")
const EDGE := 40.0
const ACTIONS := 500.0
const CARD := 640.0

var main
var game
var mission_card: Button
var play_button: Button
var night_button: Button
var thumb: AtlasTexture
var grid_label: Label
var number_label: Label
var title_label: Label
# Dilebarkan main.gd sampai tepi layar di ponsel berponi.
var backdrops: Array[Control] = []


func setup(owner_node) -> void:
	main = owner_node
	game = owner_node.game
	mouse_filter = Control.MOUSE_FILTER_STOP
	Kit.fill(self)

	var cover := TextureRect.new()
	cover.texture = load("res://assets/cover.jpg")
	cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cover)
	backdrops.append(cover)
	Kit.fill(cover)
	_shade([0.0, 0.3, 0.64], [0.9, 0.62, 0.0], Vector2.RIGHT)
	_shade([0.0, 0.22, 0.5, 1.0], [0.4, 0.0, 0.0, 0.92], Vector2.DOWN)

	_title()
	_mission_card()
	_actions()


func _shade(offsets: Array, alphas: Array, way: Vector2) -> void:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array(offsets)
	ramp.colors = PackedColorArray(alphas.map(func(a): return Color(0.043, 0.063, 0.047, a)))
	var texture := GradientTexture2D.new()
	texture.gradient = ramp
	texture.fill_to = way
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	backdrops.append(rect)
	Kit.fill(rect)


func _title() -> void:
	var head := Kit.column(self, 4)
	Kit.place(head, [0, 0, 0, 0], [EDGE, 28, 760, 300])
	Kit.line(head, "★  FRONT BARAT / 1944", 18, Color("#e5bb71"), Kit.font("mono", 600, 3))
	Kit.line(head, "IMMOVABLE", 116, Color("#eeebd9"), Kit.font("display"))
	Kit.line(head, "SIMULATOR OPERATOR ARTILERI", 23, Color("#d2a858"), Kit.font("mono", 600, 2))
	var hint := Kit.row(head, 10)
	_picture(hint, "headphones", 26, Color("#a5ac99"))
	Kit.line(hint, "Headphone direkomendasikan", 20, Color("#a5ac99"))


func _picture(parent: Node, icon_name: String, side: float, tint: Color) -> void:
	var picture := TextureRect.new()
	picture.texture = Kit.icon(icon_name)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(side, side)
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	picture.modulate = tint
	parent.add_child(picture)


## Tombol di atas sampul perlu latar yang hampir pekat supaya terbaca.
func _solid(button: Button, border := Color("#6a6f58")) -> void:
	var normal := Kit.box(Color("#161d17ee"), border)
	normal.set_corner_radius_all(10)
	var pressed := Kit.box(Color("#3a4432"), Color("#b09358"))
	pressed.set_corner_radius_all(10)
	for state in ["normal", "hover"]:
		button.add_theme_stylebox_override(state, normal)
	for state in ["pressed", "hover_pressed"]:
		button.add_theme_stylebox_override(state, pressed)


## Seluruh kartu bisa disentuh untuk memilih misi.
func _mission_card() -> void:
	mission_card = Kit.button(self, "", main.act.bind("brief"), "", "", false)
	_solid(mission_card)
	Kit.place(mission_card, [0, 1, 0, 1], [EDGE, -EDGE - 172, EDGE + CARD, -EDGE])
	var line := Kit.row(mission_card, 22)
	Kit.place(line, [0, 0, 1, 1], [16, 16, -16, -16])

	thumb = AtlasTexture.new()
	thumb.atlas = load("res://assets/map.png")
	var map := TextureRect.new()
	map.texture = thumb
	map.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map.custom_minimum_size = Vector2(186, 140)
	map.modulate = Color(0.82, 0.85, 0.74)
	line.add_child(map)
	grid_label = Kit.line(map, "", 18, Color("#e0d9b9"), Kit.font("mono", 700))
	Kit.place(grid_label, [1, 1, 1, 1], [-42, -28, -6, -4])

	var words := Kit.column(line, 2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	number_label = Kit.eyebrow(words, "", Kit.AMBER, 18)
	title_label = Kit.label(words, "", 32, Kit.CREAM, Kit.font("sans", 600))
	Kit.line(words, "Ketuk untuk ganti misi  ›", 20, Color("#afb2a3"))
	_through(mission_card)
	# Di layar 16:9 berponi kartunya menyempit supaya tidak tertimpa tombol.
	resized.connect(func(): mission_card.offset_right = EDGE + minf(CARD, size.x - EDGE * 2.0 - ACTIONS - 24.0))


## Sentuhan di isi tombol harus sampai ke tombolnya.
func _through(button: Button) -> void:
	for child in button.find_children("*", "Control", true, false):
		child.mouse_filter = Control.MOUSE_FILTER_IGNORE


## Ikon dan tulisan berdampingan di tengah tombol, berapa pun lebarnya.
func _face(button: Button, icon_name: String, side: float, title: String, size_px: int, tint: Color, note := "") -> void:
	var line := Kit.row(button, 16)
	Kit.fill(line)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	_picture(line, icon_name, side, tint)
	var words := Kit.column(line, 0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	Kit.line(words, title, size_px, tint, Kit.font("sans", 700))
	if note != "":
		Kit.line(words, note, 19, Color("#afb2a3"))
	_through(button)


func _actions() -> void:
	var stack := Kit.column(self, 12)
	Kit.place(stack, [1, 1, 1, 1], [-EDGE - ACTIONS, -EDGE - 272, -EDGE, -EDGE])
	var others := Kit.row(stack, 12)
	night_button = Kit.button(others, "", main.act.bind("night"))
	_solid(night_button)
	night_button.custom_minimum_size.y = 112
	_face(night_button, "clock", 40, "Satu malam", 27, Kit.CREAM, "%d misi · %d peluru" % [game.missions.size(), game.NIGHT.stock])
	var guide := Kit.button(others, "", main.act.bind("guide"), "", "", false)
	_solid(guide)
	guide.custom_minimum_size = Vector2(188, 112)
	_face(guide, "book", 36, "Panduan", 26, Kit.CREAM)

	play_button = Kit.button(stack, "", main.act.bind("start"), "Primary")
	play_button.custom_minimum_size.y = 148
	_face(play_button, "play", 48, "Mulai misi", 44, Kit.INK)


func refresh() -> void:
	var def: Dictionary = game.selected
	number_label.text = "MISI " + def.number
	title_label.text = def.title
	grid_label.text = def.grid
	# Potongan peta di sekitar sasaran (peta 1400×960 = dua kali satuan peta).
	var size_px := Vector2(324, 240)
	var at := Vector2(def.target[0], def.target[1]) * 2.0 - size_px / 2.0
	thumb.region = Rect2(at.clamp(Vector2.ZERO, Vector2(1400, 960) - size_px), size_px)
