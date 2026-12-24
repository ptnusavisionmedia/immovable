extends "res://scripts/ui/pane.gd"
## STASIUN 02 Panel bidik: engkol azimut dan elevasi, lalu tuas tembak.

const Wheel := preload("res://scripts/ui/wheel.gd")
const PullLever := preload("res://scripts/ui/pull_lever.gd")

var memo: Array
var dials := {}
var reads := {}
var cranks: Array = []
var muatan: Array
var barrel: Array
var status: Label
var lever: Control
var summary_button: Button


func _build() -> void:
	head("02", "Panel bidik")
	box.add_theme_constant_override("separation", 6)
	memo = Kit.paper(box, "Catatan bidik")
	add_fix()
	# Dua kolom: engkol di kiri, muatan dan tuas di kanan, supaya tuas tidak perlu digulir.
	var split := Kit.row(box, 14)
	var left := Kit.column(split, 6)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var right := Kit.column(split, 6)
	right.custom_minimum_size.x = 230
	var grid := Kit.row(left, 14)
	for axis in ["az", "el"]:
		_dial_block(grid, axis, "Azimut" if axis == "az" else "Elevasi")
	status = Kit.label(left, "", 16, Color("#c4c9b6"), Kit.font("mono", 600))
	muatan = Kit.paper(right, "Muatan")
	barrel = Kit.paper(right, "Laras")
	lever = PullLever.new()
	lever.game = game
	right.add_child(lever)
	var actions := Kit.row(box, 6)
	Kit.button(actions, "Stasiun pemuat", main.act.bind("to-loader"), "", "shell")
	Kit.button(actions, "Panduan bidik", main.act.bind("aim"), "", "book")
	summary_button = Kit.button(box, "Lihat ringkasan", main.act.bind("summary"), "", "")


func _dial_block(parent: Node, axis: String, title: String) -> void:
	var block := Kit.column(parent, 4)
	block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Kit.eyebrow(block, title, Color("#b9bea9"), 13)
	var middle := Kit.row(block, 12)
	var dial := Wheel.new()
	dial.custom_minimum_size = Vector2(118, 118)
	dial.turned.connect(func(revolutions: float): game.turn_dial(axis, revolutions))
	middle.add_child(dial)
	dials[axis] = dial
	var gauge := Kit.column(middle, 2)
	gauge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gauge.alignment = BoxContainer.ALIGNMENT_CENTER
	Kit.label(gauge, "Meriam", 14, Color("#b9bea9"))
	var value := Kit.card(gauge, Kit.box(Color("#111710"), Color("#525840"), 8, 2))
	reads[axis] = Kit.line(value, "", 24, Color("#ebc47c"), Kit.font("mono", 600))
	Kit.label(gauge, "Tahan = putar\nKetuk = 0,1°", 13, Color("#8f957f"), Kit.font("mono", 500))
	var steps := Kit.row(block, 4)
	var names := ["◀ Kiri", "Kanan ▶"] if axis == "az" else ["▼ Turun", "Naik ▲"]
	for i in 2:
		var way := -1 if i == 0 else 1
		var crank := Kit.button(steps, names[i], Callable(), "", "")
		crank.mouse_filter = Control.MOUSE_FILTER_STOP
		crank.button_down.connect(func(): game.start_crank(axis, way, "button:" + axis))
		crank.button_up.connect(func(): game.stop_crank("button:" + axis))
		cranks.append(crank)


func _refresh() -> void:
	var m: Dictionary = game.m
	memo[1].text = "Arah %s · Jarak %d m" % [Game.bearing_text(m.note.bearing), int(m.note.range)] if m.note != null else "Belum ada bidikan dicatat dari meja peta."
	muatan[1].text = game.load_text()
	summary_button.visible = game.over()
	tick(0.0)


func tick(_delta: float) -> void:
	var m: Dictionary = game.m
	var free: bool = game.can_edit()
	reads.az.text = Game.bearing_text(m.act.az)
	reads.el.text = Game.degrees(m.act.el)
	for axis in dials:
		dials[axis].set_state(deg_to_rad(m.act[axis] / game.DIAL_STEP[axis] * 360.0), free)
	for crank in cranks:
		if crank.disabled == free:
			crank.disabled = not free
	barrel[1].text = game.heat_text()
	status.text = game.readiness_text()
