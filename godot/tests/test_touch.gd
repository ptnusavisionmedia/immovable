extends SceneTree
## Memainkan game hanya dengan sentuhan tiruan di layar (butuh jendela):
## godot --path godot --resolution 1280x720 --script res://tests/test_touch.gd

const SETTINGS := "user://settings.cfg"

var app: Node
var game
var failures := 0


func _check(condition: bool, message: String) -> void:
	print(("ok     " if condition else "GAGAL  ") + message)
	if not condition:
		failures += 1


func _frames(count := 3) -> void:
	for i in count:
		await process_frame


func _pause(seconds: float) -> void:
	await create_timer(seconds).timeout


func _mouse(at: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.pressed = pressed
	event.position = at
	event.global_position = at
	root.push_input(event, true)


func _move(at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	event.position = at
	event.global_position = at
	root.push_input(event, true)


func _touch(at: Vector2) -> void:
	_mouse(at, true)
	_mouse(at, false)
	await _frames()


## Gulir panel sampai kontrolnya terlihat, seperti jari menggeser daftar.
func _reveal(control: Control) -> void:
	var node := control.get_parent()
	while node != null:
		if node is ScrollContainer:
			node.ensure_control_visible(control)
		node = node.get_parent()
	await _frames()


func _tap(control: Control, label := "") -> void:
	if control == null:
		_check(false, "kontrol tidak ada: " + label)
		return
	await _reveal(control)
	if not control.is_visible_in_tree() or (control is Button and control.disabled):
		_check(false, "tidak bisa disentuh: " + (label if label != "" else str(control.get("text"))))
		return
	await _touch(control.get_global_rect().get_center())


func _button(parent: Node, text: String) -> Button:
	for node in parent.find_children("*", "Button", true, false):
		if node.text.begins_with(text) and node.is_visible_in_tree():
			return node
	return null


func _press(parent: Node, text: String) -> void:
	await _tap(_button(parent, text), text)


func _wait(seconds: float) -> void:
	for i in int(seconds * 10.0):
		game.tick(100.0)
	await _frames()


func _calm() -> void:
	game.m.wind = {"from": "utara", "to": "selatan", "x": 0.0, "y": 0.0, "strength": "lemah", "drift": 0.0}
	game.m.weather.wind = game.m.wind
	game.m.weather.next_shift = INF
	game.m.fault.next = INF


func _finish_dialog() -> String:
	return app.dialogs.kind


func _init() -> void:
	var saved := FileAccess.get_file_as_string(SETTINGS) if FileAccess.file_exists(SETTINGS) else ""
	var had := FileAccess.file_exists(SETTINGS)
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	await _frames(10)
	app.audio.set_muted(true)
	game = app.game

	# Layar awal dan pemilihan misi.
	await _tap(app.home.mission_card, "kartu misi")
	_check(app.dialogs.kind == "brief", "kartu misi membuka berkas misi")
	await _press(app.dialogs, "MISI 02")
	_check(game.selected.id == "tirai", "misi 02 terpilih")
	await _press(app.dialogs, "Mulai misi 02")
	_check(game.playing and game.m.base.id == "tirai" and app.hud.visible, "misi 02 dimulai")
	_calm()

	# Kursi: geser untuk melihat, sentuh radio 3D.
	_mouse(Vector2(700, 300), true)
	_move(Vector2(820, 300))
	_mouse(Vector2(820, 300), false)
	await _frames()
	_check(app.view.gaze.x < -0.1 and game.m.view == "seat", "geser layar melihat sekeliling: %s" % app.view.gaze)
	await _tap(_button(app.caption, "×"), "tutup subtitle")
	_check(not app.caption.visible, "subtitle bisa ditutup")
	app.look = Vector2.ZERO
	app.view.look(0, 0)
	await _pause(1.2)
	var middle := Vector3.ZERO
	for p in load("res://scripts/areas.gd").AREAS.radio:
		middle += Vector3(p[0], p[1], p[2]) / 4.0
	await _touch(app.view.camera.unproject_position(middle))
	_check(game.m.view == "radio", "sentuhan pada radio 3D membuka stasiun radio: %s" % game.m.view)

	await _press(app.panes.radio, "Terima panggilan")
	_check(game.m.phase == "order" and app.caption.visible, "panggilan diterima")
	_calm()

	# Meja peta.
	await _tap(app.stations.map, "Peta")
	await _frames(10)
	var sheet: Control = app.panes.map.sheet
	var goal: Vector2 = Vector2(278, 272) * sheet.k + sheet.global_position
	await _touch(goal)
	var aim: Vector2 = load("res://scripts/ballistics.gd").map_point(game.m.plot.bearing, game.m.plot.range)
	_check(aim.distance_to(Vector2(278, 272)) < 6.0, "sentuhan di peta: titik %s" % aim)
	await _press(app.panes.map, "Catat bidikan")
	_check(game.m.note != null, "bidikan tercatat")
	await _press(app.panes.map, "Buka panel turret")
	_check(game.m.view == "panel", "ke panel dari peta")

	# Pemuat.
	await _tap(app.stations.loader, "Pemuat")
	await _frames(10)
	var loader = app.panes.loader
	await _tap(loader.shells.Tirai, "Tirai")
	await _wait(1.0)
	await _tap(loader.ram, "dorong")
	await _wait(2.0)
	var charge: int = game.smallest_charge(game.m.plot.range)
	for i in charge:
		await _tap(loader.bag, "kantong")
		await _wait(1.5)
	await _tap(loader.breech, "sungsang")
	await _wait(1.0)
	_check(game.loaded(), "pemuat lengkap lewat sentuhan: %s" % game.m.load)

	# Panel: roda, tombol engkol, tuas.
	await _press(loader, "Ke panel bidik")
	await _frames(10)
	var panel = app.panes.panel
	var wheel: Control = panel.dials.az
	var center := wheel.get_global_rect().get_center()
	var before: float = game.m.act.az
	_mouse(center + Vector2(50, 0), true)
	for i in range(1, 7):
		_move(center + Vector2.from_angle(i * 0.15) * 50.0)
		await _pause(0.15)
	_mouse(center + Vector2.from_angle(0.9) * 50.0, false)
	await _pause(0.5)
	var turned := wrapf(game.m.act.az - before, -180.0, 180.0)
	_check(absf(turned - 4.3) < 0.5, "roda azimut diputar 0,9 rad menggeser %.1f derajat" % turned)
	before = game.m.act.el
	await _press(panel, "Naik")
	await _pause(0.5)
	_check(absf(game.m.act.el - before - 0.1) < 0.051, "ketuk Naik menggeser %.2f derajat" % (game.m.act.el - before))
	var held := _button(panel, "Kanan")
	before = game.m.act.az
	_mouse(held.get_global_rect().get_center(), true)
	await _pause(1.5)
	_mouse(held.get_global_rect().get_center(), false)
	await _pause(0.8)
	_check(wrapf(game.m.act.az - before, -180.0, 180.0) > 2.0 and not game.driving, "tahan Kanan memutar turret: %.1f derajat" % wrapf(game.m.act.az - before, -180.0, 180.0))

	var exact = load("res://scripts/ballistics.gd").polar(278, 272)
	game.m.act.az = exact.bearing
	game.m.act.el = load("res://scripts/ballistics.gd").elevation_for(charge, exact.range)
	await _frames()
	await _reveal(panel.lever)
	var grip: Vector2 = panel.lever.get_global_rect().get_center()
	_mouse(grip, true)
	_move(grip + Vector2(0, 30))
	_mouse(grip + Vector2(0, 30), false)
	await _pause(0.8)
	_check(game.m.shots.is_empty() and game.lever.value == 0.0, "tuas setengah jalan kembali tanpa menembak")
	_mouse(grip, true)
	_move(grip + Vector2(0, 90))
	_mouse(grip + Vector2(0, 90), false)
	await _frames()
	_check(game.m.shots.size() == 1 and game.m.phase == "waiting", "tuas ditarik penuh menembak")
	await _wait(20.0)
	_check(game.m.phase == "won", "misi 02 selesai: %s (%s)" % [game.m.phase, game.m.shots[0].report])

	# Ringkasan dan misi berikutnya.
	await _press(app.caption, "Lihat ringkasan")
	_check(app.dialogs.kind == "summary", "ringkasan terbuka")
	await _press(app.dialogs, "Misi berikutnya")
	_check(game.m.base.id == "meriam" and game.m.phase == "call" and app.dialogs.kind == "", "Misi berikutnya memulai misi 03")
	_calm()

	# Tombol kembali ponsel.
	app.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames()
	_check(app.dialogs.kind == "pause" and game.paused, "kembali di kursi menjeda")
	var elapsed: float = game.m.elapsed
	await _pause(0.5)
	_check(game.m.elapsed == elapsed, "waktu berhenti saat jeda")
	app.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames()
	_check(app.dialogs.kind == "" and not game.paused, "kembali sekali lagi melanjutkan")
	await _tap(app.stations.radio, "Radio")
	app.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames()
	_check(game.m.view == "seat", "kembali dari stasiun ke kursi")

	# Pengaturan, log, lalu menu utama.
	await _tap(app.sound_button, "suara")
	_check(not app.audio.muted, "tombol suara menghidupkan audio")
	await _tap(app.sound_button, "suara")
	_check(app.audio.muted, "tombol suara mematikan audio")
	await _press(app.hud, "Log radio")
	_check(app.dialogs.kind == "log" and not game.paused, "log radio terbuka tanpa menjeda")
	await _press(app.dialogs, "")
	_check(app.dialogs.kind == "", "tombol silang menutup dialog")
	await _tap(app.pause_button, "jeda")
	await _press(app.dialogs, "Menu utama")
	_check(not game.playing and app.home.visible and not app.hud.visible, "kembali ke menu utama")

	# Satu malam: tuas cukup diketuk.
	await _tap(app.home.night_button, "Satu malam")
	_check(game.night != null and game.m.shells == 40 and game.m.base.id == "lampu", "satu malam mulai dari misi 01")
	_calm()
	game.receive()
	_calm()
	app.visit("loader")
	await _frames(10)
	await _tap(loader.shells.Lentera, "Lentera")
	await _wait(1.0)
	await _tap(loader.ram, "dorong")
	await _wait(2.0)
	for i in 2:
		await _tap(loader.bag, "kantong")
		await _wait(1.5)
	await _tap(loader.breech, "sungsang")
	await _wait(1.0)
	await _tap(app.stations.panel, "Panel")
	await _frames(10)
	await _tap(panel.lever, "tuas")
	await _pause(1.2)
	_check(game.m.shots.size() == 1, "ketuk tuas menarik otomatis")

	if had:
		FileAccess.open(SETTINGS, FileAccess.WRITE).store_string(saved)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))
	print("Semua uji sentuh lulus." if failures == 0 else "%d uji gagal." % failures)
	quit(1 if failures else 0)
