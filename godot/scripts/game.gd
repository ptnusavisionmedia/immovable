extends RefCounted
## Seluruh aturan permainan, tanpa tampilan: salinan game.js. Waktu dalam milidetik seperti di web.
## Nama fungsi mengikuti game.js supaya perubahan di web mudah disalin.

signal changed                                  # pengganti refresh()
signal caption(source: String, kind: String, text: String)
signal speak(keys: Array)
signal effect(name: String)
signal stop_voice
signal shot_fired
signal logged

const Ballistics := preload("res://scripts/ballistics.gd")
const Convoy := preload("res://scripts/convoy.gd")
const Weather := preload("res://scripts/weather.gd")
const Data := preload("res://scripts/content.gd")

const SHELLS := 6
const CRANK_RATE := {"az": {"min": 1.2, "max": 14.0}, "el": {"min": 0.6, "max": 6.0}}
const DIAL_STEP := {"az": 30.0, "el": 10.0}     # derajat per satu putaran roda tangan
const NIGHT := {"stock": 40, "start": 1320, "length": 420, "scale": 6.0}
const DURATIONS := {"place": 420.0, "ram": 1400.0, "bag": 1250.0, "close": 620.0, "open": 620.0}
const NERVE_SPREAD := [0.1, 0.25, 0.45]
const NERVE_TEXT := ["Tenang · taksirannya bisa dipegang", "Tegang · taksirannya kasar, kadang hanya satu arah",
	"Panik · taksirannya bisa jauh meleset, bahkan terbalik arah"]
const FOG_NAMES := ["Tipis", "Tebal", "Pekat"]
const FOG_EFFECTS := ["pengamat lebih tenang, cahaya Lentera penuh", "keadaan biasa",
	"pengamat makin tegang, foto tidak bisa diambil, cahaya Lentera menyempit"]
const LIGHT_SCALE := [1.0, 0.85, 0.65]
const ESCORT_LINES := {"lit": "cvLit", "dark": "cvDark", "zone": "cvZone", "hit": "cvHit", "smoke": "cvSmoke",
	"gunDown": "cvGunDown", "own": "cvOwn", "boom": "cvBoom", "half": "cvHalf", "ahead": "cvAhead"}
const URGENT := ["zone", "hit", "own", "gunDown"]
const BUCKETS := [50, 100, 150, 200, 300, 400, 600, 800]
const MAX_FAULTS := 3
const FAULTS := {
	"jam": {"station": "panel", "where": "panel bidik", "title": "Engkol azimut macet",
		"text": "Gigi traverse macet. Engkol azimut tidak mau berputar. Ketuk rumah giginya di panel bidik.",
		"steps": ["Ketuk rumah gigi azimut", "Ketuk lagi", "Ketuk sekali lagi"], "done": "Gigi traverse lepas. Engkol azimut berputar lagi."},
	"breech": {"station": "loader", "where": "stasiun pemuat", "title": "Sungsang nyangkut",
		"text": "Blok sungsang nyangkut di relnya. Pukul tuasnya di stasiun pemuat.",
		"steps": ["Pukul tuas sungsang", "Pukul sekali lagi"], "done": "Blok sungsang bebas lagi."},
	"lamp": {"station": "radio", "where": "stasiun radio", "title": "Lampu padam",
		"text": "Sekering lampu putus. Ruang turret gelap. Ganti sekeringnya di kotak bawah radio.",
		"steps": ["Cabut sekering putus", "Pasang sekering cadangan"], "done": "Lampu menyala lagi."},
}

var rng := RandomNumberGenerator.new()
var missions: Array = Data.MISSIONS.duplicate(true)
var selected: Dictionary
var night = null              # null atau catatan satu malam
var m: Dictionary             # misi yang sedang berjalan
var playing := false
var paused := false
var reduced_motion := false

var loader_anim = null        # {kind, t, duration}
var lever := {"mode": "idle", "value": 0.0, "time": 0.0, "from": 0.0, "moved": false, "physical": false}
var crank := {}
var driving := false
var drive_level := 0.0
var drive_time := 0.0
var clunked := false
var motor := [false, false]


func _init() -> void:
	rng.randomize()
	selected = missions[0]
	_reset_crank()
	m = new_mission()


func _random() -> float:
	return rng.randf()


func pick(list: Array):
	return list[rng.randi() % list.size()]


func shell_type(name: String) -> Dictionary:
	return Data.SHELLS[name]


# ---- Misi ----

## Misi bertahap: data dasar ditimpa entri stages yang sedang berjalan.
func stage_def(base: Dictionary, i: int) -> Dictionary:
	if not base.has("stages"):
		return base
	var def := base.duplicate()
	def.merge(base.stages[i], true)
	def["stage"] = i
	def["stage_count"] = base.stages.size()
	return def


func new_night() -> Dictionary:
	return {"stock": NIGHT.stock, "clock": 0.0, "toll": {"civil": 0, "enemy": 0, "sites": [], "godam": 0}, "results": [], "dawn": false}


func new_mission() -> Dictionary:
	var az := roundf(150.0 + rng.randf() * 120.0)
	var wind := Ballistics.random_wind(_random)
	var stock: int = night.stock if night != null else int(selected.get("shells", SHELLS))
	return {
		"base": selected, "def": stage_def(selected, 0), "outcome": null, "failed": "", "heat": 0.0, "crew_paid": {}, "stage_done": [],
		"phase": "call", "view": "seat", "wind": wind, "weather": Weather.create(wind, _random), "sky_announce": false, "sky_told": 1, "sky_shown": -1,
		"plot": {"bearing": 40.0, "range": 2000.0}, "note": null,
		# tray: peluru di baki; shell dan charge: yang sudah di kamar; closed: blok sungsang.
		"load": {"tray": "", "shell": "", "charge": 0, "closed": false, "armed": false},
		"act": {"az": az, "el": 15.0}, "shells": stock, "stock0": stock, "banked": false, "shots": [],
		"log": [], "elapsed": 0.0, "pending": null, "radio_unread": false, "photos": 2,
		# Harga peluru ledak.
		"toll": {"civil": 0, "enemy": 0, "sites": [], "crew_word": "", "crew_place": ""},
		# Kerusakan turret tua.
		"fault": {"active": "", "hits": 0, "next": INF, "count": 0, "last": ""}, "rams": 0,
		"convoy": Convoy.create(selected) if selected.get("escort", false) else null, "flights": [], "started_at": 0.0, "last_post": -1e9, "loss": null,
	}


func _reset_crank() -> void:
	for axis in ["az", "el"]:
		crank[axis] = {"dir": 0, "held": 0.0, "vel": 0.0, "backlog": 0.0, "source": ""}


func start() -> void:
	stop_voice.emit()
	m = new_mission()
	playing = true
	paused = false
	reset_lever()
	loader_anim = null
	_reset_crank()
	driving = false
	drive_level = 0.0
	clunked = false
	post([m.def.call], "Panggilan masuk")
	changed.emit()


func begin(night_mode: bool) -> void:
	if night_mode:
		night = new_night()
		selected = missions[0]
	start()


func go_home() -> void:
	night = null
	playing = false
	paused = false
	reset_lever()
	driving = false
	drive_level = 0.0
	_set_motor(false, false)
	stop_voice.emit()


func over() -> bool:
	return m.phase == "won" or m.phase == "lost"


func index() -> int:
	return missions.find(m.base)


func post(keys: Array, label: String) -> void:
	var words: PackedStringArray = []
	for key in keys:
		words.append(Data.LINES[key])
	var message := {"keys": keys.duplicate(), "text": " ".join(words), "label": label, "time": m.elapsed}
	m.log.append(message)
	m.last_post = m.elapsed
	m.radio_unread = m.view != "radio"
	effect.emit("ring")
	speak.emit(keys)
	caption.emit("Pos Greyford", label, message.text)
	logged.emit()


# ---- Jam ----

func tick(dt: float) -> void:
	if not playing or paused:
		return
	if not over():
		m.elapsed += dt
	_advance_lever(dt)
	_advance_loader(dt)
	_drive_turret(minf(dt, 100.0))
	var pending = m.pending
	if pending != null:
		var age: float = m.elapsed - pending.at
		if not pending.interim and age >= 4600.0:
			pending.interim = true
			post([pick(["interim1", "interim2", "interim3"])], "Laporan sementara")
			changed.emit()
		if age >= pending.delay:
			resolve(pending.shot)
	if m.convoy != null and not over() and m.phase != "call":
		_escort_tick(minf(dt, 5000.0))
	if not over() and m.phase != "call":
		_weather_tick(minf(dt, 5000.0))
	if not over() and m.phase != "call":
		_fault_tick()
	if night != null and not over() and dawn_left() <= 0.0:
		_dawn()
	m.heat = maxf(0.0, m.heat - minf(dt, 250.0) / 28000.0)
	if m.base.has("limit") and not over() and m.phase != "call" and m.elapsed - m.started_at >= m.base.limit:
		_time_up()


# ---- Satu malam ----

func night_ms() -> float:
	return night.clock + (0.0 if m.banked else m.elapsed)


func dawn_left() -> float:
	return NIGHT.length * 60000.0 / NIGHT.scale - night_ms()


func night_clock() -> String:
	var minutes := int(floor(NIGHT.start + minf(NIGHT.length, night_ms() / 1000.0 * NIGHT.scale / 60.0))) % 1440
	return "%02d.%02d" % [minutes / 60, minutes % 60]


## Misi berikutnya dalam satu malam, atau null bila malam harus ditutup.
func next_call():
	if night == null or night.dawn or night.stock <= 0 or index() + 1 >= missions.size():
		return null
	return missions[index() + 1]


func next_mission():
	return missions[index() + 1] if index() + 1 < missions.size() else null


## Pindahkan hasil misi ke catatan malam, sekali saja per misi.
func bank() -> void:
	if night == null or m.banked or not over():
		return
	night.clock += m.elapsed
	m.banked = true
	night.stock = m.shells
	night.dawn = dawn_left() <= 0.0
	night.toll.civil += m.toll.civil
	night.toll.enemy += m.toll.enemy
	night.toll.godam += lethal_shots()
	for name in m.toll.sites:
		if not night.toll.sites.has(name):
			night.toll.sites.append(name)
	var trucks = null
	if m.convoy != null:
		trucks = m.convoy.trucks if m.phase == "won" else 0
	night.results.append({"id": m.base.id, "won": m.phase == "won", "used": m.shots.size(), "trucks": trucks})


func lethal_shots() -> int:
	return m.shots.filter(func(s): return shell_type(s.shell).lethal).size()


func _time_up() -> void:
	m.flights = []
	m.pending = null
	m.phase = "lost"
	m.loss = {"title": "Waktu habis", "story": m.base.timeUp}
	post([m.base.get("timeUpKey", "timeUp")], "Laporan akhir")
	changed.emit()


func _dawn() -> void:
	m.flights = []
	m.pending = null
	m.phase = "lost"
	m.loss = {"title": "Fajar", "story": "Kabut terangkat sebelum tugas ini selesai. Turret terlihat dari bukit timur dan harus diam."}
	caption.emit("Pos Greyford", "Fajar", "Turret, fajar. Kabut terangkat. Hentikan tembakan.")
	changed.emit()


# ---- Turret tua yang rewel ----

func _fault_tick() -> void:
	var fault: Dictionary = m.fault
	if fault.active != "" or fault.count >= MAX_FAULTS or m.elapsed < fault.next:
		return
	fault.active = pick(FAULTS.keys().filter(func(name): return name != fault.last))
	fault.last = fault.active
	fault.hits = 0
	fault.count += 1
	effect.emit("click" if fault.active == "lamp" else "clunk")
	caption.emit("Operator turret", "Kerusakan", FAULTS[fault.active].text)
	changed.emit()


## Label tombol perbaikan di stasiun ini, kosong bila tidak ada yang rusak di sana.
func fix_label(station: String) -> String:
	var fault: Dictionary = m.fault
	if fault.active == "" or over() or FAULTS[fault.active].station != station:
		return ""
	var def: Dictionary = FAULTS[fault.active]
	return "%s (%d/%d)" % [def.steps[fault.hits], fault.hits, def.steps.size()]


func fix() -> void:
	var fault: Dictionary = m.fault
	if fault.active == "" or paused or m.view != FAULTS[fault.active].station:
		return
	var def: Dictionary = FAULTS[fault.active]
	fault.hits += 1
	effect.emit("latch" if fault.active == "lamp" else "clunk")
	if fault.hits >= def.steps.size():
		fault.active = ""
		fault.next = m.elapsed + 70000.0 + rng.randf() * 60000.0
		effect.emit("settle")
		caption.emit("Operator turret", "Perbaikan", def.done)
	changed.emit()


func blackout() -> bool:
	return playing and m.fault.active == "lamp" and not over()


# ---- Cuaca ----

func fog_at() -> int:
	return Weather.density(m.weather, Convoy.point_at(m.def, m.convoy.s) if m.convoy != null else m.def.target)


func weather_text() -> String:
	var text := "Angin dari %s, %s. Peluru terdorong ke %s ±%d m pada jarak 4 km. Bidik ke arah datangnya angin; angin bisa berubah." % [
		m.wind.from, m.wind.strength, m.wind.to, int(m.wind.drift)]
	if m.phase != "call":
		var fog := fog_at()
		text += "\nKabut di %s: %s · %s." % ["konvoi" if m.convoy != null else "sasaran", FOG_NAMES[fog], FOG_EFFECTS[fog]]
	return text


func _weather_tick(dt: float) -> void:
	var sky: Dictionary = m.weather
	if Weather.step(sky, dt / 1000.0, m.elapsed, Ballistics.random_wind, _random).has("shift"):
		m.wind = sky.wind
		m.sky_announce = true
	# Laporan cuaca menunggu radio sepi supaya tidak memotong laporan tembakan.
	var quiet: bool = m.elapsed - m.last_post > 6000.0 and m.pending == null
	var fog := fog_at()
	if m.sky_announce and quiet:
		m.sky_announce = false
		var from: String = {"utara": "N", "selatan": "S", "timur": "E", "barat": "W"}[sky.wind.from]
		post(["windShift", "wind" + from, "windStrong" if sky.wind.strength == "sedang" else "windWeak"], "Laporan cuaca")
		changed.emit()
	elif fog != m.sky_told:
		if fog == 1:
			m.sky_told = 1
		elif quiet:
			m.sky_told = fog
			post(["fogDense" if fog == 2 else "fogClear"], "Laporan cuaca")
			changed.emit()
	if fog != m.sky_shown:
		m.sky_shown = fog
		if m.view == "radio":
			changed.emit()


# ---- Kawal konvoi ----

func fog_left() -> float:
	return maxf(0.0, m.def.deadline - (0.0 if m.phase == "call" else m.elapsed - m.started_at))


func road_left() -> float:
	return Convoy.length(m.def) - m.convoy.s


func _end_escort(key: String, title := "", story := "") -> void:
	var convoy: Dictionary = m.convoy
	var def: Dictionary = m.def
	m.flights = []
	if title != "":
		m.phase = "lost"
		m.loss = {"title": title, "story": story}
	else:
		m.phase = "won"
		var win := "Keempat truk medis tiba di pos medis tanpa kehilangan satu pun." if convoy.trucks == def.trucks else "%d dari %d truk medis tiba di pos medis." % [convoy.trucks, def.trucks]
		m.outcome = {"done": "Konvoi tiba di pos medis", "win": win}
	post([key], "Laporan akhir")
	changed.emit()


func _escort_events(events: Array, shot = null, wanted = null) -> void:
	for event in events:
		if over():
			return
		match event:
			"arrive":
				_end_escort("cvWin" if m.convoy.trucks == m.def.trucks else "cvWinSome")
				return
			"lost":
				_end_escort("cvLost", "Konvoi habis", "Truk terakhir terbakar di jalan terbuka dekat gudang. Tidak ada yang sampai ke pos medis.")
				return
			"ownLost":
				_end_escort("cvLost", "Konvoi habis", "Peluru ledak dari turret sendiri menghabisi konvoi.")
				return
			"far":
				# Arah meleset dihitung terhadap titik jalan di depan konvoi, dilihat dari turret.
				var miss := Ballistics.offset(shot.impact, wanted[0], wanted[1])
				var keys: Array = ["cvFar"]
				for axis in [[miss.along, "short", "long"], [miss.cross, "left", "right"]]:
					if absf(axis[0]) >= 60.0:
						var spread: float = NERVE_SPREAD[nerve()]
						keys.append(fragment(axis[1] if axis[0] < 0.0 else axis[2], absf(axis[0]) * (1.0 - spread + rng.randf() * 2.0 * spread)))
				post(keys, "Laporan konvoi")
				continue
		if not URGENT.has(event) and m.elapsed - m.last_post < 5000.0:
			continue
		post([ESCORT_LINES[event]], "Darurat" if URGENT.has(event) else "Laporan konvoi")


func _escort_tick(dt: float) -> void:
	var convoy: Dictionary = m.convoy
	var def: Dictionary = m.def
	var landed: Array = m.flights.filter(func(f): return m.elapsed >= f.at)
	m.flights = m.flights.filter(func(f): return m.elapsed < f.at)
	for flight in landed:
		var shot: Dictionary = flight.shot
		var at := Ballistics.to_map(shot.impact)
		var spot := [at.x, at.y]
		var result := Convoy.land(convoy, def, shot.shell, spot, m.elapsed, LIGHT_SCALE[Weather.density(m.weather, spot)])
		shot.report = result.report
		var grief := _tally(shot)
		var events: Array = result.events
		if not grief.keys.is_empty():
			shot.report += grief.note
			post(grief.keys, "Darurat")
			events = events.filter(func(e): return e != "boom")
		_escort_events(events, shot, result.get("wanted"))
	# Bingkai yang lambat dipecah supaya konvoi tidak tertinggal dari jam misi.
	var rest := dt
	while rest > 0.0 and not over():
		_escort_events(Convoy.step(convoy, def, minf(rest, 250.0) / 1000.0, m.elapsed))
		rest -= 250.0
	if not over():
		var left := fog_left()
		var lit: bool = convoy.effects.any(func(e): return e.kind == "light")
		if left <= 0.0:
			_end_escort("cvLate", "Kabut terangkat", "Kabut terangkat sebelum konvoi sampai. Seluruh jalan terlihat dari bukit timur.")
		elif m.shells == 0 and m.flights.is_empty() and not lit and road_left() / def.speed.dark * 1000.0 > left:
			_end_escort("out", "Peluru habis", "Persediaan peluru habis saat konvoi masih merayap di dalam gelap.")
	if not over() and not landed.is_empty():
		changed.emit()


func convoy_status() -> String:
	var convoy: Dictionary = m.convoy
	var state := "TIBA"
	if m.phase != "won":
		state = "TERANG, melaju" if convoy.lit else "GELAP, merayap"
		if convoy.in_zone:
			state += " · tertutup asap" if convoy.covered else " · DITEMBAKI"
	return "%d dari %d truk · %s km lagi · %s\nKabut terangkat dalam %s" % [convoy.trucks, m.def.trucks, decimal(road_left() / 1000.0), state, clock_text(fog_left())]


# ---- Tembakan dan laporan ----

func heat_spread() -> float:
	return 1.0 + 0.4 * maxf(0.0, m.heat - 1.4)


func heat_text() -> String:
	var word: String = "dingin" if m.heat < 0.6 else ("hangat" if m.heat < 1.4 else ("panas" if m.heat < 2.4 else "membara"))
	return "%s · sebaran ±%d m" % [word, roundi(28.0 * heat_spread())]


func nerve() -> int:
	var base: int
	if m.convoy != null:
		base = 2 if m.convoy.in_zone and not m.convoy.covered else (0 if m.convoy.lit else 1)
	else:
		var reported: int = m.shots.filter(func(s): return s.report != "").size()
		base = int(m.def.get("nerve", 0)) + (1 if reported >= 2 else 0) + (1 if m.shells <= 1 else 0)
	# Kabut pekat menambah ketegangan, celah kabut menguranginya.
	return clampi(base + fog_at() - 1, 0, 2)


static func fragment(axis: String, meters: float) -> String:
	if meters > 900.0:
		return axis + "Far"
	var best: int = BUCKETS[0]
	for value in BUCKETS:
		if absf(value - meters) < absf(best - meters):
			best = value
	return axis + str(best)


## Regu depan hanya bisa memotret titik jatuh yang masih di dalam lembar peta.
func on_sheet(shot: Dictionary) -> bool:
	var at := Ballistics.to_map(shot.impact)
	return at.x >= 45.0 and at.x <= 675.0 and at.y >= 39.0 and at.y <= 449.0


func last_reported():
	var reported: Array = m.shots.filter(func(s): return s.report != "")
	return reported.back() if not reported.is_empty() else null


func ask_photo() -> void:
	var shot = last_reported()
	if shot == null or shot.photo or m.convoy != null or m.photos == 0 or over() or paused or not on_sheet(shot) or fog_at() == 2:
		return
	shot.photo = true
	m.photos -= 1
	post(["photoSent"], "Foto lapangan")
	changed.emit()


## Setiap Godam yang mendarat dihitung harganya.
func _tally(shot: Dictionary) -> Dictionary:
	var grief := {"keys": [], "note": ""}
	if not shell_type(shot.shell).lethal:
		return grief
	var at := Ballistics.to_map(shot.impact)
	var toll: Dictionary = m.toll
	var def: Dictionary = m.def
	for site in Data.SITES:
		var dx: float = site.at[0] - at.x
		var dy: float = site.at[1] - at.y
		var distance := sqrt(dx * dx + dy * dy) * 10.0
		if distance > site.radius:
			continue
		toll.civil += maxi(1, roundi(site.people * (1.0 - distance / site.radius)))
		if not toll.sites.has(site.name):
			toll.sites.append(site.name)
		grief.keys.append(site.clip)
		grief.note += " · korban warga di " + site.name
	var crew_key := "%s:%d" % [def.id, int(def.get("stage", 0))]
	if int(def.get("crew", 0)) > 0 and not m.crew_paid.has(crew_key):
		var dx: float = def.target[0] - at.x
		var dy: float = def.target[1] - at.y
		var reach: float = def.blast.gun if def.has("blast") else def.radius
		if sqrt(dx * dx + dy * dy) * 10.0 <= reach:
			m.crew_paid[crew_key] = true
			toll.enemy += int(def.crew)
			toll.crew_word = def.get("crewWord", "")
			toll.crew_place = def.get("crewPlace", "")
	return grief


## Pengamat menaksir dari luar: laporan dibulatkan dan meleset sesuai ketegangannya.
func report(shot: Dictionary) -> Dictionary:
	var def: Dictionary = m.def
	var miss := Ballistics.offset(shot.impact, def.target[0], def.target[1])
	var accepts: Dictionary = def.accepts
	if shell_type(shot.shell).lethal and def.friendly and miss.distance <= 350.0:
		return {"hit": false, "fail": "friendly", "keys": ["ceasefire"], "short": "Peluru tajam jatuh di dekat kawan"}
	if miss.distance <= def.radius:
		if accepts.has(shot.shell):
			return {"hit": true, "outcome": accepts[shot.shell], "keys": [pick(accepts[shot.shell].keys)], "short": "Tepat sasaran"}
		return {"hit": false, "keys": ["wrongShell"], "short": "Tepat, tetapi pelurunya salah"}

	var keys: Array = [pick(["near1", "near2"]) if miss.distance < 250.0 else ("far1" if miss.distance > 900.0 else pick(["miss1", "miss2"]))]
	var level := nerve()
	var spread: float = NERVE_SPREAD[level]
	if level > 0:
		keys.append(pick(["unsure1", "unsure2"] if level == 1 else ["panic1", "panic2"]))
	var parts: PackedStringArray = []
	var axes: Array = []
	for axis in [[miss.along, "short", "long"], [miss.cross, "left", "right"]]:
		if absf(axis[0]) >= 60.0:
			axes.append(axis)
	# Tegang: kadang hanya arah paling mencolok. Panik: kadang satu arah terbalik.
	if level == 1 and axes.size() == 2 and rng.randf() < 0.25:
		axes = [axes[0] if absf(axes[0][0]) > absf(axes[1][0]) else axes[1]]
	if level == 2 and not axes.is_empty() and rng.randf() < 0.3:
		var wrong: Array = pick(axes)
		wrong[0] = -wrong[0]
	var words := {"short": "kurang", "long": "lewat", "left": "kiri", "right": "kanan"}
	for axis in axes:
		var side: String = axis[1] if axis[0] < 0.0 else axis[2]
		var size := maxf(60.0, absf(axis[0]) * (1.0 - spread + rng.randf() * 2.0 * spread))
		var key := fragment(side, size)
		keys.append(key)
		var amount := ">900" if key.ends_with("Far") else key.substr(side.length())
		parts.append("%s %s m" % [words[side], amount])
	if not accepts.has(shot.shell):
		keys.append("wrongShell")
		parts.append("peluru salah")
	return {"hit": false, "keys": keys, "short": " · ".join(parts)}


func resolve(shot: Dictionary) -> void:
	var result := report(shot)
	var grief := _tally(shot)
	m.pending = null
	var keys: Array = grief.keys + result.keys
	shot.report = result.short + grief.note
	var stage := false
	if result.hit and int(m.def.get("stage", 0)) < int(m.def.get("stage_count", 1)) - 1:
		# Tahap selesai: perintah berikutnya masuk, peluru yang tersisa terbawa.
		m.stage_done.append(result.outcome.done)
		m.def = stage_def(m.base, int(m.def.stage) + 1)
		m.phase = "order"
		m.note = null
		keys.append(m.def.order)
		stage = true
	elif result.hit:
		m.phase = "won"
		m.outcome = result.outcome
	elif result.has("fail"):
		m.phase = "lost"
		m.failed = result.fail
	elif m.shells == 0:
		m.phase = "lost"
		keys.append("out")
	else:
		m.phase = "retry"
		# Foto dari regu depan menyusul laporan; pengamat menyebutnya sekali saja.
		keys.append("photo" if shot.n == 1 else ("last" if m.shells == 1 else pick(["again1", "again2"])))
	post(keys, "Tahap %d selesai" % m.def.stage if stage else "Laporan akhir")
	changed.emit()


# ---- Stasiun ----

func visit(view: String) -> void:
	if not playing or paused:
		return
	if m.view != view:
		cancel_pull()
	m.view = view
	if view == "radio":
		m.radio_unread = false
	effect.emit("click")
	changed.emit()


func receive() -> void:
	if m.phase != "call" or paused:
		return
	m.phase = "order"
	m.started_at = m.elapsed
	m.fault.next = m.elapsed + 45000.0 + rng.randf() * 45000.0
	m.radio_unread = false
	post([m.def.order], "Perintah misi")
	changed.emit()


func editable() -> bool:
	return (m.phase == "order" or m.phase == "retry") and not paused


func loaded() -> bool:
	return m.load.closed and m.load.shell != "" and m.load.charge > 0


func settled() -> bool:
	return not driving


func ready() -> bool:
	return m.view == "panel" and editable() and loaded() and settled()


func can_edit() -> bool:
	return editable() and lever.mode != "drag" and lever.mode != "auto"


func move_plot(bearing: float, distance: float) -> void:
	if not can_edit() or not is_finite(bearing) or not is_finite(distance):
		return
	m.plot = {"bearing": Ballistics.wrap_degrees(roundf(bearing * 2.0) / 2.0), "range": roundi(clampf(distance, 500.0, 6500.0) / 10.0) * 10}


func stamp() -> void:
	if not can_edit():
		return
	m.note = m.plot.duplicate()
	effect.emit("latch")
	changed.emit()


# ---- Tuas ----

func _set_lever(value: float) -> void:
	lever.value = value


func reset_lever() -> void:
	lever = {"mode": "idle", "value": 0.0, "time": 0.0, "from": 0.0, "moved": false, "physical": false}


func _spring_back() -> void:
	lever.mode = "return"
	lever.from = lever.value
	lever.time = 0.0


func cancel_pull() -> void:
	if lever.mode == "drag" or lever.mode == "auto":
		_spring_back()


func auto_pull() -> void:
	if not ready() or lever.mode != "idle":
		return
	lever.mode = "auto"
	lever.time = 0.0
	effect.emit("click")


func lever_press(physical: bool) -> bool:
	if not ready() or lever.mode != "idle":
		return false
	lever.mode = "drag"
	lever.moved = false
	lever.physical = physical
	effect.emit("click")
	return true


func lever_drag(value: float) -> void:
	if lever.mode != "drag":
		return
	lever.moved = true
	_set_lever(clampf(value, 0.0, 1.0))
	if value >= 1.0:
		discharge()


## Dilepas tanpa digeser pada tombol berarti tarik otomatis, selain itu pegas mengembalikan.
func lever_release() -> void:
	if lever.mode != "drag":
		return
	if not lever.moved and not lever.physical:
		reset_lever()
		auto_pull()
	else:
		_spring_back()


func discharge() -> void:
	if not ready() or (lever.mode != "drag" and lever.mode != "auto"):
		return
	_set_lever(1.0)
	lever.mode = "detent"
	lever.time = 0.0
	var shot := {"n": m.shots.size() + 1, "az": m.act.az, "el": m.act.el, "charge": m.load.charge, "shell": m.load.shell, "report": "", "photo": false}
	shot["spread"] = heat_spread()
	shot["impact"] = Ballistics.impact(shot.az, shot.el, shot.charge, m.wind, rng.randf(), rng.randf(), shot.spread)
	m.heat += 1.25 if shot.charge == 3 else 1.0
	m.shots.append(shot)
	m.shells -= 1
	# Sungsang tetap tertutup dan kosong: operator harus ke pemuat untuk mengisi lagi.
	m.load = {"tray": "", "shell": "", "charge": 0, "closed": true, "armed": false}
	if m.convoy != null:
		m.flights.append({"shot": shot, "at": m.elapsed + 4000.0 + shot.impact.range * 0.6})
	else:
		m.phase = "waiting"
		# Waktu luncur mengikuti jarak; kabut menambah lama pengamat memastikan.
		m.pending = {"shot": shot, "at": m.elapsed, "interim": false, "delay": clampf(7600.0 + shot.impact.range, 9000.0, 12500.0) + fog_at() * 1500.0}
	stop_voice.emit()
	effect.emit("latch")
	effect.emit("shot")
	shot_fired.emit()
	caption.emit("Operator turret", "Peluru meluncur" if m.convoy != null else "Menunggu",
		"%s meluncur. Konvoi terus bergerak: muat peluru berikutnya." % shot.shell if m.convoy != null else "Peluru meluncur. Kanal terbuka untuk laporan pengamat.")
	changed.emit()


func _advance_lever(dt: float) -> void:
	if lever.mode == "idle" or lever.mode == "drag":
		return
	lever.time += dt
	if lever.mode == "auto":
		var t := minf(1.0, lever.time / 540.0)
		_set_lever(t * t * (3.0 - 2.0 * t))
		if t == 1.0:
			discharge()
	elif lever.mode == "detent" and lever.time >= 220.0:
		effect.emit("return")
		_spring_back()
	elif lever.mode == "return":
		var t := minf(1.0, lever.time / 430.0)
		_set_lever(lever.from * (1.0 - t) * (1.0 - t))
		if t == 1.0:
			reset_lever()


# ---- Pemuat ----

func can_load() -> bool:
	return can_edit() and loader_anim == null


func _run_loader(kind: String) -> void:
	loader_anim = {"kind": kind, "t": 0.0, "duration": DURATIONS[kind]}
	changed.emit()


## Angkat peluru dari rak ke baki. Memilih jenis lain menukar peluru di baki.
func set_load(shell: String) -> void:
	var load: Dictionary = m.load
	if not can_load() or load.closed or load.shell != "":
		return
	load.tray = shell
	load.armed = false
	effect.emit("click")
	_run_loader("place")


func can_ram() -> bool:
	var load: Dictionary = m.load
	return can_load() and not load.closed and load.tray != "" and (not shell_type(load.tray).lethal or load.armed)


func ram() -> void:
	if can_ram():
		effect.emit("clunk")
		_run_loader("ram")


func can_arm() -> bool:
	var load: Dictionary = m.load
	return can_load() and not load.closed and load.tray != "" and shell_type(load.tray).lethal and not load.armed


func arm() -> void:
	if can_arm():
		m.load.armed = true
		effect.emit("latch")
		changed.emit()


func can_bag() -> bool:
	var load: Dictionary = m.load
	return can_load() and not load.closed and load.shell != "" and load.tray == "" and load.charge < 3


func add_bag() -> void:
	if can_bag():
		effect.emit("click")
		_run_loader("bag")


func can_unload() -> bool:
	var load: Dictionary = m.load
	return can_load() and not load.closed and (load.shell != "" or load.tray != "")


func unload() -> void:
	if can_unload():
		m.load = {"tray": "", "shell": "", "charge": 0, "closed": false, "armed": false}
		effect.emit("return")
		changed.emit()


func can_breech() -> bool:
	var load: Dictionary = m.load
	return can_load() and (load.closed or (load.shell != "" and load.charge > 0 and load.tray == ""))


func breech() -> void:
	if not can_breech():
		return
	if m.fault.active == "breech":
		effect.emit("clunk")
		caption.emit("Operator turret", "Kerusakan", FAULTS.breech.text)
		return
	effect.emit("clunk")
	_run_loader("open" if m.load.closed else "close")


func _advance_loader(dt: float) -> void:
	if loader_anim == null:
		return
	loader_anim.t += dt
	if loader_anim.t < loader_anim.duration:
		return
	var load: Dictionary = m.load
	match loader_anim.kind:
		"ram":
			# Pendorong tua kadang selip: peluru meluncur balik ke baki dan harus didorong lagi.
			var used: bool = m.rams > 0
			m.rams += 1
			if used and rng.randf() < 0.12:
				effect.emit("return")
				caption.emit("Operator turret", "Kerusakan", "Pendorong selip. Peluru meluncur balik ke baki. Dorong lagi.")
			else:
				load.shell = load.tray
				load.tray = ""
				effect.emit("ram")
		"bag":
			load.charge += 1
			effect.emit("ram")
		"close":
			load.closed = true
			effect.emit("latch")
		"open":
			load.closed = false
			effect.emit("latch")
	loader_anim = null
	changed.emit()


# ---- Engkol ----

## Mulai memutar engkol. Ketukan singkat menggeser 0,1°; ditahan, putaran makin cepat.
func start_crank(axis: String, dir: int, source: String) -> void:
	if not can_edit() or m.view != "panel":
		return
	var c: Dictionary = crank[axis]
	c.dir = dir
	c.held = 0.0
	c.source = source
	c.backlog += dir * 0.1


func stop_crank(source := "") -> void:
	for c in crank.values():
		if source == "" or c.source == source:
			c.dir = 0
			c.source = ""


## Memutar roda dengan seretan: satu putaran = DIAL_STEP derajat, dibatasi laju engkol.
func turn_dial(axis: String, revolutions: float) -> void:
	if not can_edit() or m.view != "panel":
		return
	var c: Dictionary = crank[axis]
	c.backlog = clampf(c.backlog + revolutions * DIAL_STEP[axis], -1.5, 1.5)


func _set_motor(az: bool, el: bool) -> void:
	motor = [az, el]


func _drive_turret(dt: float) -> void:
	var was := driving
	var s := dt / 1000.0
	var moved := {"az": false, "el": false}
	if not can_edit() or m.view != "panel":
		stop_crank()
		crank.az.backlog = 0.0
		crank.el.backlog = 0.0
	var before := int(floor(m.act.az / 2.0)) + int(floor(m.act.el))
	for axis in ["az", "el"]:
		var c: Dictionary = crank[axis]
		var rate: Dictionary = CRANK_RATE[axis]
		# Gigi traverse macet: engkol azimut hanya berdentang sampai rumah giginya diketuk.
		if axis == "az" and m.fault.active == "jam":
			if c.dir != 0 and c.held == 0.0:
				effect.emit("clunk")
			if c.dir != 0:
				c.held += s
			c.vel = 0.0
			c.backlog = 0.0
			continue
		if c.dir != 0:
			c.held += s
			var k := clampf((c.held - 0.25) / 1.4, 0.0, 1.0)
			c.vel = 0.0 if c.held < 0.25 else c.dir * (rate.min + (rate.max - rate.min) * k * k)
		else:
			# Massa turret masih meluncur sebentar setelah engkol dilepas.
			c.vel *= exp(-s / 0.12)
			if absf(c.vel) < 0.15:
				c.vel = 0.0
		var take := clampf(c.backlog, -rate.max * s, rate.max * s)
		c.backlog -= take
		if absf(c.backlog) < 1e-6:
			c.backlog = 0.0
		var step: float = c.vel * s + take
		if step != 0.0:
			moved[axis] = true
			if axis == "az":
				m.act.az = Ballistics.wrap_degrees(m.act.az + step)
			else:
				var el: float = m.act.el + step
				m.act.el = clampf(el, Ballistics.EL_MIN, Ballistics.EL_MAX)
				if m.act.el != el:
					c.vel = 0.0
					c.backlog = 0.0
		elif c.dir == 0:
			var snap: float = roundf(m.act[axis] * 10.0) / 10.0
			m.act[axis] = Ballistics.wrap_degrees(snap) if axis == "az" else snap
	driving = moved.az or moved.el
	if driving and before != int(floor(m.act.az / 2.0)) + int(floor(m.act.el)):
		effect.emit("tick")
	# Traverse memutar seluruh turret, jadi guncangannya lebih kuat daripada elevasi.
	drive_level = (1.0 if moved.az else 0.0) + (0.6 if moved.el else 0.0)
	_set_motor(moved.az, moved.el)
	drive_time = drive_time + dt if driving else 0.0
	# Hentakan hanya untuk putaran yang ditahan, bukan ketukan halus.
	if driving and not clunked and drive_time > 250.0:
		clunked = true
		effect.emit("clunk")
	if driving != was and not driving:
		effect.emit("settle" if clunked else "tick")
		clunked = false


# ---- Teks ----

static func decimal(value: float) -> String:
	return ("%.1f" % value).replace(".", ",")


static func degrees(value: float) -> String:
	return decimal(value) + "°"


static func bearing_text(value: float) -> String:
	return ("%05.1f" % value).replace(".", ",") + "°"


static func clock_text(ms: float) -> String:
	return "%02d:%02d" % [int(ms / 60000.0), int(ms / 1000.0) % 60]


func objective() -> String:
	if m.phase == "call":
		return "Terima panggilan pengamat"
	if m.fault.active != "" and not over():
		return "%s · perbaiki di %s" % [FAULTS[m.fault.active].title, FAULTS[m.fault.active].where]
	match m.phase:
		"waiting":
			return "Tunggu laporan pengamat"
		"won":
			return m.outcome.done
		"lost":
			return m.loss.title if m.loss != null else ("Tembakan dihentikan" if m.failed != "" else "Peluru habis")
	if m.convoy != null:
		var convoy: Dictionary = m.convoy
		var lead := "Konvoi ditembaki! Tutup dengan Tirai" if convoy.in_zone and not convoy.covered else ("Terangi jalan di depan konvoi" if convoy.lit else "Konvoi dalam gelap. Kirim Lentera ke depan")
		return "%s · %d truk · %s km lagi" % [lead, convoy.trucks, decimal(road_left() / 1000.0)]
	if m.phase == "retry":
		return "Koreksi bidikan dari laporan pengamat"
	if m.note == null:
		return "Tentukan arah dan jarak sasaran di peta"
	if not loaded():
		return "Muat peluru dan mesiu di stasiun pemuat"
	return "Bidikkan turret, lalu tarik tuas"


func system_text() -> String:
	if m.phase == "waiting":
		return "Kanal terbuka"
	if over():
		return "Misi ditutup"
	return "Pos aktif · %d peluru" % m.shells


func time_text() -> String:
	var limit := ""
	if m.base.has("limit") and m.phase != "call" and not over():
		limit = " · SISA WAKTU " + clock_text(maxf(0.0, m.base.limit - (m.elapsed - m.started_at)))
	if m.convoy != null:
		return "KABUT TERANGKAT  " + clock_text(fog_left()) + limit
	if night != null:
		return "PUKUL %s · FAJAR 05.00%s" % [night_clock(), limit]
	return "WAKTU MISI  " + clock_text(m.elapsed) + limit


func readiness_text() -> String:
	if m.phase == "call":
		return "Terima perintah lewat radio."
	if m.phase == "waiting":
		return "Tuas terkunci · Menunggu pengamat."
	if over():
		return "Misi ditutup."
	if m.fault.active == "jam":
		return "Engkol azimut macet · ketuk rumah giginya."
	if not loaded():
		return "Meriam belum dimuat · Ke stasiun pemuat."
	return "Meriam diam, tuas siap." if settled() else "Turret bergerak…"


func load_text() -> String:
	var load: Dictionary = m.load
	var chamber: String = "%s (%s) · %d kantong mesiu" % [load.shell, shell_type(load.shell).kind, load.charge] if load.shell != "" else "Kamar kosong"
	return chamber + " · sungsang " + ("tertutup" if load.closed else "terbuka")


func loader_next() -> String:
	var load: Dictionary = m.load
	if m.phase == "call":
		return "Terima perintah lewat radio dahulu."
	if m.phase == "waiting":
		return "Tunggu laporan pengamat."
	if over():
		return "Misi ditutup."
	if loader_anim != null:
		return "Bekerja…"
	if load.closed:
		return "Siap. Bidik dan tembak dari panel." if load.shell != "" else "Kamar kosong. Buka sungsang untuk mengisi."
	if load.tray != "" and shell_type(load.tray).lethal and not load.armed:
		return "Godam di baki. Cabut pen pengamannya hanya kalau kamu yakin."
	if load.tray != "":
		return "Dorong peluru di baki ke dalam kamar."
	if load.shell == "":
		return "Pilih peluru untuk diangkat ke baki."
	if load.charge == 0:
		return "Masukkan kantong mesiu sesuai isian yang dihitung."
	return "Tambah kantong bila perlu, lalu tutup sungsang."


static func smallest_charge(distance: float) -> int:
	for charge in [1, 2, 3]:
		if Ballistics.elevation_for(charge, distance) >= 0.0:
			return charge
	return 0


static func aim_hint(distance: float) -> String:
	var charge := smallest_charge(distance)
	if charge == 0:
		return "Jarak %d m di luar jangkauan meriam." % int(distance)
	return "Jarak %d m → pakai isian %d. Elevasinya di antara dua baris terang, kolom isian %d." % [int(distance), charge, charge]


## Baris tabel tembak di sekitar jarak benang: [jarak, el1, el2, el3, mengapit].
static func fire_table(distance: float) -> Array:
	var base := clampi(roundi(distance / 250.0) * 250, 1250, 5750)
	var lower := int(floor(distance / 250.0)) * 250
	var rows: Array = []
	for r in range(base - 750, base + 751, 250):
		var row: Array = [str(r)]
		for charge in [1, 2, 3]:
			var el := Ballistics.elevation_for(charge, r)
			row.append("—" if el < 0.0 else decimal(el))
		row.append(r == lower or r == lower + 250)
		rows.append(row)
	return rows


func summary_title() -> String:
	if m.phase == "lost":
		if m.loss != null:
			return m.loss.title
		return "Tembakan dihentikan" if m.failed != "" else "Peluru habis"
	return "Misi selesai, dengan harga" if m.toll.civil > 0 else "Misi selesai"


func story() -> String:
	if m.phase == "won":
		return m.outcome.win
	if m.loss != null:
		return m.loss.story
	if m.failed != "":
		return "Peluru tajam jatuh di dekat kawan. Pengamat menghentikan tembakan."
	return "Persediaan peluru habis sebelum tugas selesai."


func letter() -> String:
	var toll: Dictionary = night.toll if night != null else m.toll
	var lethal: int = night.toll.godam if night != null else lethal_shots()
	if toll.civil > 0:
		return "Dari %s: “Kami tidak tahu siapa yang menembak. Kami hanya tahu siapa yang tidak bangun pagi ini.”" % " dan ".join(PackedStringArray(toll.sites))
	if toll.enemy > 0:
		if night != null:
			return "%d prajurit musuh tidak pulang malam ini. Mereka juga punya nama." % toll.enemy
		var place: String = toll.crew_place if toll.crew_place != "" else "bukit timur"
		var who: String = toll.crew_word if toll.crew_word != "" else "awak meriam"
		return "Di %s, %d %s tidak pulang. Mereka juga punya nama." % [place, toll.enemy, who]
	if lethal > 0:
		return "Peluru ledakmu tidak mengenai siapa pun. Malam ini kamu beruntung."
	return "Tidak ada yang mati oleh turret ini malam ini."


func night_wins() -> int:
	return night.results.filter(func(r): return r.won).size()


func dawn_text() -> String:
	var wins := night_wins()
	var verdict: String
	if wins == missions.size() and night.toll.civil == 0:
		verdict = "Greyford bertahan sampai pagi, dan tidak ada warga yang membayar untuk itu."
	elif wins == missions.size():
		verdict = "Greyford bertahan sampai pagi. Harganya dibayar orang lain."
	elif wins >= 2:
		verdict = "Sebagian permintaan terjawab. Sisanya menunggu jawaban yang tidak datang."
	else:
		verdict = "Radio memanggil sepanjang malam. Turret hampir tidak menjawab."
	var end: String = "Fajar datang sebelum semua panggilan terjawab." if night.dawn else (
		"Peluru habis sebelum malam selesai." if night.results.size() < missions.size() else "Malam berakhir setelah panggilan terakhir.")
	return verdict + " " + end
