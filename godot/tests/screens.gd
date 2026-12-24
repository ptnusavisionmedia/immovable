extends SceneTree
## Memotret tiap stasiun untuk diperiksa mata (butuh jendela, bukan headless):
## godot --path godot --resolution 1280x720 --script res://tests/screens.gd -- <folder>

var app: Node
var folder := ""


func _shot(name: String, seconds := 1.2) -> void:
	await create_timer(seconds).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join(name + ".png"))


func _wait(seconds: float) -> void:
	for i in int(seconds * 10.0):
		app.game.tick(0.1)


func _init() -> void:
	folder = OS.get_cmdline_user_args()[0]
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	app.voice.volume_db = -80.0
	var game = app.game
	await _shot("1-kursi")
	app.visit("radio")
	await _shot("2-radio")
	game.receive()
	app.visit("map")
	game.set_plot(73.8, 3970.0)
	await _shot("3-peta")
	app.visit("loader")
	game.take_shell("Lentera")
	_wait(1.0)
	game.ram()
	_wait(2.0)
	game.add_bag()
	await _shot("4-pemuat", 0.7)
	_wait(2.0)
	game.add_bag()
	_wait(2.0)
	game.breech()
	_wait(1.0)
	app.visit("panel")
	game.turn("az", 73.8 - game.az)
	game.turn("el", 29.8 - game.el)
	game.settle()
	await _shot("5-panel")
	app.lever.value = 0.6
	app.view.set_lever(0.6)
	app.lever.dragging = true
	app.lever.queue_redraw()
	await _shot("6-tuas", 0.5)
	app.lever.dragging = false
	game.fire()
	_wait(20.0)
	app.queue.clear()
	app._show_summary()
	await _shot("7-laporan", 0.6)
	quit()
