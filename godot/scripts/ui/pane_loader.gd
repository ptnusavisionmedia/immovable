extends "res://scripts/ui/pane.gd"
## STASIUN 04 Stasiun pemuat.

const Data := preload("res://scripts/content.gd")

var breech_note: Array
var next_step: Label
var legend: Label
var shells := {}
var arm: Button
var ram: Button
var bag: Button
var breech: Button
var unload: Button
var to_panel: Button
var summary_button: Button


func _build() -> void:
	head("04", "Stasiun pemuat")
	breech_note = Kit.paper(box, "Sungsang")
	next_step = Kit.label(box, "", 17, Color("#ebc47c"), Kit.font("mono", 600))
	add_fix()
	legend = Kit.eyebrow(box, "", Color("#b9bea9"), 13)
	var choices := Kit.row(box, 7)
	for name in Data.SHELLS:
		var lethal: bool = Data.SHELLS[name].lethal
		var button := Kit.button(choices, "%s\n%s" % [name, Data.SHELLS[name].kind], func(): game.set_load(name), "Lethal" if lethal else "Choice", "", 66)
		button.toggle_mode = true
		shells[name] = button
	arm = Kit.button(box, "", main.act.bind("arm"), "Lethal", "", 52)
	ram = Kit.button(box, "2 · Dorong peluru ke kamar", main.act.bind("ram"), "", "", 58)
	bag = Kit.button(box, "", main.act.bind("bag"), "", "", 58)
	breech = Kit.button(box, "", main.act.bind("breech"), "", "", 58)
	unload = Kit.button(box, "Keluarkan semua dari kamar", main.act.bind("unload"), "", "", 48)
	to_panel = Kit.button(box, "Ke panel bidik", main.act.bind("to-panel"), "Primary", "panel", 56)
	summary_button = Kit.button(box, "Lihat ringkasan", main.act.bind("summary"), "", "", 52)


func _refresh() -> void:
	var m: Dictionary = game.m
	var load: Dictionary = m.load
	var free: bool = game.can_load()
	var open: bool = not load.closed
	breech_note[1].text = game.load_text() + ("\nDi baki: " + load.tray if load.tray != "" else "")
	next_step.text = game.loader_next()
	legend.text = ("1 · Angkat peluru ke baki · sisa %d" % m.shells).to_upper()
	for name in shells:
		shells[name].set_pressed_no_signal(load.tray == name)
		shells[name].disabled = not (free and open and load.shell == "")
	var lethal: bool = load.tray != "" and Data.SHELLS[load.tray].lethal
	arm.visible = lethal
	arm.text = "Pen pengaman sudah dicabut" if load.armed else "Cabut pen pengaman · Godam mematikan"
	arm.disabled = not game.can_arm()
	ram.disabled = not game.can_ram()
	bag.text = "3 · Masukkan kantong mesiu (%d/3)" % load.charge
	bag.disabled = not game.can_bag()
	breech.text = "Buka sungsang" if load.closed else "4 · Tutup sungsang"
	breech.disabled = not game.can_breech()
	unload.disabled = not game.can_unload()
	to_panel.visible = game.loaded() and game.editable()
	summary_button.visible = game.over()
