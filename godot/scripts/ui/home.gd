extends Control
## Layar awal: sampul, judul, tombol utama, dan ringkasan misi terpilih.

const Kit := preload("res://scripts/ui/kit.gd")
const STRIP := 116.0
const FOOT := 40.0

var main
var game
var thumb: AtlasTexture
var grid_label: Label
var number_label: Label
var title_label: Label
# Dilebarkan main.gd sampai tepi layar di ponsel berponi.
var backdrops: Array[Control] = []
var strip_style: StyleBoxFlat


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
	Kit.place(cover, [0, 0, 1, 1], [0, main.TOP, 0, -STRIP - FOOT])
	_shade([0.0, 0.2, 0.36, 0.57, 0.75], [0.97, 0.91, 0.72, 0.18, 0.0], Vector2.RIGHT)
	_shade([0.0, 0.25, 0.86, 1.0], [0.21, 0.0, 0.0, 0.63], Vector2.DOWN)

	var hero := Kit.column(self, 8)
	Kit.place(hero, [0, 0, 0, 1], [68, main.TOP + 14, 600, -STRIP - FOOT - 8])
	hero.alignment = BoxContainer.ALIGNMENT_CENTER
	var era := Kit.row(hero, 10)
	var dash := ColorRect.new()
	dash.color = Color("#d5a453")
	dash.custom_minimum_size = Vector2(33, 2)
	dash.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	era.add_child(dash)
	Kit.line(era, "★  FRONT BARAT / 1944", 15, Color("#e5bb71"), Kit.font("mono", 600, 3))
	Kit.line(hero, "IMMOVABLE", 112, Color("#eeebd9"), Kit.font("display"))
	Kit.label(hero, "SIMULATOR OPERATOR ARTILERI", 19, Color("#d2a858"), Kit.font("mono", 600, 2))
	Kit.label(hero, "Di balik baja turret, radio adalah satu-satunya suara dari luar. Hitung bidikan, putar turret, dan pandu konvoi Sekutu menembus kabut Greyford.", 19, Color("#c3c6b7"))
	var space := Control.new()
	space.custom_minimum_size.y = 10
	hero.add_child(space)
	var buttons := Kit.row(hero, 12)
	for entry in [["Mulai misi", "start", "Primary", "play"], ["Satu malam", "night", "", ""], ["Panduan", "guide", "", "book"]]:
		var button := Kit.button(buttons, entry[0], main.act.bind(entry[1]), entry[2], entry[3], false)
		button.custom_minimum_size.x = 150

	var caption := Kit.line(self, "——  INTERIOR TURRET  /  GREYFORD", 13, Color("#dcd7b8"), Kit.font("mono", 600, 2))
	Kit.place(caption, [1, 1, 1, 1], [-430, -STRIP - FOOT - 36, -30, -STRIP - FOOT - 12])
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_strip()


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
	Kit.place(rect, [0, 0, 1, 1], [0, main.TOP, 0, -STRIP - FOOT])


func _strip() -> void:
	var strip := PanelContainer.new()
	var style := Kit.box(Color("#1b211b"), Color("#605b3f"), 68, 14, 0, 1)
	strip_style = style
	style.set_corner_radius_all(0)
	style.border_width_right = 0
	style.border_width_bottom = 0
	strip.add_theme_stylebox_override("panel", style)
	add_child(strip)
	Kit.place(strip, [0, 1, 1, 1], [0, -STRIP - FOOT, 0, -FOOT])
	var line := Kit.row(strip, 48)

	var link := Kit.row(line, 18)
	thumb = AtlasTexture.new()
	thumb.atlas = load("res://assets/map.png")
	var picture := TextureButton.new()
	picture.texture_normal = thumb
	picture.ignore_texture_size = true
	picture.stretch_mode = TextureButton.STRETCH_SCALE
	picture.custom_minimum_size = Vector2(108, Kit.TOUCH)
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	picture.modulate = Color(0.82, 0.85, 0.74)
	picture.pressed.connect(main.act.bind("brief"))
	link.add_child(picture)
	grid_label = Kit.line(picture, "", 14, Color("#e0d9b9"), Kit.font("mono", 700))
	Kit.place(grid_label, [1, 1, 1, 1], [-34, -22, -4, -2])
	var words := Kit.column(link, 2)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.custom_minimum_size.x = 330
	number_label = Kit.eyebrow(words, "")
	title_label = Kit.label(words, "", 27, Kit.CREAM, Kit.font("sans", 600))

	for entry in [["fog", "Jarak pandang", "Kabut rapat"], ["clock", "Berkas misi", "%d misi · 3 peluru" % game.missions.size()]]:
		var datum := Kit.row(line, 12)
		var icon := TextureRect.new()
		icon.texture = Kit.icon(entry[0])
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(30, 30)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.modulate = Color("#a8ad96")
		datum.add_child(icon)
		var text := Kit.column(datum, 0)
		text.alignment = BoxContainer.ALIGNMENT_CENTER
		Kit.line(text, entry[1].to_upper(), 12, Color("#949b88"), Kit.font("mono", 600, 2))
		Kit.line(text, entry[2], 18, Color("#c8cbb9"))

	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(space)
	var pick := Kit.button(line, "Pilih misi", main.act.bind("brief"), "", "log", false)
	pick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pick.custom_minimum_size.x = 170

	var foot := Kit.row(self, 12)
	Kit.place(foot, [0, 1, 1, 1], [68, -FOOT, -30, 0])
	var status := Kit.line(foot, "●  Sistem siap", 14, Color("#a2aa95"), Kit.font("mono", 500, 1))
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Kit.line(foot, "Headphone direkomendasikan", 14, Color("#a5ac99"))


func refresh() -> void:
	var def: Dictionary = game.selected
	number_label.text = "MISI " + def.number
	title_label.text = def.title
	grid_label.text = def.grid
	# Potongan peta di sekitar sasaran (peta 1400×960 = dua kali satuan peta).
	var size_px := Vector2(324, 240)
	var at := Vector2(def.target[0], def.target[1]) * 2.0 - size_px / 2.0
	thumb.region = Rect2(at.clamp(Vector2.ZERO, Vector2(1400, 960) - size_px), size_px)
