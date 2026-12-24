extends "res://scripts/ui/pane.gd"
## STASIUN 01 Radio lapangan.

const FieldPhoto := preload("res://scripts/ui/field_photo.gd")

var waiting: VBoxContainer
var working: VBoxContainer
var note_top: Array
var note_bottom: Array
var legend: Label
var last_text: Label
var nerve_card: Array
var weather_card: Array
var convoy_card: Array
var hint: Label
var photo_button: Button
var photo_box: PanelContainer
var photo: Control
var photo_caption: Label
var photo_outside: Label
var to_map: Button
var summary_button: Button
var shot_list: VBoxContainer
var slow := 0.0


func _build() -> void:
	head("01", "Radio lapangan")
	waiting = Kit.column(box, 10)
	Kit.label(waiting, "Lampu penerima menyala. Pengamat menunggu jawaban dari turret.", 19, Kit.COPY)
	Kit.button(waiting, "Terima panggilan", main.act.bind("receive"), "Primary", "radio", 72)
	add_fix()
	working = Kit.column(box, 8)
	note_top = Kit.paper(working, "Salinan pesan · Greyford")
	legend = Kit.eyebrow(working, "", Color("#b9bea9"), 13)
	last_text = Kit.label(working, "", 19, Kit.COPY)
	var actions := Kit.row(working, 6)
	Kit.button(actions, "Putar ulang", main.act.bind("replay"), "", "sound", 52)
	Kit.button(actions, "Transkrip", main.act.bind("log"), "", "log", 52)
	Kit.button(actions, "Berkas misi", main.act.bind("brief"), "", "fog", 52)
	nerve_card = Kit.field(working, "Pengamat")
	weather_card = Kit.field(working, "Kartu cuaca")
	convoy_card = Kit.field(working, "Konvoi")
	hint = Kit.label(working, "", 16, Color("#bbc1ad"))
	photo_button = Kit.button(working, "", main.act.bind("photo"), "", "map", 52)
	var frame := Kit.card(working, Kit.box(Color("#d9d5c3"), Color("#d9d5c3"), 6, 6))
	photo_box = frame.get_parent()
	photo = FieldPhoto.new()
	frame.add_child(photo)
	photo_caption = Kit.label(frame, "", 13, Color("#3a3d30"), Kit.font("mono", 600))
	photo_outside = Kit.label(working, "", 16, Color("#bbc1ad"))
	to_map = Kit.button(working, "Buka meja peta", main.act.bind("to-map"), "", "map", 56)
	summary_button = Kit.button(working, "Lihat ringkasan", main.act.bind("summary"), "Primary", "", 56)
	Kit.eyebrow(working, "Catatan tembakan", Color("#b9bea9"), 13)
	shot_list = Kit.column(working, 4)
	note_bottom = Kit.paper(working, "Salinan pesan · Greyford")


func _refresh() -> void:
	var m: Dictionary = game.m
	var called: bool = m.phase != "call"
	waiting.visible = not called
	working.visible = called
	if not called:
		return
	var def: Dictionary = m.def
	var note := "%s · %s\n%s" % [def.grid, def.place, def.request]
	var seen = game.last_reported()
	for paper in [note_top, note_bottom]:
		paper[1].text = note
	note_top[0].visible = seen == null
	note_bottom[0].visible = seen != null
	var last: Dictionary = m.log.back()
	legend.text = last.label.to_upper()
	last_text.text = "“%s”" % last.text
	_live()

	var waiting_photo: bool = seen != null and not seen.photo and m.convoy == null and not game.over()
	var thick: bool = game.fog_at() == 2
	hint.text = ""
	if waiting_photo and not game.on_sheet(seen):
		hint.text = "T%d jatuh di luar lembar peta. Regu depan tidak bisa memotretnya." % seen.n
	elif waiting_photo and m.photos > 0 and thick:
		hint.text = "Kabut di sasaran terlalu pekat untuk memotret. Tunggu kabut menipis."
	hint.visible = hint.text != ""
	photo_button.visible = waiting_photo and m.photos > 0 and game.on_sheet(seen) and not thick
	if seen != null:
		photo_button.text = "Minta foto lapangan T%d (sisa %d)" % [seen.n, m.photos]

	var pictured: Array = m.shots.filter(func(s): return s.photo)
	var last_photo = pictured.back() if not pictured.is_empty() else null
	var inside: bool = last_photo != null and game.on_sheet(last_photo)
	photo_box.visible = m.convoy == null and inside
	photo_outside.visible = m.convoy == null and last_photo != null and not inside
	if photo_box.visible:
		photo.show_shot(last_photo, def)
		photo_caption.text = "FOTO LAPANGAN · T%d · titik = jatuhnya peluru · lingkaran = sasaran · garis = 200 m" % last_photo.n
	elif photo_outside.visible:
		photo_outside.text = "T%d jatuh di luar lembar peta. Tidak ada foto." % last_photo.n

	to_map.visible = game.editable()
	summary_button.visible = game.over()
	_fill_shots()


func _fill_shots() -> void:
	Kit.clear(shot_list)
	var shots: Array = game.m.shots.duplicate()
	if shots.is_empty():
		Kit.label(shot_list, "Belum ada tembakan.", 16, Color("#bbc1ad"))
		return
	shots.reverse()
	for shot in shots:
		Kit.label(shot_list, "T%d  %s · %s · isian %d" % [shot.n, Game.bearing_text(shot.az), Game.degrees(shot.el), shot.charge], 16, Kit.GOLD, Kit.font("mono", 600))
		Kit.label(shot_list, shot.report if shot.report != "" else "menunggu laporan", 15, Color("#b9bea9"), Kit.font("mono"))
		Kit.rule(shot_list, Color("#3c4535"))


func _live() -> void:
	var level: int = game.nerve()
	nerve_card[1].text = game.NERVE_TEXT[level]
	Kit.alarm(nerve_card[0], level == 2)
	weather_card[1].text = game.weather_text()
	var escort: bool = game.m.convoy != null
	convoy_card[0].visible = escort
	if escort:
		convoy_card[1].text = game.convoy_status()
		Kit.alarm(convoy_card[0], game.m.convoy.in_zone and not game.m.convoy.covered)


func tick(delta: float) -> void:
	slow += delta
	if slow >= 0.25 and game.m.phase != "call":
		slow = 0.0
		_live()
