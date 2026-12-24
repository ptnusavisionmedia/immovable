extends SceneTree
## Memainkan misi 01 hanya dengan sentuhan tiruan di layar (butuh jendela):
## godot --path godot --resolution 1280x720 --script res://tests/test_touch.gd

var app: Node
var failures := 0


func _check(condition: bool, message: String) -> void:
	print(("ok     " if condition else "GAGAL  ") + message)
	if not condition:
		failures += 1


func _frames(count := 3) -> void:
	for i in count:
		await process_frame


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


func _tap(control: Control) -> void:
	var at := control.get_global_rect().get_center()
	_check(control.is_visible_in_tree(), "terlihat: %s" % (control.text if control is Button else control.name))
	_mouse(at, true)
	_mouse(at, false)
	await _frames()


## Animasi pemuat dimajukan lewat jam permainan supaya uji tidak menunggu.
func _finish() -> void:
	for i in 30:
		app.game.tick(0.1)
	await _frames()


func _button(parent: Node, text: String) -> Button:
	for node in parent.find_children("*", "Button", true, false):
		if node.text == text:
			return node
	return null


func _init() -> void:
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	await _frames(10)
	app.voice.volume_db = -80.0
	var game = app.game
	game.wind = {"from": "utara", "to": "selatan", "x": 0.0, "y": 0.0, "strength": "lemah", "drift": 0.0}

	await _tap(app.nav.radio)
	_check(app.station == "radio", "tombol Radio membuka stasiun radio")
	await _tap(app.receive_button)
	_check(game.phase == "order", "panggilan diterima")

	await _tap(app.nav.map)
	await _frames(10)
	var sheet: Control = app.map_sheet
	var goal := Vector2(461, 314) / Vector2(700, 480) * sheet.size + sheet.global_position
	_mouse(goal, true)
	_mouse(goal, false)
	await _frames()
	_check(absf(game.plot_bearing - 73.8) < 1.0 and absf(game.plot_range - 3968.0) < 60.0,
		"sentuhan di peta: azimut %.1f, jarak %d" % [game.plot_bearing, game.plot_range])

	await _tap(app.nav.loader)
	await _frames(10)
	await _tap(app.loader_buttons.Lentera)
	await _finish()
	await _tap(app.loader_buttons.ram)
	await _finish()
	for i in 2:
		await _tap(app.loader_buttons.bag)
		await _finish()
	await _tap(app.loader_buttons.breech)
	await _finish()
	_check(game.can_fire(), "pemuat lengkap lewat sentuhan: %s" % game.gun)

	await _tap(app.nav.panel)
	await _frames(10)
	var wheel: Control = app.wheels.az
	var center := wheel.get_global_rect().get_center()
	var before: float = game.az
	_mouse(center + Vector2(70, 0), true)
	for i in range(1, 7):
		_move(center + Vector2.from_angle(i * 0.15) * 70.0)
	_mouse(center + Vector2.from_angle(0.9) * 70.0, false)
	await _frames()
	var turned := wrapf(game.az - before, -180.0, 180.0)
	_check(absf(turned - 4.3) < 0.3, "roda azimut diputar 0,9 rad menggeser %.1f derajat" % turned)
	before = game.el
	var plus := app.wheels.el.get_parent().find_children("*", "Button", true, false)[1] as Button
	await _tap(plus)
	_check(absf(game.el - before - 0.1) < 0.001, "ketuk +0,1 pada elevasi: %.1f" % game.el)
	game.turn("az", 73.8 - game.az)
	game.turn("el", 29.8 - game.el)
	await _frames()

	var lever: Control = app.lever
	var box := lever.get_global_rect()
	var grip := box.position + Vector2(60, box.size.y / 2.0)
	_mouse(grip, true)
	_move(grip + Vector2(box.size.x * 0.3, 0))
	_mouse(grip + Vector2(box.size.x * 0.3, 0), false)
	await create_timer(0.8).timeout
	_check(game.shots.is_empty() and lever.value == 0.0, "tuas setengah jalan kembali tanpa menembak")
	_mouse(grip, true)
	_move(grip + Vector2(box.size.x, 0))
	_mouse(grip + Vector2(box.size.x, 0), false)
	await _frames()
	_check(game.shots.size() == 1 and game.phase == "waiting", "tuas ditarik penuh menembak")
	for i in 200:
		game.tick(0.1)
	_check(game.phase == "won", "misi selesai: %s" % game.phase)
	app.queue.clear()
	app._next_clip()
	await _frames(10)
	await _tap(_button(app.summary, "Main lagi"))
	_check(game.phase == "call" and game.shells == 6 and not app.summary.visible, "Main lagi memulai ulang")

	print("Semua uji sentuh lulus." if failures == 0 else "%d uji gagal." % failures)
	quit(1 if failures else 0)
