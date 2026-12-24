extends SceneTree
## Aturan permainan tanpa tampilan, dicocokkan dengan versi web:
## godot --headless --path godot --script res://tests/test_rules.gd

const Ballistics := preload("res://scripts/ballistics.gd")
const Game := preload("res://scripts/game.gd")
const Convoy := preload("res://scripts/convoy.gd")
const Weather := preload("res://scripts/weather.gd")
const Content := preload("res://scripts/content.gd")
const Web := preload("res://tests/web_cases.gd")

var failures := 0
var checks := 0
var heard: Array = []


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("GAGAL: " + message)


func _near(a: float, b: float, slack := 0.001) -> bool:
	return absf(a - b) < slack


func _wait(game, seconds: float) -> void:
	for i in int(round(seconds * 10.0)):
		game.tick(100.0)


func _calm(game) -> void:
	game.m.wind = {"from": "utara", "to": "selatan", "x": 0.0, "y": 0.0, "strength": "lemah", "drift": 0.0}
	game.m.weather.wind = game.m.wind
	game.m.weather.next_shift = INF
	game.m.weather.blobs = []
	game.m.fault.next = INF


## Misi berjalan tanpa angin dan tanpa kerusakan, perintah sudah diterima.
func _mission(id: String) -> Object:
	var game := Game.new()
	for mission in game.missions:
		if mission.id == id:
			game.selected = mission
	game.speak.connect(func(keys): heard.append_array(keys))
	game.start()
	_calm(game)
	game.receive()
	_calm(game)
	game.visit("panel")
	return game


func _aim(game, point: Array) -> int:
	var aim := Ballistics.polar(point[0], point[1])
	var charge := Game.smallest_charge(aim.range)
	game.m.act.az = aim.bearing
	game.m.act.el = Ballistics.elevation_for(charge, aim.range)
	return charge


func _load(game, shell: String, bags: int) -> void:
	game.visit("loader")
	if game.m.load.closed:
		game.breech()
		_wait(game, 1.0)
	game.set_load(shell)
	_wait(game, 1.0)
	game.arm()
	# Pendorong bisa selip: dorong lagi sampai masuk.
	for i in 6:
		game.ram()
		_wait(game, 1.5)
		if game.m.load.shell != "":
			break
	for i in bags:
		game.add_bag()
		_wait(game, 1.3)
	game.breech()
	_wait(game, 0.7)


func _shoot(game, shell: String, point: Array) -> void:
	var charge := _aim(game, point)
	_load(game, shell, charge)
	game.visit("panel")
	game.auto_pull()
	_wait(game, 0.8)


func _fire(game, shell: String, point: Array) -> void:
	_shoot(game, shell, point)
	_wait(game, 18.0)


func _init() -> void:
	_compare_with_web()
	_every_mission_winnable()
	_escort()
	_losses()
	_faults()
	_loader_and_crank()
	_night()
	for key in Content.LINES:
		_check(ResourceLoader.exists("res://audio/%s.mp3" % key), "klip hilang: " + key)
	for key in heard:
		_check(Content.LINES.has(key), "kunci radio tidak dikenal: " + key)
	for axis in ["short", "long", "left", "right"]:
		for meters in [60.0, 170.0, 700.0, 901.0]:
			_check(Content.LINES.has(Game.fragment(axis, meters)), "pecahan hilang: " + Game.fragment(axis, meters))
	print("%d pemeriksaan, semua lulus." % checks if failures == 0 else "%d dari %d pemeriksaan gagal." % [failures, checks])
	quit(1 if failures else 0)


func _compare_with_web() -> void:
	var target: Array = Content.MISSIONS[0].target
	for c in Web.IMPACTS:
		var hit := Ballistics.impact(c.az, c.el, int(c.charge), c.wind)
		var miss := Ballistics.offset(hit, target[0], target[1])
		_check(_near(hit.x, c.x) and _near(hit.y, c.y), "titik jatuh beda dari web: %s" % c)
		_check(_near(miss.along, c.along) and _near(miss.cross, c.cross), "selisih beda dari web: %s" % c)
		var polar := Ballistics.polar(Ballistics.to_map(hit).x, Ballistics.to_map(hit).y)
		_check(_near(polar.range, c.range, 1.0), "jarak peta beda dari web: %s" % c)

	var def: Dictionary = {}
	for mission in Content.MISSIONS:
		if mission.get("escort", false):
			def = mission.duplicate(true)
	var convoy := Convoy.create(def)
	var log_at := 0
	var shot_at := 0
	var now := 0.0
	var tick := 0
	while tick < 2400 and convoy.trucks > 0 and convoy.s < Convoy.length(def):
		now += 250.0
		if shot_at < Web.CONVOY_SHOTS.size() and int(Web.CONVOY_SHOTS[shot_at].tick) == tick:
			var shot: Dictionary = Web.CONVOY_SHOTS[shot_at]
			var result := Convoy.land(convoy, def, shot.shell, shot.at, now, shot.scale)
			_check(result.report == shot.report and result.events == shot.events, "tembakan konvoi %d: %s vs web %s" % [shot_at, result.report, shot.report])
			shot_at += 1
		var events := Convoy.step(convoy, def, 0.25, now)
		if not events.is_empty() or tick % 200 == 0:
			var web: Dictionary = Web.CONVOY[log_at] if log_at < Web.CONVOY.size() else {}
			_check(not web.is_empty() and int(web.tick) == tick and web.events == events and _near(web.s, convoy.s, 0.01) and int(web.trucks) == convoy.trucks
				and web.lit == convoy.lit and web.covered == convoy.covered, "konvoi beda dari web pada langkah %d: %s %s" % [tick, events, web])
			log_at += 1
		tick += 1
	_check(log_at == Web.CONVOY.size(), "jumlah kejadian konvoi beda dari web: %d vs %d" % [log_at, Web.CONVOY.size()])

	var index := [0]
	var random := func() -> float:
		var value: float = Web.SEQUENCE[index[0] % Web.SEQUENCE.size()]
		index[0] += 1
		return value
	var sky := Weather.create(Ballistics.random_wind(func(): return 0.1), random)
	var entry := 0
	for t in 1200:
		var events := Weather.step(sky, 0.5, t * 500.0, Ballistics.random_wind, random)
		if events.is_empty() and t % 100 != 0:
			continue
		var web: Dictionary = Web.WEATHER[entry]
		var at := [[120, 110], [360, 240], [600, 380]].map(func(p): return Weather.density(sky, p))
		var same: bool = int(web.tick) == t and web.wind == sky.wind.from + " " + sky.wind.strength and at == web.at.map(func(v): return int(v))
		_check(same, "cuaca beda dari web pada langkah %d: %s %s %s" % [t, sky.wind.from, at, web])
		entry += 1
	_check(entry == Web.WEATHER.size(), "jumlah catatan cuaca beda dari web")


func _every_mission_winnable() -> void:
	for mission in Content.MISSIONS:
		if mission.get("escort", false):
			continue
		for shell in ["pertama", "kedua"]:
			var game = _mission(mission.id)
			var stages: int = mission.stages.size() if mission.has("stages") else 1
			for stage in stages:
				var choices: Array = game.m.def.accepts.keys()
				var pick: String = choices[0] if shell == "pertama" else choices.back()
				_fire(game, pick, game.m.def.target)
				if stage < stages - 1:
					_check(game.m.phase == "order" and game.m.def.stage == stage + 1, "%s: tahap %d tidak lanjut (%s, %s)" % [mission.id, stage + 1, game.m.phase, game.m.shots.back().report])
			_check(game.m.phase == "won", "%s harus bisa dimenangkan, dapat %s (%s)" % [mission.id, game.m.phase, game.m.shots.back().report])
			_check(game.m.shots.size() == stages, "%s: jumlah tembakan %d" % [mission.id, game.m.shots.size()])
			if mission.has("shells"):
				_check(game.m.stock0 == int(mission.shells), "%s: persediaan %d" % [mission.id, game.m.stock0])
			_check(game.story() != "" and game.letter() != "" and game.summary_title().begins_with("Misi selesai"), "%s: ringkasan kosong" % mission.id)


func _escort() -> void:
	var game = _mission("konvoi")
	var def: Dictionary = game.m.def
	_shoot(game, "Godam", def.target)
	var guard := 0
	while not game.over() and guard < 4000:
		guard += 1
		var lights: Array = game.m.convoy.effects.filter(func(e): return e.kind == "light")
		if lights.is_empty() and game.m.flights.is_empty() and game.m.shells > 0:
			_shoot(game, "Lentera", Convoy.point_at(def, game.m.convoy.s + 420.0))
		_wait(game, 1.0)
	_check(game.m.phase == "won", "konvoi harus bisa sampai: %s, %s truk, %.0f m lagi" % [game.m.phase, game.m.convoy.trucks, game.road_left()])
	_check(not game.m.convoy.gun, "Godam harus menghancurkan meriam konvoi")
	_check(game.m.toll.enemy == 6, "awak meriam konvoi harus tercatat: %d" % game.m.toll.enemy)

	# Tanpa satu peluru pun konvoi tidak boleh selamat utuh.
	game = _mission("konvoi")
	_wait(game, 601.0)
	_check(game.m.phase == "lost", "konvoi tanpa bantuan harus gagal: %s" % game.m.phase)


func _losses() -> void:
	# Godam di dekat kawan menggagalkan misi.
	var game = _mission("lampu")
	_fire(game, "Godam", game.m.def.target)
	_check(game.m.phase == "lost" and game.m.failed == "friendly" and game.summary_title() == "Tembakan dihentikan", "Godam di kawan harus gagal")

	# Meleset terus sampai peluru habis; foto hanya dua.
	game = _mission("lampu")
	for i in Game.SHELLS:
		_fire(game, "Lentera", [200, 100])
		_check(game.m.shots[i].report != "", "laporan tembakan %d" % (i + 1))
		game.ask_photo()
	_check(game.m.phase == "lost" and game.m.shells == 0 and game.m.photos == 0, "peluru habis harus gagal")

	# Di kabut pekat foto ditolak.
	game = _mission("lampu")
	game.m.weather.blobs = [{"kind": "dense", "x": game.m.def.target[0], "y": game.m.def.target[1], "r": 100.0}]
	_fire(game, "Lentera", [200, 100])
	game.ask_photo()
	_check(game.m.photos == 2 and not game.m.shots[0].photo, "foto harus ditolak di kabut pekat")

	# Batas waktu.
	game = _mission("patroli")
	_wait(game, 241.0)
	_check(game.m.phase == "lost" and game.m.loss.title == "Waktu habis", "patroli harus kehabisan waktu")

	# Godam di dekat lumbung tetapi mengenai gudang: korban warga.
	game = _mission("lumbung")
	_fire(game, "Godam", Content.SITES[1].at)
	_check(game.m.toll.civil > 0 and game.letter().begins_with("Dari "), "korban warga tidak tercatat: %s" % game.m.toll)


func _break(game, name: String) -> void:
	game.m.fault.active = name
	game.m.fault.hits = 0


func _faults() -> void:
	var game = _mission("lampu")
	_break(game, "jam")
	var before: float = game.m.act.az
	game.start_crank("az", 1, "uji")
	_wait(game, 1.0)
	game.stop_crank()
	_check(_near(game.m.act.az, before), "engkol macet tidak boleh berputar")
	for i in 3:
		game.fix()
	_check(game.m.fault.active == "" and game.m.fault.next < INF, "engkol harus pulih setelah tiga ketukan")

	_break(game, "breech")
	game.visit("loader")
	game.breech()
	_check(game.loader_anim == null, "sungsang nyangkut tidak boleh bergerak")
	game.fix()
	_check(game.m.fault.active == "breech", "satu pukulan belum cukup untuk sungsang")
	game.fix()
	_check(game.m.fault.active == "", "sungsang harus bebas setelah dua pukulan")

	_break(game, "lamp")
	_check(game.blackout() and game.fix_label("radio") != "" and game.fix_label("panel") == "", "lampu padam hanya diperbaiki di radio")
	game.fix()
	_check(game.m.fault.active == "lamp", "perbaikan dari stasiun lain tidak boleh berlaku")
	game.visit("radio")
	game.fix()
	game.fix()
	_check(not game.blackout(), "lampu harus menyala lagi")
	game.m.fault.last = "lamp"
	game.m.fault.next = game.m.elapsed
	_wait(game, 0.1)
	_check(game.m.fault.active in ["jam", "breech"] and game.m.fault.hits == 0 and game.m.fault.count == 1, "kerusakan acak harus muncul, bukan yang baru saja: %s" % game.m.fault)


func _loader_and_crank() -> void:
	var game = _mission("lampu")
	game.visit("loader")
	game.set_load("Godam")
	_wait(game, 1.0)
	game.ram()
	_check(game.loader_anim == null, "Godam tidak boleh didorong sebelum pen dicabut")
	game.unload()
	_check(game.m.load.tray == "" and not game.ready(), "kamar harus kosong lagi")

	# Ketuk 0,1 derajat, lalu tahan: makin cepat.
	game.visit("panel")
	var before: float = game.m.act.el
	game.start_crank("el", 1, "uji")
	_wait(game, 0.1)
	game.stop_crank()
	_wait(game, 1.0)
	_check(_near(game.m.act.el, before + 0.1), "ketukan engkol harus 0,1 derajat: %.3f" % (game.m.act.el - before))
	before = game.m.act.az
	game.start_crank("az", 1, "uji")
	_wait(game, 3.0)
	_check(game.driving, "turret harus bergerak selagi ditahan")
	game.stop_crank()
	_wait(game, 2.0)
	var moved: float = fposmod(game.m.act.az - before, 360.0)
	_check(moved > 15.0 and moved < 35.0 and not game.driving, "putaran tahan 3 detik: %.1f derajat" % moved)

	# Tuas dilepas setengah jalan tidak menembak.
	_load(game, "Lentera", 2)
	game.visit("panel")
	_check(game.lever_press(false), "tuas harus bisa dipegang")
	game.lever_drag(0.5)
	game.lever_release()
	_wait(game, 1.0)
	_check(game.m.shots.is_empty() and game.lever.value == 0.0, "tuas setengah jalan harus kembali")


func _night() -> void:
	var game := Game.new()
	game.begin(true)
	_calm(game)
	_check(game.m.shells == 40, "satu malam mulai dengan 40 peluru: %d" % game.m.shells)
	game.receive()
	_calm(game)
	_fire(game, "Lentera", game.m.def.target)
	game.bank()
	game.bank()
	_check(game.night.stock == 39 and game.night.results.size() == 1 and game.next_call().id == "tirai", "hasil misi harus masuk catatan malam sekali: %s" % game.night)
	game.selected = game.next_mission()
	game.start()
	_calm(game)
	_check(game.m.shells == 39, "peluru terbawa ke misi berikutnya")
	game.receive()
	_calm(game)
	game.night.clock = 70.0 * 60000.0
	_wait(game, 0.2)
	_check(game.m.phase == "lost" and game.m.loss.title == "Fajar", "fajar harus menutup malam: %s" % game.m.phase)
	game.bank()
	_check(game.night.dawn and game.next_call() == null and game.dawn_text().contains("Fajar datang"), "laporan fajar")
