extends Node
## Susunan layar versi web untuk ponsel: bilah atas, ruang turret, panel stasiun, subtitle, bilah stasiun.

const Kit := preload("res://scripts/ui/kit.gd")
const Game := preload("res://scripts/game.gd")
const Data := preload("res://scripts/content.gd")
const TurretView := preload("res://scripts/turret_view.gd")
const Audio := preload("res://scripts/audio.gd")
const Home := preload("res://scripts/ui/home.gd")
const Dialogs := preload("res://scripts/ui/dialogs.gd")
const PANES := {
	"radio": preload("res://scripts/ui/pane_radio.gd"),
	"panel": preload("res://scripts/ui/pane_panel.gd"),
	"map": preload("res://scripts/ui/pane_map.gd"),
	"loader": preload("res://scripts/ui/pane_loader.gd"),
}
const PANE_WIDTH := {"radio": 560.0, "panel": 760.0, "map": 1100.0, "loader": 600.0}
const PAUSING := ["settings", "pause", "guide", "brief", "restart", "aim"]
const TOP := 96.0
const BOTTOM := 98.0
# Jarak tambahan di ponsel supaya sudut layar yang bulat tidak memakan tombol.
const CORNER := 24.0
const SETTINGS := "user://settings.cfg"

var game := Game.new()
var audio := Audio.new()
var view: Node3D

var root: Control
var home: Control
var hud: Control
var shaky: Control
var dialogs: Control
var panes := {}
var stations := {}
var pilot: Panel
var caption: PanelContainer
var safe_seen := Rect2i()
var safe_wait := 0.0
var mast_style: StyleBoxFlat
var brand: HBoxContainer
var station_style: StyleBoxFlat
var edges: TextureRect
var caption_kind: Label
var caption_source: Label
var caption_text: Label
var caption_controls: HBoxContainer
var objective_column: VBoxContainer
var objective_kicker: Label
var objective_text: Label
var seat_back: Button
var mast_caption: Label
var system_text: Label
var time_label: Label
var sound_button: Button
var pause_button: Button
var vignette: ColorRect

var drag = null                  # geseran di ruang 3D: {start, look, moved}
var look := Vector2.ZERO
var blink := 0.0


func _ready() -> void:
	view = TurretView.new()
	add_child(view)
	add_child(audio)
	_load_preferences()
	view.detail.sound.connect(audio.ambient)
	_build()
	# Di atas 60 gambar per detik hanya memanaskan ponsel.
	if OS.has_feature("mobile"):
		Engine.max_fps = 60
	game.changed.connect(refresh)
	game.caption.connect(_show_caption)
	game.speak.connect(audio.speak)
	game.effect.connect(audio.effect)
	game.stop_voice.connect(audio.stop_voice)
	game.shot_fired.connect(view.shot)
	game.logged.connect(func():
		if dialogs.kind == "log":
			dialogs.fill_log())
	get_viewport().size_changed.connect(_safe_area)
	_safe_area()
	_show_home()


# ---- Susunan ----

func _build() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	root = Control.new()
	root.theme = Kit.theme()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	hud = Control.new()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud)
	Kit.fill(hud)
	_build_vignette()

	shaky = Control.new()
	shaky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(shaky)
	Kit.fill(shaky)
	_build_objective()
	_build_caption()
	for name in PANES:
		var pane: PanelContainer = PANES[name].new()
		shaky.add_child(pane)
		pane.setup(self)
		Kit.place(pane, [1, 0, 1, 1], [-PANE_WIDTH[name] - 8, TOP + 4, -8, -BOTTOM - 4])
		panes[name] = pane
	_build_station_bar()

	home = Home.new()
	root.add_child(home)
	home.setup(self)
	_build_masthead()
	dialogs = Dialogs.new()
	root.add_child(dialogs)
	dialogs.setup(self)


func _build_vignette() -> void:
	vignette = ColorRect.new()
	vignette.color = Color(0.016, 0.02, 0.016, 0.0)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(vignette)
	Kit.fill(vignette)
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	ramp.colors = PackedColorArray([Color(0.03, 0.05, 0.03, 0.0), Color(0.03, 0.05, 0.03, 0.04), Color(0.03, 0.05, 0.03, 0.52)])
	var texture := GradientTexture2D.new()
	texture.gradient = ramp
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.08, 0.5)
	edges = TextureRect.new()
	edges.texture = texture
	edges.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	edges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(edges)
	Kit.fill(edges)


func _bar(style: StyleBoxFlat) -> PanelContainer:
	style.set_corner_radius_all(0)
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", style)
	return bar


func _build_masthead() -> void:
	var style := Kit.box(Color("#121713"), Color("#363b30"), 16, 4, 0, 0)
	style.border_width_right = 0
	mast_style = style
	var bar := _bar(style)
	root.add_child(bar)
	Kit.place(bar, [0, 0, 1, 0], [0, 0, 0, TOP])
	var line := Kit.row(bar, 14)
	brand = Kit.row(line, 14)
	var mark := TextureRect.new()
	mark.texture = Kit.icon("mark")
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.custom_minimum_size = Vector2(34, 36)
	mark.modulate = Kit.GOLD
	brand.add_child(mark)
	Kit.line(brand, "IMMOVABLE", 25, Kit.CREAM, Kit.font("display", 700, 1))
	Kit.line(brand, "|", 22, Color("#43473d"))
	mast_caption = Kit.line(brand, "", 13, Color("#acafa0"), Kit.font("mono", 600, 2))
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(space)
	system_text = Kit.line(line, "", 14, Color("#a1b685"), Kit.font("mono", 500))
	time_label = Kit.line(line, "", 14, Color("#d5d8c5"), Kit.font("mono", 600))
	sound_button = _icon_button(line, "sound", "sound")
	_icon_button(line, "settings", "settings")
	pause_button = _icon_button(line, "pause", "pause")


func _icon_button(parent: Node, icon_name: String, action: String) -> Button:
	var button := Kit.button(parent, "", act.bind(action), "", icon_name, false)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return button


func _build_objective() -> void:
	objective_column = Kit.column(shaky, 8)
	objective_column.position = Vector2(16, TOP + 12)
	var style := Kit.box(Color("#131912e8"), Kit.GOLD, 15, 10, 3, 0)
	style.border_width_right = 0
	style.border_width_bottom = 0
	var card := Kit.card(objective_column, style, 2)
	objective_kicker = Kit.eyebrow(card, "", Kit.AMBER, 13)
	objective_text = Kit.label(card, "", 20, Kit.CREAM, Kit.font("sans", 600))
	seat_back = Kit.button(objective_column, "◀  Pandangan kursi", act.bind("seat"), "", "", false)
	seat_back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	seat_back.custom_minimum_size.x = 210


func _build_caption() -> void:
	caption = PanelContainer.new()
	caption.add_theme_stylebox_override("panel", Kit.box(Color("#111811ef"), Color("#b59858"), 16, 10, 3))
	shaky.add_child(caption)
	Kit.place(caption, [0, 1, 0, 1], [16, -BOTTOM - 10, 496, -BOTTOM - 10])
	caption.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var words := Kit.column(caption, 4)
	var head := Kit.row(words, 10)
	var signal_bars := Kit.row(head, 2)
	for height in [7, 14, 10]:
		var bar := ColorRect.new()
		bar.color = Color("#deb66f")
		bar.custom_minimum_size = Vector2(3, height)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		signal_bars.add_child(bar)
	caption_source = Kit.line(head, "", 13, Color("#d4b478"), Kit.font("mono", 700, 2))
	caption_kind = Kit.line(head, "", 13, Color("#afb69e"), Kit.font("mono", 500))
	caption_kind.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption_kind.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	caption_kind.clip_text = true
	caption_kind.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var close := Kit.button(head, "×", act.bind("close-caption"), "Ghost", "", false)
	close.add_theme_font_size_override("font_size", 36)
	caption_text = Kit.label(words, "", 19, Color("#e7eadc"))
	caption_controls = Kit.row(words, 8)


func _build_station_bar() -> void:
	var style := Kit.box(Color("#1c231b"), Color("#5c604a"), 16, 4, 0, 1)
	style.border_width_right = 0
	style.border_width_bottom = 0
	station_style = style
	var bar := _bar(style)
	hud.add_child(bar)
	Kit.place(bar, [0, 1, 1, 1], [0, -BOTTOM, 0, 0])
	var line := Kit.row(bar, 9)
	var prompt := Kit.column(line, 2)
	prompt.alignment = BoxContainer.ALIGNMENT_CENTER
	prompt.custom_minimum_size.x = 170
	Kit.eyebrow(prompt, "Kursi operator", Color("#a8b199"), 12)
	Kit.label(prompt, "Pilih stasiun", 19, Kit.CREAM, Kit.font("sans", 700))
	for entry in [["radio", "Radio", "radio"], ["panel", "Panel", "panel"], ["map", "Peta", "map"], ["loader", "Pemuat", "shell"]]:
		var button := Kit.button(line, entry[1], act.bind("to-" + entry[0]), "Station", entry[2])
		button.toggle_mode = true
		button.add_theme_font_size_override("font_size", 23)
		stations[entry[0]] = button
	pilot = Panel.new()
	pilot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lamp := Kit.box(Color.WHITE, Color.WHITE)
	lamp.set_corner_radius_all(8)
	pilot.add_theme_stylebox_override("panel", lamp)
	stations.radio.add_child(pilot)
	Kit.place(pilot, [1, 0, 1, 0], [-20, 8, -8, 20])
	var space := Control.new()
	space.custom_minimum_size.x = 30
	line.add_child(space)
	var log_button := Kit.button(line, "Log radio", act.bind("log"), "Ghost", "log", false)
	log_button.custom_minimum_size.x = 160


# Membalik ponsel 180 derajat memindahkan poni tanpa mengubah ukuran layar,
# jadi size_changed tidak terpanggil.
func _watch_safe_area(delta: float) -> void:
	safe_wait -= delta
	if safe_wait > 0.0 or not OS.has_feature("mobile"):
		return
	safe_wait = 0.5
	var now := DisplayServer.get_display_safe_area()
	if now != safe_seen:
		safe_seen = now
		_safe_area()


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
		inset.x = maxf(inset.x, CORNER)
		inset.z = maxf(inset.z, CORNER)
	_apply_insets(inset)


## Isi (tombol dan teks) masuk ke area aman; latarnya tetap sampai tepi layar,
## supaya sisi berkamera tidak terlihat terpotong. inset = kiri, atas, kanan, bawah.
func _apply_insets(inset: Vector4) -> void:
	var screen := get_viewport().get_visible_rect().size
	root.position = Vector2(inset.x, inset.y)
	root.size = screen - Vector2(inset.x + inset.z, inset.y + inset.w)
	for bar in [mast_style, station_style]:
		bar.expand_margin_left = inset.x
		bar.expand_margin_right = inset.z
	mast_style.expand_margin_top = inset.y
	station_style.expand_margin_bottom = inset.w
	for full in [vignette, edges, dialogs] + home.backdrops:
		full.offset_left = -inset.x
		full.offset_top = -inset.y
		full.offset_right = inset.z
		full.offset_bottom = inset.w
	# Panel stasiun menempel ke tepi kanan, bukan mengambang di sebelah kamera.
	for name in panes:
		var frame: StyleBoxFlat = panes[name].get_theme_stylebox("panel")
		frame.expand_margin_right = inset.z + 8.0 if inset.z > 0.0 else 0.0
	_layout.call_deferred()


## Lebar panel, objektif, dan subtitle mengikuti stasiun yang sedang dibuka.
func _layout() -> void:
	var station: String = game.m.view
	var width: float = root.size.x
	var pane := 0.0
	for name in panes:
		var wide := minf(PANE_WIDTH[name], width * 0.7)
		panes[name].offset_left = -wide - 8
		if name == station:
			pane = wide + 8
	var free := width - pane - 24.0
	var objective_width := minf(free - 8.0, width * 0.47)
	objective_column.custom_minimum_size.x = objective_width
	objective_column.size = Vector2(objective_width, 0)
	caption.offset_right = 16 + minf(480.0, free - 8.0)


# ---- Alur layar ----

## Di layar awal bilah atas tembus pandang: hanya tombol suara dan pengaturan.
func _mast(solid: bool) -> void:
	brand.visible = solid
	mast_style.draw_center = solid
	mast_style.border_width_bottom = 1 if solid else 0


## Layar yang diam (awal dan jeda) hanya digambar ulang kalau ada yang berubah.
func _idle(value: bool) -> void:
	# Ruang turret berhenti seluruhnya, termasuk debu dan uapnya.
	view.process_mode = Node.PROCESS_MODE_DISABLED if value else Node.PROCESS_MODE_INHERIT
	OS.low_processor_usage_mode = value and OS.has_feature("mobile")


func _show_home() -> void:
	_idle(true)
	audio.set_paused(true)
	audio.motor(false, false)
	view.visible = false
	hud.hide()
	home.show()
	home.refresh()
	_mast(false)
	pause_button.hide()
	system_text.text = ""
	time_label.text = ""


func start() -> void:
	close_dialog(false)
	_idle(false)
	audio.reset()
	audio.set_paused(false)
	view.visible = true
	view.view("seat")
	look = Vector2.ZERO
	drag = null
	home.hide()
	hud.show()
	mast_caption.text = "POS GREYFORD"
	_mast(true)
	pause_button.show()
	game.start()


func go_home() -> void:
	close_dialog(false)
	game.go_home()
	audio.reset()
	_show_home()


func visit(station: String) -> void:
	if dialogs.kind != "":
		return
	var before: String = game.m.view
	game.visit(station)
	if game.m.view != before:
		if panes.has(station):
			panes[station].to_top()
		view.view(station)
		look = Vector2.ZERO
		drag = null
		_layout()


func pick_mission(id: String) -> void:
	if game.playing:
		return
	for mission in game.missions:
		if mission.id == id:
			game.selected = mission
	home.refresh()
	open_dialog("brief")


func open_dialog(kind: String) -> void:
	game.cancel_pull()
	game.stop_crank()
	drag = null
	if kind == "summary":
		game.bank()
	if game.playing:
		_pause_world(PAUSING.has(kind))
	dialogs.open(kind)


func close_dialog(resume := true) -> void:
	if dialogs.kind == "":
		return
	dialogs.close()
	if resume and game.playing:
		_pause_world(false)
	if not game.playing:
		home.refresh()


func _pause_world(value: bool) -> void:
	if game.paused == value:
		return
	game.paused = value
	_idle(value)
	audio.set_paused(value)
	if value:
		audio.motor(false, false)
		game.driving = false
		game.drive_level = 0.0


## Sama dengan handleAction di game.js.
func act(action: String) -> void:
	match action:
		"sound":
			set_preference("muted", not audio.muted)
		"night":
			game.night = game.new_night()
			game.selected = game.missions[0]
			start()
		"start":
			if game.night != null:
				act("night")
			else:
				start()
		"next":
			var following = game.next_mission()
			if following != null:
				game.selected = following
				start()
		"home":
			go_home()
		"dismiss":
			close_dialog()
		"settings", "pause", "guide", "brief", "log", "summary", "restart", "aim", "dawn":
			open_dialog(action)
		"close-caption":
			caption.hide()
		"seat":
			visit("seat")
		"to-radio", "to-panel", "to-map", "to-loader":
			visit(action.substr(3))
		"receive":
			game.receive()
		"record":
			game.stamp()
		"photo":
			game.ask_photo()
		"breech":
			game.breech()
		"ram":
			game.ram()
		"arm":
			game.arm()
		"fix":
			game.fix()
		"bag":
			game.add_bag()
		"unload":
			game.unload()
		"replay":
			if not game.m.log.is_empty():
				var last: Dictionary = game.m.log.back()
				audio.speak(last.keys)
				_show_caption("Pos Greyford", last.label, last.text)


# ---- Pengaturan ----

func set_preference(key: String, value) -> void:
	match key:
		"volume":
			audio.set_volume(value)
		"muted":
			audio.set_muted(value)
		"reducedMotion":
			game.reduced_motion = value
			view.reduced = value
			if value:
				view.gaze = Vector2.ZERO
	_apply_sound_icon()
	var file := ConfigFile.new()
	file.set_value("prefs", "volume", audio.volume)
	file.set_value("prefs", "muted", audio.muted)
	file.set_value("prefs", "reducedMotion", game.reduced_motion)
	file.save(SETTINGS)


func _load_preferences() -> void:
	var file := ConfigFile.new()
	if file.load(SETTINGS) != OK:
		return
	audio.set_volume(file.get_value("prefs", "volume", 0.72))
	audio.set_muted(file.get_value("prefs", "muted", false))
	game.reduced_motion = file.get_value("prefs", "reducedMotion", false)
	view.reduced = game.reduced_motion


func _apply_sound_icon() -> void:
	if sound_button != null:
		sound_button.icon = Kit.icon("mute" if audio.muted else "sound")


# ---- Tampilan ----

func _show_caption(source: String, kind: String, text: String) -> void:
	caption_source.text = source.to_upper()
	caption_kind.text = kind
	caption_text.text = text
	# Pesan baru selalu membuka lagi kartu yang sudah ditutup pemain.
	caption.show()
	_shrink_caption.call_deferred()


func _shrink_caption() -> void:
	caption.offset_top = caption.offset_bottom


func refresh() -> void:
	if not game.playing:
		return
	var m: Dictionary = game.m
	var station: String = m.view
	objective_kicker.text = ("%sMISI %s · %s" % ["SATU MALAM · " if game.night != null else "", m.def.number, m.def.title]).to_upper()
	objective_text.text = game.objective()
	seat_back.visible = station != "seat"
	for name in stations:
		stations[name].set_pressed_no_signal(name == station)
	for name in panes:
		panes[name].visible = name == station
		if name == station:
			panes[name].refresh()

	Kit.clear(caption_controls)
	var control := []
	if m.phase == "call" and station != "radio":
		control = ["Dekati radio", "to-radio"]
	elif game.over():
		control = ["Lihat ringkasan", "summary"]
	elif m.phase == "retry" and station != "radio":
		control = ["Buka radio", "to-radio"]
	if not control.is_empty():
		var button := Kit.button(caption_controls, control[0], act.bind(control[1]), "Primary", "", false)
		button.custom_minimum_size.x = 200
	caption_controls.visible = not control.is_empty()
	_shrink_caption.call_deferred()


func _process(delta: float) -> void:
	_watch_safe_area(delta)
	if not game.playing or game.paused:
		return
	# Layar di belakang dialog ringkasan dan log tetap berjalan, seperti di web.
	game.tick(minf(delta, 1.0) * 1000.0)
	var m: Dictionary = game.m
	view.set_gun(m.act.az, m.act.el, 0.0 if game.reduced_motion else game.drive_level)
	view.set_lever(game.lever.value)
	view.set_loader(m.load, game.loader_anim)
	view.detail.sync(game)
	audio.motor(game.motor[0] and not game.paused, game.motor[1] and not game.paused)

	system_text.text = "●  " + game.system_text() + (" · pukul " + game.night_clock() if game.night != null and m.phase != "waiting" and not game.over() else "")
	time_label.text = game.time_text()
	objective_text.text = game.objective()
	var pane = panes.get(m.view)
	if pane != null:
		pane.tick(delta)

	# Tombol stasiun yang rusak berkedip merah; lampu radio menyala saat ada pesan.
	blink = fmod(blink + delta, 1.0)
	var fault: String = m.fault.active
	for name in stations:
		var alert: bool = fault != "" and not game.over() and game.FAULTS[fault].station == name
		var variation := "Alert" if alert and blink < 0.5 else "Station"
		if stations[name].theme_type_variation != variation:
			stations[name].theme_type_variation = variation
	var lit: bool = m.radio_unread or m.phase == "call"
	pilot.modulate = Color("#f1bb62") if lit else Color("#56614d")
	vignette.color.a = 0.42 if game.blackout() else 0.0

	var rumble: bool = game.driving and not game.reduced_motion
	shaky.position = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).round() if rumble else Vector2.ZERO


# ---- Masukan ----

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		_key(event)
		return
	if not game.playing or game.paused or dialogs.kind != "":
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if view.on_lever(event.position) and game.lever_press(true):
				drag = {"start": event.position, "lever": true, "moved": false}
			elif game.m.view == "seat":
				drag = {"start": event.position, "lever": false, "look": look, "moved": false}
		elif drag != null:
			if drag.lever:
				game.lever_release()
			elif not drag.moved:
				var station: String = view.pick(event.position)
				if station != "":
					visit(station)
			drag = null
	elif event is InputEventMouseMotion and drag != null:
		var offset: Vector2 = event.position - drag.start
		if offset.length() > 8.0:
			drag.moved = true
		if not drag.moved:
			return
		if drag.lever:
			game.lever_drag(view.dragged_lever(offset.y))
		else:
			var screen := get_viewport().get_visible_rect().size
			look = (drag.look - Vector2(offset.x / (screen.x * 0.27), offset.y / (screen.y * 0.4))).clamp(-Vector2.ONE, Vector2.ONE)
			view.look(look.x, look.y)


## Papan ketik untuk uji di komputer; sama dengan pintasan versi web.
func _key(event: InputEventKey) -> void:
	if event.echo:
		return
	var key := event.keycode
	var cranks := {KEY_A: ["az", -1], KEY_D: ["az", 1], KEY_S: ["el", -1], KEY_W: ["el", 1]}
	if not event.pressed:
		if cranks.has(key):
			game.stop_crank("key:%d" % key)
		return
	if key == KEY_ESCAPE:
		_back()
		return
	if not game.playing or dialogs.kind != "":
		return
	var numbers := {KEY_1: "radio", KEY_2: "panel", KEY_3: "map", KEY_4: "loader"}
	if numbers.has(key):
		visit(numbers[key])
	elif cranks.has(key) and game.m.view == "panel":
		game.start_crank(cranks[key][0], cranks[key][1], "key:%d" % key)


## Tombol kembali: tutup dialog, lalu kembali ke kursi, lalu jeda; di layar awal keluar.
func _back() -> void:
	if dialogs.kind != "":
		close_dialog()
	elif not game.playing:
		get_tree().quit()
	elif game.m.view == "seat":
		open_dialog("pause")
	else:
		visit("seat")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back()
	elif what == NOTIFICATION_APPLICATION_PAUSED and game.playing and dialogs.kind == "":
		open_dialog("pause")
