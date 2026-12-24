extends SceneTree
## godot --headless --path godot --script res://tests/test_prototype.gd

const Ballistics := preload("res://scripts/ballistics.gd")
const Game := preload("res://scripts/game.gd")
const Content := preload("res://scripts/content.gd")
const Cases := preload("res://tests/ballistics_cases.gd")

var failures := 0


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr("GAGAL: " + message)


func _near(a: float, b: float) -> bool:
	return absf(a - b) < 0.001


func _wait(game, seconds: float) -> void:
	for i in int(seconds * 10.0):
		game.tick(0.1)


func _load(game, shell: String, bags: int) -> void:
	if game.gun.closed:
		game.breech()
		_wait(game, 1.0)
	game.take_shell(shell)
	_wait(game, 1.0)
	game.arm()
	game.ram()
	_wait(game, 2.0)
	for i in bags:
		game.add_bag()
		_wait(game, 2.0)
	game.breech()
	_wait(game, 1.0)


## Game tanpa angin, sudah menerima perintah, laras diarahkan ke titik peta.
func _aimed(point: Vector2) -> Object:
	var game := Game.new()
	game.wind = {"from": "utara", "to": "selatan", "x": 0.0, "y": 0.0, "strength": "lemah", "drift": 0.0}
	game.receive()
	var aim := Ballistics.polar(point.x, point.y)
	game.turn("az", aim.bearing - game.az)
	game.turn("el", Ballistics.elevation_for(2, aim.range) - game.el)
	return game


func _init() -> void:
	for c in Cases.CASES:
		var hit := Ballistics.impact(c.az, c.el, int(c.charge), c.wind)
		var miss := Ballistics.offset(hit, Content.MISSION.target[0], Content.MISSION.target[1])
		var map := Ballistics.map_point(Ballistics.polar(Ballistics.to_map(hit).x, Ballistics.to_map(hit).y).bearing, c.range)
		_check(_near(hit.x, c.x) and _near(hit.y, c.y), "titik jatuh beda dari web: %s" % c)
		_check(_near(miss.along, c.along) and _near(miss.cross, c.cross), "selisih beda dari web: %s" % c)
		_check(map.distance_to(Ballistics.to_map(hit)) < 0.01, "titik peta tidak bolak-balik: %s" % c)

	var target := Vector2(Content.MISSION.target[0], Content.MISSION.target[1])

	# Alur menang.
	var game = _aimed(target)
	var heard: Array = []
	game.said.connect(func(keys, _label): heard.append_array(keys))
	_check(not game.can_fire(), "meriam kosong tidak boleh menembak")
	_load(game, "Lentera", 2)
	_check(game.can_fire(), "muatan lengkap harus bisa ditembakkan: %s" % game.gun)
	_check(game.fire(), "tembakan pertama")
	_check(game.phase == "waiting" and game.shells == Game.STOCK - 1 and game.gun.shell == "", "keadaan setelah menembak")
	_wait(game, 20.0)
	_check(game.phase == "won", "bidikan tepat harus menang, dapat %s (%s)" % [game.phase, game.shots[0].report])
	for key in heard:
		_check(Content.LINES.has(key) and ResourceLoader.exists("res://audio/%s.mp3" % key), "klip hilang: " + key)

	# Godam di dekat kawan menggagalkan misi dan butuh pen dicabut.
	game = _aimed(target)
	game.take_shell("Godam")
	_wait(game, 1.0)
	game.ram()
	_check(game.busy.is_empty(), "Godam tidak boleh didorong sebelum pen dicabut")
	game.unload()
	_load(game, "Godam", 2)
	game.fire()
	_wait(game, 20.0)
	_check(game.phase == "lost" and game.civil == 0, "Godam di sasaran berkawan harus gagal: %s" % game.phase)

	# Meleset terus sampai peluru habis.
	game = _aimed(Vector2(200, 100))
	for i in Game.STOCK:
		_load(game, "Lentera", 2)
		_check(game.fire(), "tembakan %d" % (i + 1))
		_wait(game, 20.0)
		_check(game.shots[i].report != "", "laporan tembakan %d" % (i + 1))
	_check(game.phase == "lost" and game.shells == 0, "peluru habis harus gagal")

	# Semua klip yang mungkin diputar harus ada.
	for key in Content.LINES:
		_check(ResourceLoader.exists("res://audio/%s.mp3" % key), "klip hilang: " + key)
	for axis in ["short", "long", "left", "right"]:
		for meters in [60.0, 170.0, 700.0, 901.0]:
			_check(Content.LINES.has(Game.fragment(axis, meters)), "pecahan hilang: " + Game.fragment(axis, meters))

	print("Semua uji lulus." if failures == 0 else "%d uji gagal." % failures)
	quit(1 if failures else 0)
