extends SceneTree
## Memotret tiap layar untuk diperiksa mata (butuh jendela, bukan headless):
## godot --path godot --resolution 1280x720 --script res://tests/screens.gd -- <folder>

var app: Node
var game
var folder := ""


func _shot(name: String, seconds := 1.2) -> void:
	await create_timer(seconds).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join(name + ".png"))


func _wait(seconds: float) -> void:
	for i in int(seconds * 10.0):
		game.tick(100.0)


func _aim(az: float, el: float) -> void:
	game.m.act.az = az
	game.m.act.el = el


func _load(shell: String, bags: int) -> void:
	if game.m.load.closed:
		game.breech()
		_wait(1.0)
	game.set_load(shell)
	_wait(1.0)
	game.arm()
	game.ram()
	_wait(2.0)
	for i in bags:
		game.add_bag()
		_wait(2.0)
	game.breech()
	_wait(1.0)


func _mission(id: String) -> void:
	for mission in game.missions:
		if mission.id == id:
			game.selected = mission
	app.start()


func _init() -> void:
	folder = OS.get_cmdline_user_args()[0]
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.audio.set_muted(true)
	game = app.game
	await _shot("01-awal")
	app.open_dialog("brief")
	await _shot("02-berkas")
	app.open_dialog("guide")
	await _shot("03-panduan", 0.6)
	app.close_dialog()

	app.start()
	game.m.fault.next = INF
	await _shot("04-kursi")
	app.visit("radio")
	await _shot("05-radio-panggilan")
	game.receive()
	game.m.fault.next = INF
	await _shot("06-radio-perintah")
	app.visit("map")
	game.move_plot(73.8, 3970.0)
	game.stamp()
	await _shot("07-peta")
	app.visit("loader")
	game.set_load("Lentera")
	_wait(1.0)
	game.ram()
	_wait(2.0)
	game.add_bag()
	await _shot("08-pemuat", 0.6)
	_wait(2.0)
	game.add_bag()
	_wait(2.0)
	game.breech()
	_wait(1.0)
	app.visit("panel")
	_aim(64.0, 29.8)
	await _shot("09-panel")
	game.lever_press(false)
	game.lever_drag(0.7)
	await _shot("10-tuas", 0.4)
	game.lever_drag(1.0)
	_wait(20.0)
	app.visit("radio")
	await _shot("11-laporan-pengamat")
	game.ask_photo()
	await _shot("12-foto", 0.8)
	var pane = app.panes.radio
	pane.box.get_parent().scroll_vertical = 600
	await _shot("12b-foto-gulir", 0.5)
	app.open_dialog("log")
	await _shot("13-log", 0.6)
	app.close_dialog()
	app.open_dialog("pause")
	await _shot("14-jeda", 0.6)
	app.open_dialog("settings")
	await _shot("15-pengaturan", 0.6)
	app.open_dialog("aim")
	await _shot("16-panduan-bidik", 0.6)
	app.close_dialog()
	app.open_dialog("summary")
	await _shot("17-ringkasan", 0.6)
	app.close_dialog()

	# Konvoi dengan cahaya, asap, dan kerusakan lampu.
	_mission("konvoi")
	game.receive()
	game.m.fault.next = INF
	_wait(20.0)
	var Convoy = load("res://scripts/convoy.gd")
	var ahead: Array = Convoy.point_at(game.m.def, game.m.convoy.s + 300.0)
	Convoy.land(game.m.convoy, game.m.def, "Lentera", ahead, game.m.elapsed, 1.0)
	_wait(3.0)
	app.visit("map")
	await _shot("18-konvoi-peta")
	app.visit("seat")
	game.m.fault.active = "lamp"
	app.visit("radio")
	await _shot("19-lampu-padam")
	game.fix()
	game.fix()
	game.m.fault.active = "jam"
	app.visit("panel")
	await _shot("20-macet")
	game.m.fault.active = ""

	# Satu malam sampai laporan fajar.
	app.act("night")
	game.receive()
	game.m.fault.next = INF
	app.visit("map")
	await _shot("21-malam")
	game.night.clock = 70.0 * 60000.0
	_wait(2.0)
	app.open_dialog("dawn")
	await _shot("22-fajar", 0.6)
	quit()
