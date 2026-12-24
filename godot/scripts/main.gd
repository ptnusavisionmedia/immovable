extends Node
## Layar ponsel: tombol stasiun di bawah, panel stasiun di kanan, subtitle radio di kiri.

const Content := preload("res://scripts/content.gd")
const Ballistics := preload("res://scripts/ballistics.gd")
const Game := preload("res://scripts/game.gd")
const TurretView := preload("res://scripts/turret_view.gd")
const MapSheet := preload("res://scripts/map_sheet.gd")
const Wheel := preload("res://scripts/wheel.gd")
const PullLever := preload("res://scripts/pull_lever.gd")

const CREAM := Color("#f1efdf")
const MUTED := Color("#afb2a3")
const GOLD := Color("#edb45a")
const PANEL := Color("#1b211c")
const LINE := Color("#41463a")
const STATIONS := [["seat", "Kursi"], ["radio", "Radio"], ["panel", "Panel bidik"], ["map", "Meja peta"], ["loader", "Pemuat"]]
const DIAL_STEP := {"az": 30.0, "el": 10.0}

var game := Game.new()
var view: Node3D
var station := "seat"
var voice := AudioStreamPlayer.new()
var queue: Array = []
var muted := false

var root: Control
var title: Label
var objective: Label
var counter: Label
var nav := {}
var panels := {}
var subtitle: PanelContainer
var subtitle_label: Label
var subtitle_text: Label
var summary: Control
var summary_text: Label

var radio_status: Label
var receive_button: Button
var map_sheet: Control
var map_read: Label
var aim_note: Label
var read := {}
var wheels := {}
var holds := {}
var held := {}
var load_status: Label
var panel_load: Label
var lever: Control
var loader_buttons := {}


func _ready() -> void:
	view = TurretView.new()
	add_child(view)
	add_child(voice)
	voice.finished.connect(_next_clip)
	_build()
	game.changed.connect(refresh)
	game.said.connect(_on_said)
	game.fired.connect(view.shot)
	get_viewport().size_changed.connect(_safe_area)
	_safe_area()
	_restart()


func _restart() -> void:
	game.start()
	queue.clear()
	voice.stop()
	summary.hide()
	visit("seat")
	_on_said([Content.MISSION.call], "Panggilan masuk")
	refresh()


# ---- Bangunan UI ----

func _box(color: Color, border: Color, pad := 14) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(pad)
	return style


func _theme() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 21
	for state in [["normal", "#2b3327", "#59614b"], ["hover", "#353f2f", "#727861"], ["pressed", "#4a4a2c", "#edb45a"], ["disabled", "#1d221d", "#33382f"]]:
		theme.set_stylebox(state[0], "Button", _box(Color(state[1]), Color(state[2]), 10))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme.set_color("font_color", "Button", CREAM)
	theme.set_color("font_hover_color", "Button", CREAM)
	theme.set_color("font_pressed_color", "Button", GOLD)
	theme.set_color("font_disabled_color", "Button", Color("#6f7466"))
	theme.set_color("font_color", "Label", CREAM)
	theme.set_stylebox("panel", "PanelContainer", _box(Color(PANEL, 0.96), LINE))
	return theme


func _label(parent: Node, text := "", size := 21, color := CREAM) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _button(parent: Node, text: String, action: Callable, height := 72, wide := true) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, height)
	button.focus_mode = Control.FOCUS_NONE
	if wide:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _row(parent: Node, gap := 10) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", gap)
	parent.add_child(row)
	return row


func _column(parent: Node, gap := 10) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", gap)
	parent.add_child(column)
	return column


func _place(control: Control, anchors: Array, offsets: Array) -> void:
	# Kanan dan bawah dulu: Godot menahan jangkar kiri/atas yang melewati lawannya.
	for side in [SIDE_RIGHT, SIDE_BOTTOM, SIDE_LEFT, SIDE_TOP]:
		control.set_anchor_and_offset(side, anchors[side], offsets[side])


func _build() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	root = Control.new()
	root.theme = _theme()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	var top := PanelContainer.new()
	root.add_child(top)
	_place(top, [0, 0, 1, 0], [0, 0, 0, 72])
	var top_row := _row(top, 18)
	var names := _column(top_row, 0)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title = _label(names, "IMMOVABLE  ·  MISI 01  ·  " + Content.MISSION.title.to_upper(), 17, GOLD)
	objective = _label(names, "", 20)
	counter = _label(top_row, "", 20, MUTED)
	counter.autowrap_mode = TextServer.AUTOWRAP_OFF
	counter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var mute := _button(top_row, "Suara: hidup", func(): pass, 48, false)
	mute.pressed.connect(func():
		muted = not muted
		mute.text = "Suara: mati" if muted else "Suara: hidup"
		voice.volume_db = -80.0 if muted else 0.0)

	var bar := PanelContainer.new()
	root.add_child(bar)
	_place(bar, [0, 1, 1, 1], [0, -96, 0, 0])
	var bar_row := _row(bar)
	for entry in STATIONS:
		nav[entry[0]] = _button(bar_row, entry[1], visit.bind(entry[0]), 64)
		nav[entry[0]].toggle_mode = true

	for entry in STATIONS.slice(1):
		var panel := PanelContainer.new()
		root.add_child(panel)
		_place(panel, [1, 0, 1, 1], [-_panel_width(entry[0]) - 8, 80, -8, -104])
		panels[entry[0]] = panel
	_build_radio(_column(panels.radio, 14))
	_build_panel(_column(panels.panel, 8))
	_build_map(_column(panels.map, 8))
	_build_loader(_column(panels.loader, 10))

	subtitle = PanelContainer.new()
	root.add_child(subtitle)
	_place(subtitle, [0, 1, 0, 1], [8, -104, 660, -104])
	subtitle.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var words := _column(subtitle, 4)
	var head := _row(words)
	subtitle_label = _label(head, "", 15, GOLD)
	subtitle_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(head, "Tutup", subtitle.hide, 40, false)
	subtitle_text = _label(words, "", 21)

	summary = ColorRect.new()
	summary.color = Color(0.04, 0.05, 0.04, 0.88)
	root.add_child(summary)
	_place(summary, [0, 0, 1, 1], [0, 0, 0, 0])
	var middle := CenterContainer.new()
	summary.add_child(middle)
	_place(middle, [0, 0, 1, 1], [0, 0, 0, 0])
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(720, 0)
	middle.add_child(card)
	var lines := _column(card, 14)
	_label(lines, "LAPORAN AKHIR", 16, GOLD)
	summary_text = _label(lines, "", 22)
	var choices := _row(lines)
	_button(choices, "Main lagi", _restart)
	_button(choices, "Keluar", func(): get_tree().quit())


func _build_radio(box: VBoxContainer) -> void:
	_label(box, "STASIUN 01", 15, GOLD)
	_label(box, "Radio lapangan", 32)
	radio_status = _label(box, "", 21, MUTED)
	receive_button = _button(box, "Terima panggilan", game.receive, 96)
	_button(box, "Ulangi laporan terakhir", func(): _on_said(last_keys, last_label), 72)
	_button(box, "Buka meja peta", visit.bind("map"), 72)


func _build_map(box: VBoxContainer) -> void:
	map_sheet = MapSheet.new()
	map_sheet.game = game
	map_sheet.custom_minimum_size = Vector2(600, 411)
	box.add_child(map_sheet)
	map_read = _label(box, "", 18)
	var row := _row(box, 6)
	for step in [["‹ 0,5°", -0.5, 0.0], ["0,5° ›", 0.5, 0.0], ["− 10 m", 0.0, -10.0], ["+ 10 m", 0.0, 10.0]]:
		_button(row, step[0], func(): game.set_plot(game.plot_bearing + step[1], game.plot_range + step[2]), 52)
	_button(row, "Ke panel ›", visit.bind("panel"), 52)


func _build_panel(box: VBoxContainer) -> void:
	aim_note = _label(box, "", 17, MUTED)
	var row := _row(box, 16)
	for axis in ["az", "el"]:
		var side := _column(row, 4)
		side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_label(side, "AZIMUT" if axis == "az" else "ELEVASI", 15, GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		read[axis] = _label(side, "", 34)
		read[axis].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var wheel := Wheel.new()
		wheel.custom_minimum_size = Vector2(0, 180)
		wheel.turned.connect(func(rev: float): game.turn(axis, rev * DIAL_STEP[axis]))
		wheel.released.connect(game.settle)
		side.add_child(wheel)
		wheels[axis] = wheel
		var nudges := _row(side, 6)
		for way in [-1, 1]:
			var button := _button(nudges, "− 0,1" if way < 0 else "+ 0,1", func(): pass, 56)
			button.button_down.connect(_hold.bind(axis, way))
			button.button_up.connect(_let_go.bind(button))
			holds[button] = [axis, way]
	panel_load = _label(box, "", 17, MUTED)
	lever = PullLever.new()
	lever.custom_minimum_size = Vector2(0, 72)
	lever.moved.connect(view.set_lever)
	lever.pulled.connect(func(): game.fire())
	box.add_child(lever)


func _build_loader(box: VBoxContainer) -> void:
	_label(box, "STASIUN 04", 15, GOLD)
	_label(box, "Pemuat", 32)
	load_status = _label(box, "", 20, MUTED)
	var shells := _row(box, 8)
	for shell in Content.SHELLS:
		loader_buttons[shell] = _button(shells, "%s\n%s" % [shell, Content.SHELLS[shell].kind], game.take_shell.bind(shell), 80)
	loader_buttons["arm"] = _button(box, "Cabut pen pengaman Godam", game.arm, 56)
	var work := _row(box, 8)
	loader_buttons["ram"] = _button(work, "1 · Dorong peluru", game.ram, 80)
	loader_buttons["bag"] = _button(work, "2 · Kantong mesiu", game.add_bag, 80)
	loader_buttons["breech"] = _button(box, "3 · Tutup sungsang", game.breech, 80)
	loader_buttons["unload"] = _button(box, "Kosongkan kamar", game.unload, 52)


# ---- Masukan ----

func _panel_width(name: String) -> float:
	return 628.0 if name == "map" else 540.0


func visit(name: String) -> void:
	station = name
	view.view(name)
	for key in panels:
		panels[key].visible = key == name
	for key in nav:
		nav[key].button_pressed = key == name
	# Di stasiun, subtitle menyempit supaya tidak tertimpa panel.
	subtitle.offset_right = 660.0 if name == "seat" else root.size.x - _panel_width(name) - 16.0
	held.clear()
	refresh()


func _hold(axis: String, way: int) -> void:
	held = {"axis": axis, "way": way, "time": 0.0}
	game.turn(axis, 0.1 * way)


func _let_go(_button_node: Button) -> void:
	held = {}
	game.settle()


func _notification(what: int) -> void:
	# Tombol kembali Android: dari stasiun ke kursi, dari kursi keluar.
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if station == "seat":
			get_tree().quit()
		else:
			visit("seat")


func _safe_area() -> void:
	# Poni dan sudut bulat ponsel: seluruh UI digeser masuk ke area aman.
	var screen := get_viewport().get_visible_rect().size
	var inset := Vector4.ZERO
	if OS.has_feature("mobile"):
		var window := Vector2(DisplayServer.window_get_size())
		var safe := Rect2(DisplayServer.get_display_safe_area())
		var scale := screen / window
		inset = Vector4(maxf(0, safe.position.x), maxf(0, safe.position.y),
			maxf(0, window.x - safe.end.x), maxf(0, window.y - safe.end.y)) * Vector4(scale.x, scale.y, scale.x, scale.y)
	root.position = Vector2(inset.x, inset.y)
	root.size = screen - Vector2(inset.x + inset.z, inset.y + inset.w)
	visit.call_deferred(station)


func _process(delta: float) -> void:
	game.tick(minf(delta, 0.25))
	if not held.is_empty():
		held.time += delta
		if held.time > 0.3:
			var rate: float = DIAL_STEP[held.axis] * 0.5
			game.turn(held.axis, held.way * rate * minf(1.0, (held.time - 0.3) / 1.5) * delta)
	view.set_gun(game.az, game.el)
	view.set_loader(game.gun, game.busy)


# ---- Suara ----

var last_keys: Array = []
var last_label := ""


func _on_said(keys: Array, label: String) -> void:
	last_keys = keys
	last_label = label
	subtitle_label.text = "POS GREYFORD  ·  " + label.to_upper()
	subtitle_text.text = " ".join(PackedStringArray(keys.map(func(k): return Content.LINES[k])))
	subtitle.show()
	queue = keys.duplicate()
	voice.stop()
	_next_clip()


func _next_clip() -> void:
	if queue.is_empty():
		if game.over():
			_show_summary()
		return
	voice.stream = load("res://audio/%s.mp3" % queue.pop_front())
	voice.play()


func _show_summary() -> void:
	var won: bool = game.phase == "won"
	var text := "Misi selesai\n%s\n\n" % game.outcome.win if won else "Misi gagal\n%s\n\n" % game.failed
	text += "Peluru dipakai: %d dari %d\nWarga tewas: %d" % [game.shots.size(), Game.STOCK, game.civil]
	if not game.sites_hit.is_empty():
		text += "  (%s)" % ", ".join(PackedStringArray(game.sites_hit))
	summary_text.text = text
	summary.show()


# ---- Tampilan ----

func _deg(value: float) -> String:
	return ("%.1f°" % value).replace(".", ",")


func refresh() -> void:
	if not is_instance_valid(lever):
		return
	var objectives := {
		"call": "Radio berbunyi. Buka stasiun radio.",
		"order": "Bidik petak %s di peta, muat, lalu tembak." % Content.MISSION.grid,
		"waiting": "Tunggu laporan pengamat.",
		"retry": "Koreksi bidikan sesuai laporan, muat lagi, tembak.",
		"won": "Misi selesai.",
		"lost": "Misi gagal.",
	}
	objective.text = objectives[game.phase]
	counter.text = "Peluru %d" % game.shells

	radio_status.text = "Panggilan masuk dari Pos Greyford." if game.phase == "call" else "Perintah: %s. Angin dari %s, %s: peluru terdorong ke %s sekitar %d m pada jarak 4 km." % [
		Content.MISSION.request, game.wind.from, game.wind.strength, game.wind.to, game.wind.drift]
	receive_button.visible = game.phase == "call"

	map_sheet.queue_redraw()
	var table: PackedStringArray = []
	for charge in [1, 2, 3]:
		var angle := Ballistics.elevation_for(charge, game.plot_range)
		table.append("isian %d: %s" % [charge, _deg(angle) if angle >= 0.0 else "—"])
	map_read.text = "Azimut %s · %d m   |   elevasi %s" % [_deg(game.plot_bearing), game.plot_range, " · ".join(table)]

	aim_note.text = "Catatan peta: azimut %s, jarak %d m.\nElevasi: %s" % [_deg(game.plot_bearing), game.plot_range, " · ".join(table)]
	read.az.text = _deg(game.az)
	read.el.text = _deg(game.el)
	for axis in wheels:
		wheels[axis].enabled = game.can_edit()
		wheels[axis].queue_redraw()
	for button in holds:
		button.disabled = not game.can_edit()

	var gun: Dictionary = game.gun
	var state := "Kamar: %s · mesiu %d · sungsang %s" % [gun.shell if gun.shell != "" else "kosong", gun.charge, "tertutup" if gun.closed else "terbuka"]
	panel_load.text = state + ("" if game.can_fire() else "  —  isi dulu di Pemuat.")
	load_status.text = state + ("\nDi baki: %s" % gun.tray if gun.tray != "" else "") + ("\nBelum ada perintah. Terima panggilan radio dulu." if game.phase == "call" else "")
	lever.enabled = game.can_fire()
	lever.queue_redraw()

	for shell in Content.SHELLS:
		loader_buttons[shell].disabled = not game.can_load() or gun.closed or gun.shell != ""
	var needs_arm: bool = gun.tray != "" and Content.SHELLS[gun.tray].lethal and not gun.armed
	loader_buttons.arm.visible = needs_arm
	loader_buttons.arm.disabled = not game.can_load()
	loader_buttons.ram.disabled = not game.can_ram()
	loader_buttons.bag.disabled = not game.can_bag()
	loader_buttons.breech.text = "Buka sungsang" if gun.closed else "3 · Tutup sungsang"
	loader_buttons.breech.disabled = not game.can_breech()
	loader_buttons.unload.disabled = not game.can_unload()
