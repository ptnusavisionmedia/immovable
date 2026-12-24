extends RefCounted
## Aturan misi tanpa tampilan: dipakai UI dan uji headless. Mengikuti game.js.

signal said(keys: Array, label: String)
signal changed
signal fired

const Content := preload("res://scripts/content.gd")
const Ballistics := preload("res://scripts/ballistics.gd")

const STOCK := 6
const DURATIONS := {"place": 0.42, "ram": 1.4, "bag": 1.25, "close": 0.62, "open": 0.62}
const NERVE_SPREAD := [0.1, 0.25, 0.45]
const BUCKETS := [50, 100, 150, 200, 300, 400, 600, 800]

var rng := RandomNumberGenerator.new()
var mission: Dictionary = Content.MISSION
var phase := "call"   # call, order, waiting, retry, won, lost
var wind := {}
var az := 180.0
var el := 15.0
var plot_bearing := 40.0
var plot_range := 2000.0
var gun := {}         # tray, shell, charge, closed, armed
var busy := {}        # animasi pemuat yang sedang jalan: kind, t, duration
var shells := STOCK
var heat := 0.0
var shots: Array = []
var pending := {}     # peluru yang belum dilaporkan: shot, age, delay, interim
var civil := 0
var sites_hit: Array = []
var outcome := {}
var failed := ""
var elapsed := 0.0


func _init() -> void:
	rng.randomize()
	start()


func start() -> void:
	phase = "call"
	wind = Ballistics.random_wind(rng)
	az = roundf(150.0 + rng.randf() * 120.0)
	el = Ballistics.EL_MIN
	plot_bearing = 40.0
	plot_range = 2000.0
	gun = _empty_gun(false)
	busy = {}
	shells = STOCK
	heat = 0.0
	shots = []
	pending = {}
	civil = 0
	sites_hit = []
	outcome = {}
	failed = ""
	elapsed = 0.0


func _empty_gun(closed: bool) -> Dictionary:
	return {"tray": "", "shell": "", "charge": 0, "closed": closed, "armed": false}


func over() -> bool:
	return phase == "won" or phase == "lost"


func can_edit() -> bool:
	return phase == "order" or phase == "retry"


func can_load() -> bool:
	return can_edit() and busy.is_empty()


func can_fire() -> bool:
	return can_edit() and busy.is_empty() and gun.closed and gun.shell != "" and gun.charge > 0


func receive() -> void:
	if phase != "call":
		return
	phase = "order"
	said.emit([mission.order], "Perintah misi")
	changed.emit()


func tick(dt: float) -> void:
	if not over():
		elapsed += dt
	heat = maxf(0.0, heat - dt / 28.0)
	if not busy.is_empty():
		busy.t += dt
		if busy.t >= busy.duration:
			_finish_loading(busy.kind)
			busy = {}
			changed.emit()
	if not pending.is_empty():
		pending.age += dt
		if not pending.interim and pending.age >= 4.6:
			pending.interim = true
			said.emit([_pick(["interim1", "interim2", "interim3"])], "Laporan sementara")
		if pending.age >= pending.delay:
			_resolve(pending.shot)


## Peta: benang dari turret ke titik yang disentuh.
func set_plot(bearing: float, distance: float) -> void:
	if not can_edit():
		return
	plot_bearing = fposmod(snappedf(bearing, 0.5), 360.0)
	plot_range = snappedf(clampf(distance, 500.0, 6500.0), 10.0)
	changed.emit()


func turn(axis: String, degrees: float) -> void:
	if not can_edit():
		return
	if axis == "az":
		az = fposmod(az + degrees, 360.0)
	else:
		el = clampf(el + degrees, Ballistics.EL_MIN, Ballistics.EL_MAX)
	changed.emit()


## Saat engkol dilepas, bacaan menetap di kelipatan 0,1 derajat.
func settle() -> void:
	az = fposmod(snappedf(az, 0.1), 360.0)
	el = snappedf(el, 0.1)
	changed.emit()


func heat_spread() -> float:
	return 1.0 + 0.4 * maxf(0.0, heat - 1.4)


# ---- Pemuat ----

func _run(kind: String) -> void:
	busy = {"kind": kind, "t": 0.0, "duration": DURATIONS[kind]}
	changed.emit()


func take_shell(shell: String) -> void:
	if not can_load() or gun.closed or gun.shell != "":
		return
	gun.tray = shell
	gun.armed = false
	_run("place")


## Peluru ledak baru bisa dimuat setelah pen pengamannya dicabut.
func arm() -> void:
	if not can_load() or gun.closed or gun.tray == "" or not Content.SHELLS[gun.tray].lethal or gun.armed:
		return
	gun.armed = true
	changed.emit()


func can_ram() -> bool:
	return can_load() and not gun.closed and gun.tray != "" and (not Content.SHELLS[gun.tray].lethal or gun.armed)


func ram() -> void:
	if can_ram():
		_run("ram")


func can_bag() -> bool:
	return can_load() and not gun.closed and gun.shell != "" and gun.tray == "" and gun.charge < 3


func add_bag() -> void:
	if can_bag():
		_run("bag")


func can_breech() -> bool:
	return can_load() and (gun.closed or (gun.shell != "" and gun.charge > 0 and gun.tray == ""))


func breech() -> void:
	if can_breech():
		_run("open" if gun.closed else "close")


func can_unload() -> bool:
	return can_load() and not gun.closed and (gun.shell != "" or gun.tray != "")


func unload() -> void:
	if can_unload():
		gun = _empty_gun(false)
		changed.emit()


func _finish_loading(kind: String) -> void:
	match kind:
		"ram":
			gun.shell = gun.tray
			gun.tray = ""
		"bag":
			gun.charge += 1
		"close":
			gun.closed = true
		"open":
			gun.closed = false


# ---- Tembakan dan laporan ----

func fire() -> bool:
	if not can_fire():
		return false
	settle()
	var spread := heat_spread()
	var shot := {
		"n": shots.size() + 1, "az": az, "el": el, "charge": gun.charge, "shell": gun.shell, "report": "",
		"impact": Ballistics.impact(az, el, gun.charge, wind, rng.randf(), rng.randf(), spread),
	}
	heat += 1.25 if shot.charge == 3 else 1.0
	shots.append(shot)
	shells -= 1
	# Sungsang tetap tertutup dan kosong: operator harus ke pemuat untuk mengisi lagi.
	gun = _empty_gun(true)
	phase = "waiting"
	# Waktu luncur mengikuti jarak; 1,5 detik tambahan adalah kabut tebal.
	pending = {"shot": shot, "age": 0.0, "interim": false, "delay": clampf(7600.0 + shot.impact.range, 9000.0, 12500.0) / 1000.0 + 1.5}
	fired.emit()
	changed.emit()
	return true


## Ketegangan pengamat: 0 tenang, 1 tegang, 2 panik.
func nerve() -> int:
	var reported := shots.filter(func(s): return s.report != "").size()
	var level: int = int(mission.get("nerve", 0)) + (1 if reported >= 2 else 0) + (1 if shells <= 1 else 0)
	return clampi(level, 0, 2)


static func fragment(axis: String, meters: float) -> String:
	if meters > 900.0:
		return axis + "Far"
	var best: int = BUCKETS[0]
	for value in BUCKETS:
		if absf(value - meters) < absf(best - meters):
			best = value
	return axis + str(best)


func _pick(list: Array) -> String:
	return list[rng.randi() % list.size()]


## Pengamat menaksir dari luar: laporannya dibulatkan dan meleset sesuai ketegangannya.
func report(shot: Dictionary) -> Dictionary:
	var miss := Ballistics.offset(shot.impact, mission.target[0], mission.target[1])
	var accepted: bool = mission.accepts.has(shot.shell)
	if Content.SHELLS[shot.shell].lethal and mission.friendly and miss.distance <= 350.0:
		return {"hit": false, "fail": "friendly", "keys": ["ceasefire"], "short": "Peluru tajam jatuh di dekat kawan"}
	if miss.distance <= mission.radius:
		if accepted:
			return {"hit": true, "keys": [_pick(mission.accepts[shot.shell].keys)], "short": "Tepat sasaran"}
		return {"hit": false, "keys": ["wrongShell"], "short": "Tepat, tetapi pelurunya salah"}

	var keys: Array = []
	if miss.distance < 250.0:
		keys.append(_pick(["near1", "near2"]))
	elif miss.distance > 900.0:
		keys.append("far1")
	else:
		keys.append(_pick(["miss1", "miss2"]))
	var level := nerve()
	var spread: float = NERVE_SPREAD[level]
	if level > 0:
		keys.append(_pick(["unsure1", "unsure2"] if level == 1 else ["panic1", "panic2"]))

	var axes: Array = []
	for axis in [[miss.along, "short", "long"], [miss.cross, "left", "right"]]:
		if absf(axis[0]) >= 60.0:
			axes.append(axis)
	# Tegang: kadang hanya arah paling mencolok. Panik: kadang satu arah terbalik.
	if level == 1 and axes.size() == 2 and rng.randf() < 0.25:
		axes = [axes[0] if absf(axes[0][0]) > absf(axes[1][0]) else axes[1]]
	if level == 2 and not axes.is_empty() and rng.randf() < 0.3:
		var wrong: Array = axes[rng.randi() % axes.size()]
		wrong[0] = -wrong[0]

	var parts: PackedStringArray = []
	var words := {"short": "kurang", "long": "lewat", "left": "kiri", "right": "kanan"}
	for axis in axes:
		var name: String = axis[1] if axis[0] < 0.0 else axis[2]
		var size := maxf(60.0, absf(axis[0]) * (1.0 - spread + rng.randf() * 2.0 * spread))
		var key := fragment(name, size)
		keys.append(key)
		var amount := ">900" if key.ends_with("Far") else key.substr(name.length())
		parts.append("%s %s m" % [words[name], amount])
	if not accepted:
		keys.append("wrongShell")
		parts.append("peluru salah")
	return {"hit": false, "keys": keys, "short": " · ".join(parts)}


## Setiap Godam yang mendarat dihitung harganya. Mengembalikan klip radio.
func _tally(shot: Dictionary) -> Array:
	var keys: Array = []
	if not Content.SHELLS[shot.shell].lethal:
		return keys
	var at := Ballistics.to_map(shot.impact)
	for site in Content.SITES:
		var distance := at.distance_to(Vector2(site.at[0], site.at[1])) * Ballistics.METERS_PER_UNIT
		if distance > site.radius:
			continue
		civil += maxi(1, roundi(site.people * (1.0 - distance / site.radius)))
		if not sites_hit.has(site.name):
			sites_hit.append(site.name)
		keys.append(site.clip)
	return keys


func _resolve(shot: Dictionary) -> void:
	var result := report(shot)
	var keys: Array = _tally(shot) + result.keys
	pending = {}
	shot.report = result.short
	if result.hit:
		phase = "won"
		outcome = mission.accepts[shot.shell]
	elif result.has("fail"):
		phase = "lost"
		failed = result.short
	elif shells == 0:
		phase = "lost"
		failed = "Persediaan peluru habis."
		keys.append("out")
	else:
		phase = "retry"
		keys.append("last" if shells == 1 else _pick(["again1", "again2"]))
	said.emit(keys, "Laporan akhir" if over() else "Laporan tembakan %d" % shot.n)
	changed.emit()
