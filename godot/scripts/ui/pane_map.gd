extends "res://scripts/ui/pane.gd"
## STASIUN 03 Meja peta: benang bidik, kartu cuaca, dan tabel tembak.

const MapSheet := preload("res://scripts/ui/map_sheet.gd")
const FireTable := preload("res://scripts/ui/fire_table.gd")

var sheet: Control
var hint: Label
var convoy_card: Array
var weather_card: Array
var sliders := {}
var reads := {}
var nudges: Array = []
var record: Button
var to_panel: Button
var aim_line: Label
var table: Control
var slow := 0.0


func _build() -> void:
	head("03", "Meja peta")
	var grid := Kit.row(box, 14)
	var left := Kit.column(grid, 8)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.45
	var right := Kit.column(grid, 4)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Kolom ketiga: tabel tembak tetap kelihatan tanpa menggulir.
	var side := Kit.column(grid, 6)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.size_flags_stretch_ratio = 0.9
	# Layar 16:9 tidak muat tiga kolom: tabel turun ke bawah tombol.
	resized.connect(func():
		var host: Node = grid if size.x >= 1000.0 else right
		if side.get_parent() != host:
			side.reparent.call_deferred(host))

	sheet = MapSheet.new()
	sheet.game = game
	sheet.plotted.connect(_update_plot)
	left.add_child(sheet)
	hint = Kit.label(left, "", 15, Color("#bbc1ad"))
	convoy_card = Kit.field(left, "Konvoi")
	weather_card = Kit.field(left, "Kartu cuaca")

	_slider(right, "bearing", "Arah", 0.0, 359.5, 0.5)
	_slider(right, "range", "Jarak", 500.0, 6500.0, 10.0)
	record = Kit.button(right, "Catat bidikan", main.act.bind("record"), "", "log")
	to_panel = Kit.button(right, "Buka panel turret", main.act.bind("to-panel"), "Primary", "panel")
	aim_line = Kit.label(side, "", 14, Color("#ebc47c"))
	table = FireTable.new()
	side.add_child(table)
	Kit.button(side, "Panduan bidik", main.act.bind("aim"), "", "book")


func _slider(parent: Node, key: String, title: String, low: float, high: float, step: float) -> void:
	var head_row := Kit.row(parent, 8)
	var name := Kit.line(head_row, title, 17, Kit.CREAM, Kit.font("sans", 600))
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reads[key] = Kit.line(head_row, "", 17, Color("#ebc47c"), Kit.font("mono", 600))
	var controls := Kit.row(parent, 6)
	for way in [-1, 1]:
		# Tombol halus: di layar sentuh, geseran saja terlalu kasar untuk setengah derajat.
		var nudge := Kit.button(controls, "‹" if way < 0 else "›", func(): _nudge(key, way * step), "", "", false)
		nudges.append(nudge)
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size.y = Kit.TOUCH
	slider.focus_mode = Control.FOCUS_NONE
	slider.value_changed.connect(func(value: float):
		var plot: Dictionary = game.m.plot
		game.move_plot(value if key == "bearing" else plot.bearing, value if key == "range" else plot.range)
		_update_plot())
	controls.add_child(slider)
	controls.move_child(slider, 1)
	sliders[key] = slider


func _nudge(key: String, amount: float) -> void:
	var plot: Dictionary = game.m.plot
	game.move_plot(plot.bearing + (amount if key == "bearing" else 0.0), plot.range + (amount if key == "range" else 0.0))
	_update_plot()


func _update_plot() -> void:
	var plot: Dictionary = game.m.plot
	sliders.bearing.set_value_no_signal(plot.bearing)
	sliders.range.set_value_no_signal(plot.range)
	reads.bearing.text = Game.bearing_text(plot.bearing)
	reads.range.text = "%d m" % int(plot.range)
	aim_line.text = Game.aim_hint(plot.range)
	table.show_range(plot.range)
	sheet.queue_redraw()


func _refresh() -> void:
	var m: Dictionary = game.m
	var free: bool = game.can_edit()
	if m.phase == "call":
		hint.text = "Terima perintah pengamat melalui radio dahulu."
	elif m.convoy != null:
		hint.text = "◆ = konvoi, bergerak di garis putus-putus. Merah = terlihat meriam musuh. Bidik jalan sedikit DI DEPAN konvoi (±300 m): peluru butuh waktu untuk dimuat dan terbang. Lingkaran kuning = cahaya, abu = asap. Hijau = warga. Putih = kabut pekat, lingkaran putus-putus = celah kabut."
	else:
		hint.text = "Seret benang dari turret ke titik bidik. Tanda × = titik jatuh dari foto lapangan. Hijau = warga. Putih = kabut pekat, lingkaran putus-putus = celah kabut; keduanya hanyut searah angin."
	for key in sliders:
		sliders[key].editable = free
	for nudge in nudges:
		nudge.disabled = not free
	record.disabled = not free
	to_panel.visible = free and m.note != null
	_update_plot()
	_live()


func _live() -> void:
	weather_card[1].text = game.weather_text()
	var escort: bool = game.m.convoy != null and game.m.phase != "call"
	convoy_card[0].visible = escort
	if escort:
		convoy_card[1].text = game.convoy_status()
		Kit.alarm(convoy_card[0], game.m.convoy.in_zone and not game.m.convoy.covered)


func tick(delta: float) -> void:
	# Kabut hanyut pelan; konvoi perlu diperbarui lebih sering.
	slow += delta
	if slow >= (0.15 if game.m.convoy != null else 0.5):
		slow = 0.0
		sheet.queue_redraw()
		_live()
