extends ColorRect
## Semua dialog versi web: panduan, berkas misi, panduan bidik, pengaturan, jeda, log, ringkasan, laporan fajar.

const Kit := preload("res://scripts/ui/kit.gd")
const Game := preload("res://scripts/game.gd")
const Data := preload("res://scripts/content.gd")
const Ballistics := preload("res://scripts/ballistics.gd")

var main
var game
var kind := ""
var frame: PanelContainer
var kicker: Label
var title: Label
var scroll: ScrollContainer
var body: VBoxContainer
var actions: HFlowContainer


func setup(owner_node) -> void:
	main = owner_node
	game = owner_node.game
	color = Color(0.03, 0.055, 0.035, 0.76)
	Kit.fill(self)
	frame = PanelContainer.new()
	frame.add_theme_stylebox_override("panel", Kit.box(Color("#20271f"), Color("#666e57"), 24, 18, 1, 3))
	add_child(frame)
	var inner := Kit.column(frame, 8)
	var top := Kit.row(inner, 8)
	# Judul sebaris dengan tombol silang supaya tombol besar tidak memakan tinggi isi.
	var heading := Kit.column(top, 2)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.alignment = BoxContainer.ALIGNMENT_CENTER
	kicker = Kit.eyebrow(heading, "", Kit.AMBER, 14)
	var close := Kit.button(top, "", main.act.bind("dismiss"), "", "cross", false)
	close.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title = Kit.label(heading, "", 30, Kit.CREAM, Kit.font("sans", 700))
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inner.add_child(scroll)
	body = Kit.column(scroll, 8)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.minimum_size_changed.connect(_fit)
	actions = Kit.flow(inner, 8)
	resized.connect(_fit)
	hide()


func _fit() -> void:
	if not visible:
		return
	var width := minf(720.0, size.x - 32.0)
	# Tinggi mengikuti isi sampai batas layar; selebihnya digulung.
	var room := size.y - 170.0 - actions.get_combined_minimum_size().y
	scroll.custom_minimum_size = Vector2(width - 48.0, clampf(body.get_combined_minimum_size().y, 0.0, maxf(160.0, room)))
	frame.custom_minimum_size = Vector2(width, 0)
	frame.reset_size()
	frame.position = ((size - frame.size) / 2.0).round()


func close() -> void:
	kind = ""
	hide()


func open(next: String) -> void:
	kind = next
	Kit.clear(body)
	Kit.clear(actions)
	scroll.scroll_vertical = 0
	var def: Dictionary = game.m.def if game.playing else game.selected
	match kind:
		"guide":
			_head("Manual operator", "Panduan bermain")
			_guide()
		"brief":
			_head("Berkas misi " + def.number, def.title)
			_brief(def)
		"aim":
			_head("Kartu bidik", "Panduan bidik")
			_aim()
		"settings":
			_head("Pos komando", "Pengaturan")
			_settings()
		"pause":
			_head("Kanal ditahan", "Misi dijeda")
			_text("Waktu misi dan audio berhenti. Posisi operator serta catatan peta tersimpan selama sesi ini.")
			_action("Lanjutkan", "dismiss", "Primary")
			for entry in [["Panduan", "guide"], ["Panduan bidik", "aim"], ["Berkas misi", "brief"], ["Mulai ulang", "restart"], ["Menu utama", "home"]]:
				_action(entry[0], entry[1])
		"restart":
			_head("Kursi operator", "Mulai ulang malam?" if game.night != null else "Mulai ulang misi?")
			_text(("Seluruh malam diulang dari misi 01. " if game.night != null else "") + "Catatan, pilihan panel, dan pesan dari percobaan ini akan dihapus.")
			_action("Mulai ulang", "start", "Primary")
			_action("Kembali", "pause")
		"log":
			_head("Pos Greyford", "Log radio")
			fill_log()
		"summary":
			_summary()
		"dawn":
			_head("Laporan fajar", "Satu malam di Greyford")
			_dawn()
	show()
	_fit()
	_fit.call_deferred()


func _head(small: String, big: String) -> void:
	kicker.text = small.to_upper()
	title.text = big


func _text(text: String) -> Label:
	return Kit.label(body, text, 19, Kit.COPY)


func _row(text: String, value: String) -> void:
	var line := Kit.row(body, 14)
	var name := Kit.label(line, text, 18, Color("#cbd0c0"))
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var right := Kit.label(line, value, 18, Color("#eff0de"), Kit.font("sans", 700))
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	Kit.rule(body)


func _legend(text: String) -> void:
	Kit.eyebrow(body, text, Color("#b9bea9"), 13)


func _action(text: String, action: String, variation := "", icon_name := "") -> void:
	var button := Kit.button(actions, text, main.act.bind(action), variation, icon_name, false)
	button.custom_minimum_size.x = 170


func _shell_help() -> void:
	_legend("Peluru")
	for name in Data.SHELLS:
		_row("%s · %s" % [name, Data.SHELLS[name].kind], Data.SHELLS[name].effect)


func _guide() -> void:
	for text in [
		"1. Dengarkan perintah di radio: sasaran dan peluru yang diminta.",
		"2. Di meja peta, seret benang dari turret ke sasaran, geser melawan angin, lalu catat.",
		"3. Di stasiun pemuat, angkat peluru ke baki, dorong ke kamar, masukkan kantong mesiu sebanyak isian, lalu tutup sungsang.",
		"4. Di panel bidik, putar engkol azimut dan elevasi dengan menahannya (ketuk untuk geser 0,1°), lalu tarik tuas setelah meriam diam. Sesudah menembak, meriam harus diisi lagi.",
		"5. Kalau meleset, pengamat menaksir selisihnya. Taksirannya makin kasar kalau ia tegang atau panik. Minta foto lapangan (hanya dua per misi) untuk titik jatuh yang pasti, lalu koreksi dan tembak lagi.",
		"6. Cuaca tidak diam. Angin bisa berubah di tengah misi, dan kabut hanyut di peta. Di kabut pekat pengamat makin tegang, foto tidak bisa diambil, dan cahaya Lentera menyempit; di celah kabut semuanya lebih mudah.",
		"7. Godam mematikan. Pen pengamannya harus dicabut dulu di stasiun pemuat, dan setiap korban (warga di lingkaran hijau peta, juga awak musuh) dicatat di laporan akhir.",
		"8. Turret ini tua. Sesekali engkol azimut macet, sungsang nyangkut, lampu padam, atau pendorong selip. Tombol stasiun yang berkedip merah menunjukkan tempat memperbaikinya dengan tangan.",
		"9. Satu malam: semua misi berurutan dengan 40 peluru untuk semuanya. Jam berjalan dari pukul 22.00 dan fajar pukul 05.00 mengakhiri malam. Misi yang gagal tidak diulang, dan korban Godam terbawa sampai laporan fajar.",
		"10. Laras panas melebarkan sebaran peluru; beri waktu mendingin. Sebagian misi punya batas waktu atau dua tahap."]:
		_text(text)
	_legend("Kendali sentuh")
	_row("Radio / Panel / Peta / Pemuat", "Bilah bawah, atau sentuh alatnya dari kursi")
	_row("Melihat sekeliling", "Geser layar di kursi operator")
	_row("Engkol azimut / elevasi", "Tahan tombol atau putar rodanya")
	_row("Tarik tuas", "Ketuk atau geser ke bawah")
	_row("Kembali ke kursi atau jeda", "Tombol kembali ponsel")
	_action("Mengerti", "dismiss", "Primary")
	_action("Panduan bidik", "aim")


func _aim() -> void:
	var noted = game.m.note if game.playing else null
	var distance: float = noted.range if noted != null else 4000.0
	var charge := Game.smallest_charge(distance)
	if charge == 0:
		charge = 2
	var el := Ballistics.elevation_for(charge, distance)
	if el < 0.0:
		el = 30.0
	var per_az := roundi(distance * PI / 180.0 / 5.0) * 5
	var per_el := maxi(5, roundi(Ballistics.CHARGE_RANGE[charge] * 2.0 * cos(el * PI / 90.0) * PI / 180.0 / 5.0) * 5)
	var mine := "Catatanmu" if noted != null else "Contoh"
	for text in [
		"1. Arah = azimut. Angka \"Arah\" dari benang peta langsung dipakai di roda azimut.%s" % (" %s: %s." % [mine, Game.bearing_text(noted.bearing)] if noted != null else ""),
		"2. Jarak menentukan isian. Isian = jumlah kantong mesiu. Isian 1 sampai 3.000 m, isian 2 sampai 4.600 m, isian 3 sampai 6.500 m. Pakai yang terkecil yang masih sampai. %s: %d m → isian %d." % [mine, int(distance), charge],
		"3. Elevasi dari tabel. Cari baris jaraknya di kolom isian itu. Kalau di antara dua baris, ambil angka di antaranya. %s: sekitar %s°." % [mine, Game.decimal(roundf(el * 2.0) / 2.0)],
		"4. Angin. Peluru terdorong searah angin. Sebelum mencatat, geser tanda silang sedikit ke arah datangnya angin.",
		"5. Koreksi. Geser bidikan berlawanan dengan laporan pengamat. Kalau ada foto, seret benang ke tanda × di peta dan bandingkan dengan sasaran. Pada jarak ini 1° azimut ≈ %d m dan 1° elevasi ≈ %d m. Jatuh ke kanan: kurangi azimut. Kependekan: naikkan elevasi." % [per_az, per_el]]:
		_text(text)
	_shell_help()
	_action("Mengerti", "dismiss", "Primary")


func _brief(def: Dictionary) -> void:
	if not game.playing:
		var list := GridContainer.new()
		list.columns = 2
		list.add_theme_constant_override("h_separation", 6)
		list.add_theme_constant_override("v_separation", 6)
		body.add_child(list)
		for mission in game.missions:
			var pick := Kit.button(list, "MISI %s · %s\n%s" % [mission.number, mission.grid, mission.title], func(): main.pick_mission(mission.id), "Choice", "")
			pick.toggle_mode = true
			pick.set_pressed_no_signal(mission == game.selected)
			pick.alignment = HORIZONTAL_ALIGNMENT_LEFT
			pick.add_theme_font_size_override("font_size", 17)
	var supply: String
	if game.night != null:
		supply = "%d peluru untuk sisa malam" % (game.m.shells if game.playing else game.night.stock)
	else:
		supply = "%d peluru" % int(def.get("shells", game.SHELLS))
	_text("Front Barat, 1944. %s Persediaan: %s." % [def.premise, supply])
	_row("Sasaran", "%s · %s" % [def.grid, def.place])
	_row("Permintaan", def.request)
	_row("Jarak pandang", "Kabut rapat")
	_row("Angin", "Dari %s · %s · bisa berubah" % [game.m.wind.from, game.m.wind.strength] if game.playing else "Diumumkan di pos, bisa berubah")
	_shell_help()
	if game.playing:
		_action("Kembali", "dismiss", "Primary")
	else:
		_action("Mulai misi " + def.number, "start", "Primary", "play")


func _settings() -> void:
	var volume := Kit.row(body, 14)
	var name := Kit.line(volume, "Volume audio", 19, Kit.COPY)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var slider := HSlider.new()
	slider.max_value = 100
	slider.value = roundf(main.audio.volume * 100.0)
	slider.custom_minimum_size = Vector2(300, Kit.TOUCH)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.focus_mode = Control.FOCUS_NONE
	slider.value_changed.connect(func(value: float): main.set_preference("volume", value / 100.0))
	volume.add_child(slider)
	for entry in [["Bisukan audio", "muted", main.audio.muted], ["Kurangi gerakan kamera", "reducedMotion", game.reduced_motion]]:
		var line := Kit.row(body, 14)
		var label := Kit.line(line, entry[0], 19, Kit.COPY)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var toggle := Kit.button(line, "Ya" if entry[2] else "Tidak", Callable(), "Choice", "", false)
		toggle.custom_minimum_size.x = 120
		toggle.toggle_mode = true
		toggle.set_pressed_no_signal(entry[2])
		toggle.toggled.connect(func(on: bool):
			toggle.text = "Ya" if on else "Tidak"
			main.set_preference(entry[1], on))
	_text("Subtitle dan transkrip radio selalu aktif.")
	_action("Lanjutkan" if game.playing else "Selesai", "dismiss", "Primary")


## Dipanggil juga saat pesan baru masuk selagi log terbuka.
func fill_log() -> void:
	Kit.clear(body)
	for item in game.m.log:
		Kit.eyebrow(body, "%s · %s" % [Game.clock_text(item.time), item.label], Color("#d2ad6b"), 13)
		_text(item.text)
		Kit.rule(body)


func _price(civil: int, enemy: int, lethal: int, letter: String) -> void:
	var card := Kit.card(body, Kit.box(Color("#2b3026"), Kit.RED if civil > 0 else Color("#777759"), 14, 10), 4)
	Kit.eyebrow(card, "Harga malam ini", Color("#f1a58c") if civil > 0 else Color("#dfbd79"), 13)
	for entry in [["Warga tewas", civil], ["Awak musuh tewas", enemy], ["Godam ditembakkan", lethal]]:
		var line := Kit.row(card, 14)
		var name := Kit.line(line, entry[0], 18, Color("#cbd0c0"))
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Kit.line(line, str(entry[1]), 18, Color("#eff0de"), Kit.font("sans", 700))
	if letter != "":
		Kit.label(card, letter, 18, Color("#d9dccb"))


func _summary() -> void:
	var m: Dictionary = game.m
	_head("Laporan akhir", game.summary_title())
	_text(game.story())
	var night = game.night
	var toll: Dictionary = night.toll if night != null else m.toll
	var lethal: int = night.toll.godam if night != null else game.lethal_shots()
	_price(toll.civil, toll.enemy, lethal, game.letter())
	_row("Misi", "%s · %s" % [m.def.number, m.def.title])
	if m.convoy != null:
		_row("Truk selamat", "%d dari %d" % [m.convoy.trucks if m.phase == "won" else 0, m.def.trucks])
	_row("Peluru dipakai", "%d dari %d" % [m.shots.size(), m.stock0])
	if night != null:
		_row("Sisa peluru malam ini", str(night.stock))
		_row("Jam", game.night_clock())
	if not m.shots.is_empty():
		var last: Dictionary = m.shots.back()
		_row("Tembakan terakhir", "%s · %s · %s · isian %d" % [last.shell, Game.bearing_text(last.az), Game.degrees(last.el), last.charge])
	_row("Waktu aktif", Game.clock_text(m.elapsed))
	_legend("Pesan terakhir pengamat")
	_text("“%s”" % m.log.back().text)
	if night != null:
		if game.next_call() != null:
			_action("Panggilan berikutnya", "next", "Primary")
		else:
			_action("Laporan fajar", "dawn", "Primary")
		_action("Akhiri malam", "home")
		return
	var onward: bool = m.phase == "won" and game.next_mission() != null
	if onward:
		_action("Misi berikutnya", "next", "Primary")
	_action("Menu utama", "home", "" if onward else "Primary")
	_action("Main lagi", "start")


func _dawn() -> void:
	var night: Dictionary = game.night
	_text(game.dawn_text())
	for mission in game.missions:
		var result = null
		for entry in night.results:
			if entry.id == mission.id:
				result = entry
		var text := "Tidak terjawab"
		if result != null:
			text = "%s · %d peluru" % ["Selesai" if result.won else "Gagal", result.used]
			if result.trucks != null:
				text += " · %d truk tiba" % result.trucks
		_row("Misi %s · %s" % [mission.number, mission.title], text)
	_price(night.toll.civil, night.toll.enemy, night.toll.godam, "")
	_row("Misi selesai", "%d dari %d" % [game.night_wins(), game.missions.size()])
	_row("Peluru tersisa", "%d dari %d" % [night.stock, game.NIGHT.stock])
	_row("Jam", game.night_clock())
	_action("Ulangi malam", "night", "Primary")
	_action("Menu utama", "home")
