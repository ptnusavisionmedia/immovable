extends RefCounted
## Warna, huruf, tema, dan pembuat elemen yang dipakai semua layar; meniru style.css versi web.

const BG := Color("#101410")
const CREAM := Color("#f1efdf")
const MUTED := Color("#afb2a3")
const COPY := Color("#cbd0bf")
const GOLD := Color("#edb45a")
const AMBER := Color("#d6ae66")
const RED := Color("#c4603f")
const INK := Color("#30372a")
const PAPER := Color("#c8c4a6")

# Target sentuh terkecil. Di ponsel mendatar 720 satuan kira-kira 393 dp, jadi 88 satuan = 48 dp.
const TOUCH := 88.0

# Huruf web: Barlow, Barlow Condensed, IBM Plex Mono, dengan cadangan yang sama.
const FONTS := {
	"sans": ["Barlow", "Segoe UI", "Roboto", "Noto Sans", "sans-serif"],
	"display": ["Impact", "Barlow Condensed", "Arial Narrow", "Roboto Condensed", "sans-serif-condensed"],
	"mono": ["IBM Plex Mono", "Consolas", "Droid Sans Mono", "monospace"],
	"serif": ["Georgia", "Noto Serif", "serif"],
}
# Android menjawab nama huruf yang tidak dikenalnya dengan Roboto biasa, jadi
# daftar di atas berhenti di nama pertama. Di sana pakai nama keluarganya.
const ANDROID_FONTS := {
	"sans": "sans-serif", "display": "sans-serif-condensed", "mono": "monospace", "serif": "serif",
}

static var _fonts := {}
static var _theme: Theme


static func font(kind := "sans", weight := 400, spacing := 0) -> Font:
	var key := "%s/%d/%d" % [kind, weight, spacing]
	if not _fonts.has(key):
		var result: Font
		if spacing == 0:
			var base := SystemFont.new()
			base.font_names = PackedStringArray(FONTS[kind])
			base.font_weight = weight
			if OS.has_feature("android"):
				base.font_names = PackedStringArray([ANDROID_FONTS[kind]])
				if kind == "display":
					base.font_weight = 900
					base.font_stretch = 75
			result = base
		else:
			var spaced := FontVariation.new()
			spaced.base_font = font(kind, weight)
			spaced.spacing_glyph = spacing
			result = spaced
		_fonts[key] = result
	return _fonts[key]


static func icon(name: String) -> Texture2D:
	return load("res://assets/icons/%s.png" % name)


static func box(bg: Color, border: Color, pad_x := 12.0, pad_y := 8.0, left := 1, top := -1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.border_width_left = left
	if top >= 0:
		style.border_width_top = top
	style.set_corner_radius_all(4)
	style.content_margin_left = pad_x
	style.content_margin_right = pad_x
	style.content_margin_top = pad_y
	style.content_margin_bottom = pad_y
	return style


static func _variation(theme: Theme, name: String, normal: StyleBox, active: StyleBox, disabled: StyleBox, color: Color, active_color: Color) -> void:
	theme.set_type_variation(name, "Button")
	for state in ["normal", "hover"]:
		theme.set_stylebox(state, name, normal)
	for state in ["pressed", "hover_pressed"]:
		theme.set_stylebox(state, name, active)
	theme.set_stylebox("disabled", name, disabled)
	for item in ["font_color", "font_hover_color", "font_focus_color", "icon_normal_color", "icon_hover_color", "icon_focus_color"]:
		theme.set_color(item, name, color)
	for item in ["font_pressed_color", "font_hover_pressed_color", "icon_pressed_color", "icon_hover_pressed_color"]:
		theme.set_color(item, name, active_color)
	theme.set_color("font_disabled_color", name, Color(color, 0.42))
	theme.set_color("icon_disabled_color", name, Color(color, 0.42))


static func _dot(diameter: int, color: Color, rim: Color) -> ImageTexture:
	var image := Image.create(diameter, diameter, false, Image.FORMAT_RGBA8)
	var middle := Vector2(diameter, diameter) / 2.0
	for y in diameter:
		for x in diameter:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(middle)
			var paint := color if d < diameter / 2.0 - 3.0 else rim
			paint.a *= clampf(diameter / 2.0 - d, 0.0, 1.0)
			image.set_pixel(x, y, paint)
	return ImageTexture.create_from_image(image)


static func theme() -> Theme:
	if _theme != null:
		return _theme
	var theme := Theme.new()
	theme.default_font = font()
	theme.default_font_size = 19
	theme.set_color("font_color", "Label", CREAM)

	var off := box(Color("#1c221c"), Color("#343a30"))
	# Tombol biasa sama dengan .secondary / .mini-button.
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme.set_stylebox("normal", "Button", box(Color("#252c22"), Color("#515746")))
	theme.set_stylebox("hover", "Button", box(Color("#252c22"), Color("#515746")))
	theme.set_stylebox("pressed", "Button", box(Color("#3a4432"), Color("#b09358")))
	theme.set_stylebox("hover_pressed", "Button", box(Color("#3a4432"), Color("#b09358")))
	theme.set_stylebox("disabled", "Button", off)
	for item in ["font_color", "font_hover_color", "font_focus_color", "icon_normal_color", "icon_hover_color", "icon_focus_color"]:
		theme.set_color(item, "Button", Color("#edecda"))
	for item in ["font_pressed_color", "font_hover_pressed_color", "icon_pressed_color", "icon_hover_pressed_color"]:
		theme.set_color(item, "Button", Color("#ffe2aa"))
	theme.set_color("font_disabled_color", "Button", Color("#edecda", 0.4))
	theme.set_color("icon_disabled_color", "Button", Color("#edecda", 0.4))
	theme.set_constant("h_separation", "Button", 10)
	theme.set_constant("icon_max_width", "Button", 32)
	theme.set_font_size("font_size", "Button", 21)

	var primary := box(GOLD, Color("#eebe6c"))
	_variation(theme, "Primary", primary, box(Color("#fbca77"), Color("#ffde9f")), box(Color("#7d6236"), Color("#7d6236")), Color("#1a1d13"), Color("#1a1d13"))
	_variation(theme, "Station", box(Color("#242d22"), Color("#454e3d")), box(Color("#39412e"), Color("#b09358")), off, CREAM, Color("#f6cc84"))
	_variation(theme, "Alert", box(Color("#4a2a20"), RED), box(Color("#5c3426"), RED), off, Color("#f6d9cc"), Color("#f6d9cc"))
	_variation(theme, "Choice", box(Color("#1d251c"), Color("#505b46")), box(Color("#45442c"), Color("#cfad6a"), 12, 8, 3, 3), box(Color("#1d251c"), Color("#343a30")), Color("#d3dbc6"), Color("#ffe2aa"))
	_variation(theme, "Lethal", box(Color("#1d251c"), Color("#8a4a38")), box(Color("#5a2d22"), Color("#e08a6a"), 12, 8, 3, 3), box(Color("#1d251c"), Color("#4a342c")), Color("#f0b9a4"), Color("#ffd9c9"))
	_variation(theme, "Ghost", StyleBoxEmpty.new(), box(Color("#242d22"), Color("#454e3d")), StyleBoxEmpty.new(), Color("#d0d3c2"), CREAM)

	theme.set_stylebox("panel", "PanelContainer", box(Color("#20271ef7"), Color("#63694f"), 18, 14))
	var track := box(Color("#111710"), Color("#525840"), 0, 4)
	theme.set_stylebox("slider", "HSlider", track)
	theme.set_stylebox("grabber_area", "HSlider", box(Color("#8a743f"), Color("#8a743f"), 0, 4))
	theme.set_stylebox("grabber_area_highlight", "HSlider", box(Color("#a98d4a"), Color("#a98d4a"), 0, 4))
	var knob := _dot(48, Color("#e1b366"), Color("#3a3322"))
	for item in ["grabber", "grabber_highlight", "grabber_disabled"]:
		theme.set_icon(item, "HSlider", knob if item != "grabber_disabled" else _dot(48, Color("#6b6a5c"), Color("#33332b")))
	_theme = theme
	return theme


# ---- Pembuat elemen ----

static func label(parent: Node, text := "", size := 19, color := CREAM, face: Font = null) -> Label:
	var made := Label.new()
	made.text = text
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	made.add_theme_font_size_override("font_size", size)
	made.add_theme_color_override("font_color", color)
	if face != null:
		made.add_theme_font_override("font", face)
	parent.add_child(made)
	return made


## Teks satu baris yang tidak boleh terlipat.
static func line(parent: Node, text := "", size := 19, color := CREAM, face: Font = null) -> Label:
	var made := label(parent, text, size, color, face)
	made.autowrap_mode = TextServer.AUTOWRAP_OFF
	made.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return made


static func eyebrow(parent: Node, text: String, color := AMBER, size := 14) -> Label:
	return label(parent, text.to_upper(), size, color, font("mono", 600, 2))


static func button(parent: Node, text: String, action: Callable, variation := "", icon_name := "", expand := true) -> Button:
	var made := Button.new()
	made.text = text
	made.theme_type_variation = variation
	made.custom_minimum_size = Vector2(TOUCH, TOUCH)
	made.focus_mode = Control.FOCUS_NONE
	# PASS: geser jari di atas tombol tetap menggulung panel.
	made.mouse_filter = Control.MOUSE_FILTER_PASS
	made.add_theme_font_override("font", font("sans", 600))
	if icon_name != "":
		made.icon = icon(icon_name)
		made.expand_icon = false
	if expand:
		made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if action.is_valid():
		made.pressed.connect(action)
	parent.add_child(made)
	return made


static func row(parent: Node, gap := 8) -> HBoxContainer:
	var made := HBoxContainer.new()
	made.add_theme_constant_override("separation", gap)
	made.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(made)
	return made


static func column(parent: Node, gap := 8) -> VBoxContainer:
	var made := VBoxContainer.new()
	made.add_theme_constant_override("separation", gap)
	made.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(made)
	return made


static func flow(parent: Node, gap := 8) -> HFlowContainer:
	var made := HFlowContainer.new()
	made.add_theme_constant_override("h_separation", gap)
	made.add_theme_constant_override("v_separation", gap)
	made.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(made)
	return made


static func card(parent: Node, style: StyleBox, gap := 2) -> VBoxContainer:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", style)
	frame.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(frame)
	return column(frame, gap)


## Catatan kertas (.paper-note): judul kecil dan isi di atas warna kertas.
static func paper(parent: Node, title: String, text := "") -> Array:
	var inner := card(parent, box(PAPER, Color("#aa9864"), 12, 6, 4))
	var head := eyebrow(inner, title, Color("#50533e"), 12)
	var body := label(inner, text, 17, INK, font("mono", 600))
	return [inner.get_parent(), body, head]


## Kartu lapangan (.field-card): PENGAMAT, KARTU CUACA, KONVOI.
static func field(parent: Node, title: String) -> Array:
	var inner := card(parent, box(Color("#36392a"), Color("#777759"), 10, 6))
	eyebrow(inner, title, Color("#dfbd79"), 12)
	var body := label(inner, "", 16, Color("#e2dbc2"), font("mono"))
	return [inner.get_parent(), body]


static func alarm(panel: Control, on: bool) -> void:
	panel.add_theme_stylebox_override("panel", box(Color("#36392a"), RED if on else Color("#777759"), 10, 6))


static func rule(parent: Node, color := Color("#404b3a")) -> void:
	var made := ColorRect.new()
	made.color = color
	made.custom_minimum_size = Vector2(0, 1)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(made)


static func clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


static func place(control: Control, anchors: Array, offsets: Array) -> void:
	# Kanan dan bawah dulu: Godot menahan jangkar kiri/atas yang melewati lawannya.
	for side in [SIDE_RIGHT, SIDE_BOTTOM, SIDE_LEFT, SIDE_TOP]:
		control.set_anchor_and_offset(side, anchors[side], offsets[side])


static func fill(control: Control) -> void:
	place(control, [0, 0, 1, 1], [0, 0, 0, 0])
