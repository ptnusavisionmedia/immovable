extends Node3D
## Mesin turret yang mengikuti keadaan game, lampu yang berkedip, dan dentuman jauh.
## Hanya ada di versi Godot; ruang dasarnya tetap turret.scn dari versi web.

signal sound(name: String, volume_db: float, pitch: float)
signal jolt(strength: float)

const Builder := preload("res://scripts/room_builder.gd")
const Kit := preload("res://scripts/ui/kit.gd")

const STEEL := Color("#666a57")
const DARK := Color("#2a2f27")
const PLATE := Color("#4a5042")
const EDGE := Color("#7d7c66")
const BRASS := Color("#a08a52")
const RED := Color("#8e3a2a")
const IVORY := Color("#c9c1a0")
const RUBBER := Color("#1f231d")
const YELLOW := Color("#9c8a3c")

# Posisi lampu yang berkedip; urutannya sama dengan `flick` dan `flick_e` di shader.
const LAMP_AT: Array[Vector3] = [Vector3(-2.6, 3.27, -2.05), Vector3(2.6, 3.12, -1.9), Vector3(3.05, 1.86, -0.55),
	Vector3(-1.8, 2.28, 1.62), Vector3(0.25, 2.35, 0.85)]
const BULB_HANG := Vector3(-3.35, 4.45, -0.9)
const BULB_DROP := 0.95
const ALARM_AT := Vector3(0.95, 3.74, -2.35)
const ELEVATION_MAX := 45.0
# Nama lampu indikator di panel daya dan tulisan pelatnya.
const LAMP_NAMES := [["radio", "RDO"], ["az", "AZ"], ["el", "EL"], ["sungsang", "SNG"], ["siap", "SIAP"], ["gangguan", "GGN"]]

var calm := false                  # "Kurangi gerak": tanpa kedip, ayunan, dan guncangan
var materials: Array[ShaderMaterial] = []
var random := RandomNumberGenerator.new()

var gear_big: MeshInstance3D
var gear_small: MeshInstance3D
var ring_gear: MeshInstance3D
var flywheel: MeshInstance3D
var fan: MeshInstance3D
var rods: Array[MeshInstance3D] = []
var rod_home: Array[Vector3] = []
var rod_way: Array[Vector3] = []
var collar: MeshInstance3D
var trolley: Node3D
var chain_low: Node3D
var chains: Array[MeshInstance3D] = []
var bulb: Node3D
var needles: Array[Node3D] = []
var hands: Array[Node3D] = []
var lamps := {}                    # nama -> material lampu indikator
var labels: Array = []             # [Label3D, indeks lampu terdekat]
var dust_fall: CPUParticles3D
var steam: CPUParticles3D
var sparks: CPUParticles3D

var time := 0.0
var power: Array[float] = [1.0, 1.0, 1.0, 1.0, 1.0, 1.0]     # lima lampu + bohlam gantung
var dips: Array = []               # per lampu: deretan [lama, terang] yang sedang jalan
var waits: Array[float] = []
var swing := 0.05
var spin := 0.0
var fan_spin := 0.0
var next_rumble := 30.0
var next_creak := 14.0
var next_steam := 9.0
var next_spark := 0.0

# Keadaan yang disalin dari game tiap frame.
var az := 0.0
var el := 0.0
var motor := [false, false]
var loader = null                  # {kind, t, duration}
var fault := ""
var dark := false
var heat := 0.0
var radio := false
var closed := false
var ready_to_fire := false
var seconds := 0.0
var recoil := 0.0


func setup(opaque: ShaderMaterial, see_through: ShaderMaterial) -> void:
	materials = [opaque, see_through]
	random.randomize()
	_param("grime", _grime())
	for i in power.size():
		dips.append([])
		waits.append(random.randf_range(1.5, 9.0))
	_build_fixed()
	_build_moving()
	_build_effects()
	_light()


## Saat ruangan dibekukan (jeda, layar awal) partikel disembunyikan: partikel yang
## tetap terlihat meminta layar digambar ulang terus, jadi ponselnya tidak diam.
func _notification(what: int) -> void:
	if what == NOTIFICATION_DISABLED or what == NOTIFICATION_ENABLED:
		for child in get_children():
			if child is CPUParticles3D:
				child.visible = what == NOTIFICATION_ENABLED


# ---- Bentuk ----

func _part(builder: Builder, at := Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = builder.mesh(materials[0])
	node.position = at
	(parent if parent != null else self).add_child(node)
	return node


func _build_fixed() -> void:
	var b := Builder.new()
	_walls(b)
	_hatch(b)
	_drive(b)
	_hydraulics(b)
	_switchboard(b)
	_under_bench(b)
	_hoist_and_tubes(b)
	_floor_and_ceiling(b)
	_part(b)


## Pelat nama: pelat gelap bersekrup dengan tulisan cetak.
func _sign(b: Builder, text: String, at: Vector3, turn := 0.0, scale_by := 1.0, lamp := 0) -> void:
	var basis := Basis(Vector3.UP, turn)
	var wide := (text.length() * 0.068 + 0.12) * scale_by
	b.box(at, Vector3(wide, 0.17 * scale_by, 0.025), Color("#23271f"), basis)
	for side in [-1.0, 1.0]:
		b.rivet(at + basis * Vector3(side * (wide / 2 - 0.035), 0, 0.013), basis.z, 0.015)
	var label := Label3D.new()
	label.text = text
	label.font = Kit.font("display", 700)
	label.font_size = 56
	label.pixel_size = 0.0021 * scale_by
	label.outline_size = 0
	label.modulate = Color("#cfc7a4")
	label.double_sided = false
	label.position = at + basis * Vector3(0, 0, 0.016)
	label.rotation.y = turn
	add_child(label)
	labels.append([label, lamp])


func _walls(b: Builder) -> void:
	# Pelat tambalan berpaku keling dan pita peringatan di kedua dinding samping.
	for side in [-1.0, 1.0]:
		var face: float = 5.53 * side
		var out := Vector3(-side, 0, 0)
		for patch in [[-3.1, 3.9, 0.9, 0.7], [-1.2, 0.95, 1.0, 0.85], [0.35, 2.3, 0.8, 1.25], [-2.45, 2.95, 0.75, 0.55]]:
			var at := Vector3(face - side * 0.03, patch[1], patch[0])
			b.box(at, Vector3(0.05, patch[3], patch[2]), PLATE)
			for dz in [-1.0, -0.33, 0.33, 1.0]:
				for dy in [-1.0, 1.0]:
					b.rivet(at + Vector3(-side * 0.03, dy * (patch[3] / 2 - 0.07), dz * (patch[2] / 2 - 0.07)), out, 0.028)
		for i in 26:
			var z := -3.9 + i * 0.19
			b.box(Vector3(face - side * 0.05, 0.4, z), Vector3(0.02, 0.2, 0.11),
				YELLOW if i % 2 == 0 else DARK, Basis(Vector3.RIGHT, 0.6))
		# Saluran kabel tebal di sudut atas dengan klem.
		for k in 3:
			var x: float = face - side * (0.14 + k * 0.11)
			b.pipe(Vector3(x, 4.34 - k * 0.07, -3.9), Vector3(x, 4.34 - k * 0.07, 1.2), 0.035 + 0.008 * k, RUBBER, 6)
		for i in 7:
			b.box(Vector3(face - side * 0.24, 4.28, -3.5 + i * 0.75), Vector3(0.38, 0.05, 0.07), STEEL)
	# Baris paku keling besar di balok belakang.
	for i in 40:
		b.rivet(Vector3(-5.2 + i * 0.267, 3.73, -3.93), Vector3.BACK, 0.03)
	_sign(b, "AWAS REKOIL", Vector3(-0.33, 1.5, -2.55), 0.0, 1.0, 0)
	_sign(b, "DILARANG MEROKOK", Vector3(5.4, 0.92, -0.5), -PI / 2, 0.78, 1)


## Pintu sekat di dinding kanan: rangka, engsel, baut pengunci, dan roda putar.
func _hatch(b: Builder) -> void:
	var z := 0.75
	b.box(Vector3(5.45, 1.02, z), Vector3(0.14, 2.4, 1.3), DARK)
	b.box(Vector3(5.36, 1.02, z), Vector3(0.08, 2.1, 1.02), PLATE)
	for y in [0.06, 0.5, 1.0, 1.5, 1.98]:
		for dz in [-0.58, 0.58]:
			b.rivet(Vector3(5.38, y, z + dz), Vector3.LEFT, 0.045)
	for y in [0.35, 1.7]:
		b.pipe(Vector3(5.3, y - 0.16, z + 0.55), Vector3(5.3, y + 0.16, z + 0.55), 0.06, EDGE, 8)
		b.box(Vector3(5.31, y, z + 0.28), Vector3(0.03, 0.1, 0.5), STEEL)
	for y in [0.2, 1.88]:
		b.pipe(Vector3(5.29, y, z - 0.2), Vector3(5.29, y, z - 0.62), 0.035, STEEL, 8)
	var hub := Vector3(5.22, 1.12, z)
	b.pipe(Vector3(5.34, 1.12, z), hub, 0.07, BRASS, 10)
	b.ring(hub, Vector3.LEFT, 0.3, 0.033, RED, 18)
	for i in 5:
		var a := i * TAU / 5 + 0.3
		b.pipe(hub, hub + Vector3(0, sin(a), cos(a)) * 0.29, 0.02, RED, 6)
	_sign(b, "PINTU KEDAP", Vector3(5.3, 2.36, z), -PI / 2, 1.1, 1)


## Penggerak putar di dinding belakang, di antara kisi udara dan rumah roda tangan.
func _drive(b: Builder) -> void:
	b.box(Vector3(-1.93, 2.38, -3.9), Vector3(1.22, 1.9, 0.07), DARK)
	for x in [-2.47, -1.39]:
		for y in [1.52, 2.38, 3.24]:
			b.rivet(Vector3(x, y, -3.86), Vector3.BACK)
	b.pipe(Vector3(-1.47, 1.95, -3.86), Vector3(-1.2, 1.95, -3.2), 0.06, STEEL)
	_sign(b, "PENGGERAK PUTAR", Vector3(-1.93, 3.45, -3.55), 0.0, 1.0, 0)


## Peredam rekoil, dongkrak elevasi, pengukur tekanan, jam, dan lampu alarm.
func _hydraulics(b: Builder) -> void:
	for side in [-1.0, 1.0]:
		var top := Vector3(side * 2.15, 4.55, -2.2)
		var bottom := Vector3(side * 2.15, 3.72, -3.6)
		var way := (bottom - top).normalized()
		b.pipe(top, top + way * 0.95, 0.15, PLATE, 12)
		for t in [0.04, 0.5, 0.92]:
			b.pipe(top + way * t, top + way * (t + 0.05), 0.175, EDGE, 12)
		b.box(top + Vector3(0, 0.06, 0), Vector3(0.4, 0.12, 0.34), DARK)
		b.box(bottom + Vector3(0, -0.02, -0.08), Vector3(0.36, 0.2, 0.22), DARK)
		b.run([top + Vector3(side * 0.16, -0.05, 0), top + Vector3(side * 0.42, -0.5, -0.35),
			Vector3(side * 2.45, 3.9, -3.5), Vector3(side * 2.3, 3.55, -3.85)], 0.028, RUBBER)
	_sign(b, "PEREDAM REKOIL", Vector3(-2.15, 4.02, -2.62), 0.0, 0.95, 0)

	# Dongkrak ulir elevasi di sudut kanan belakang.
	b.pipe(Vector3(4.86, 0.55, -3.45), Vector3(4.86, 3.55, -3.45), 0.065, STEEL, 10)
	for i in 24:
		var y := 0.66 + i * 0.12
		b.pipe(Vector3(4.86, y, -3.45), Vector3(4.86, y + 0.035, -3.45), 0.087, DARK, 8)
	for y in [0.45, 3.65]:
		b.box(Vector3(4.86, y, -3.6), Vector3(0.46, 0.2, 0.45), PLATE)
	for i in 30:
		b.box(Vector3(5.17, 0.75 + i * 0.094, -3.55), Vector3(0.09, 0.05, 0.14), EDGE)
	b.box(Vector3(5.24, 2.12, -3.55), Vector3(0.07, 2.95, 0.18), STEEL)
	_sign(b, "ELEVASI", Vector3(5.02, 3.92, -3.34), 0.0, 1.05, 1)

	# Dua pengukur tekanan dan jam misi di atas rumah kanan.
	for x in [2.98, 3.46, 3.98]:
		var at := Vector3(x, 3.53, -2.62)
		b.pipe(at + Vector3(0, 0, -0.2), at, 0.215, DARK, 16)
		b.pipe(at, at + Vector3(0, 0, 0.012), 0.18, IVORY if x < 4.0 else Color("#b8b498"), 16)
		b.ring(at + Vector3(0, 0, 0.015), Vector3.BACK, 0.195, 0.022, BRASS)
		for i in 9 if x < 4.0 else 12:
			var a := deg_to_rad(225.0 - i * 33.75) if x < 4.0 else i * TAU / 12
			b.box(at + Vector3(cos(a), sin(a), 0) * 0.14 + Vector3(0, 0, 0.016), Vector3(0.042, 0.012, 0.004), DARK, Basis(Vector3.BACK, a))
	_sign(b, "TEKANAN", Vector3(3.22, 3.86, -2.6), 0.0, 1.0, 1)
	_sign(b, "JAM MISI", Vector3(3.98, 3.86, -2.6), 0.0, 1.0, 1)

	b.box(ALARM_AT + Vector3(0, -0.13, -0.42), Vector3(0.34, 0.08, 0.34), DARK)
	b.pipe(ALARM_AT + Vector3(0, -0.1, -0.42), ALARM_AT + Vector3(0, -0.06, -0.42), 0.14, BRASS, 12)


## Panel daya di dinding kanan: pengukur, lampu indikator, sakelar pisau, sekering.
func _switchboard(b: Builder) -> void:
	b.box(Vector3(5.42, 1.85, -1.9), Vector3(0.22, 2.36, 1.74), PLATE)
	for dz in [-0.9, 0.9]:
		b.box(Vector3(5.3, 1.85, -1.9 + dz), Vector3(0.08, 2.44, 0.08), EDGE)
	for y in [0.64, 3.06]:
		b.box(Vector3(5.3, y, -1.9), Vector3(0.08, 0.08, 1.88), EDGE)
	for z in [-2.45, -1.9, -1.35]:
		var at := Vector3(5.3, 2.66, z)
		b.pipe(at, at + Vector3(-0.012, 0, 0), 0.19, IVORY, 16)
		b.ring(at + Vector3(-0.016, 0, 0), Vector3.LEFT, 0.205, 0.022, BRASS)
		for i in 7:
			var a := deg_to_rad(210.0 - i * 40.0)
			b.box(at + Vector3(-0.016, sin(a) * 0.145, cos(a) * 0.145), Vector3(0.004, 0.04, 0.012), DARK, Basis(Vector3.RIGHT, a - PI / 2))
	for i in 6:
		var z := -2.56 + i * 0.264
		b.pipe(Vector3(5.31, 2.16, z), Vector3(5.27, 2.16, z), 0.085, BRASS, 10)
	for i in 4:
		var z := -2.46 + i * 0.37
		var up := i % 3 != 1
		for y in [1.5, 1.78]:
			b.box(Vector3(5.28, y, z), Vector3(0.07, 0.06, 0.11), BRASS)
		var tip := Vector3(5.12, 1.86, z) if up else Vector3(4.98, 1.56, z)
		b.pipe(Vector3(5.25, 1.5, z), tip, 0.022, EDGE, 6)
		b.pipe(tip, tip + Vector3(-0.09, 0.05 if up else -0.01, 0), 0.04, RUBBER, 8)
	for i in 6:
		var z := -2.54 + i * 0.256
		b.pipe(Vector3(5.28, 0.92, z), Vector3(5.28, 1.24, z), 0.048, IVORY, 8)
		for y in [0.9, 1.24]:
			b.pipe(Vector3(5.28, y, z), Vector3(5.28, y + 0.05, z), 0.056, BRASS, 8)
	for k in 4:
		var z := -2.5 + k * 0.4
		b.run([Vector3(5.38, 3.06, z), Vector3(5.34, 3.6 + k * 0.08, z + 0.1), Vector3(5.2, 4.3, z - 0.15 * k)], 0.04, RUBBER)
	_sign(b, "DAYA UTAMA", Vector3(5.24, 3.22, -1.9), -PI / 2, 1.3, 1)
	for i in LAMP_NAMES.size():
		_sign(b, LAMP_NAMES[i][1], Vector3(5.28, 1.99, -2.56 + i * 0.264), -PI / 2, 0.52, 1)

	# Saluran ventilasi di atasnya; baling-balingnya bagian bergerak.
	var hub := Vector3(5.44, 3.34, -0.42)
	b.pipe(hub + Vector3(0.1, 0, 0), hub + Vector3(-0.02, 0, 0), 0.56, Color("#14170f"), 24)
	b.ring(hub + Vector3(-0.1, 0, 0), Vector3.LEFT, 0.56, 0.055, STEEL, 24)
	for i in 8:
		var a := i * TAU / 8 + 0.2
		b.rivet(hub + Vector3(-0.14, sin(a) * 0.56, cos(a) * 0.56), Vector3.LEFT)
	for y in [-0.28, 0.0, 0.28]:
		b.box(hub + Vector3(-0.17, y, 0), Vector3(0.03, 0.028, 1.02 - absf(y)), DARK)
	_sign(b, "VENTILASI", Vector3(5.34, 2.62, -0.42), -PI / 2, 1.05, 1)


## Kompresor, katup, dan kotak sekering di kolong meja.
func _under_bench(b: Builder) -> void:
	b.pipe(Vector3(-0.85, 0.2, -0.05), Vector3(0.42, 0.2, -0.05), 0.2, PLATE, 14)
	for x in [-0.82, -0.25, 0.36]:
		b.pipe(Vector3(x, 0.2, -0.05), Vector3(x + 0.05, 0.2, -0.05), 0.215, EDGE, 14)
	b.box(Vector3(0.66, 0.13, 0.0), Vector3(0.34, 0.36, 0.34), DARK)
	for i in 6:
		b.box(Vector3(0.66, 0.33 + i * 0.026, 0.0), Vector3(0.3 - i * 0.012, 0.014, 0.3), EDGE)
	b.run([Vector3(0.66, 0.46, 0.0), Vector3(0.3, 0.5, 0.1), Vector3(-0.5, 0.46, 0.12), Vector3(-1.05, 0.3, 0.3),
		Vector3(-1.05, -0.04, 0.3)], 0.035, BRASS, 8)
	b.run([Vector3(-3.2, 0.06, 0.55), Vector3(-1.4, 0.06, 0.55), Vector3(-1.4, 0.28, 0.55), Vector3(1.75, 0.28, 0.55),
		Vector3(1.75, 0.06, 0.55), Vector3(3.2, 0.06, 0.55)], 0.05, STEEL, 8)
	for x in [-0.95, 1.85]:
		var at := Vector3(x, 0.3, 0.68)
		b.pipe(at + Vector3(0, 0, -0.14), at, 0.035, BRASS, 8)
		b.ring(at, Vector3.BACK, 0.13, 0.02, RED, 14)
		for i in 3:
			var way := Vector3(cos(i * TAU / 3), sin(i * TAU / 3), 0) * 0.12
			b.pipe(at, at + way, 0.012, RED, 5)
	_sign(b, "KOMPRESOR", Vector3(-0.2, 0.19, 0.63), 0.0, 0.95, 4)
	# Kotak sekering di bawah radio (gangguan "lampu padam").
	b.box(Vector3(-2.27, 0.27, 0.42), Vector3(0.82, 0.48, 0.2), PLATE)
	b.box(Vector3(-2.27, 0.27, 0.525), Vector3(0.72, 0.38, 0.01), Color("#20241c"))
	for i in 4:
		var x := -2.52 + i * 0.168
		b.pipe(Vector3(x, 0.14, 0.545), Vector3(x, 0.34, 0.545), 0.032, IVORY, 8)
		for y in [0.13, 0.34]:
			b.pipe(Vector3(x, y, 0.545), Vector3(x, y + 0.035, 0.545), 0.038, BRASS, 8)
	b.run([Vector3(-2.66, 0.4, 0.42), Vector3(-2.9, 0.5, 0.35), Vector3(-3.0, 0.75, 0.0)], 0.03, RUBBER)
	_sign(b, "SEKERING", Vector3(-2.27, 0.07, 0.535), 0.0, 0.65, 3)


func _hoist_and_tubes(b: Builder) -> void:
	# Rel kerek amunisi di sepanjang dinding kiri.
	b.box(Vector3(-5.05, 3.72, -1.2), Vector3(0.12, 0.16, 4.3), STEEL)
	b.box(Vector3(-5.05, 3.63, -1.2), Vector3(0.24, 0.04, 4.3), EDGE)
	for z in [-3.1, -1.9, -0.7, 0.5]:
		b.box(Vector3(-5.3, 3.74, z), Vector3(0.45, 0.09, 0.09), DARK)
		b.pipe(Vector3(-5.5, 3.3, z), Vector3(-5.1, 3.72, z), 0.03, STEEL, 6)
	_sign(b, "KEREK AMUNISI", Vector3(-5.38, 3.1, -1.55), PI / 2, 1.2, 0)
	# Corong perintah: pipa suara dari atap dengan mulut kuningan.
	b.run([Vector3(-5.3, 4.6, -2.75), Vector3(-5.3, 2.55, -2.75), Vector3(-5.05, 2.3, -2.62), Vector3(-4.95, 2.3, -2.45)], 0.06, BRASS, 10)
	b.pipe(Vector3(-4.95, 2.3, -2.45), Vector3(-4.86, 2.3, -2.27), 0.065, BRASS, 14, 0.16)
	for y in [2.9, 3.6, 4.3]:
		b.box(Vector3(-5.42, y, -2.75), Vector3(0.24, 0.05, 0.09), DARK)


func _floor_and_ceiling(b: Builder) -> void:
	# Kisi baja di depan meja.
	for i in 34:
		b.box(Vector3(-3.3 + i * 0.2, -0.035, 1.75), Vector3(0.085, 0.03, 1.15), STEEL if i % 5 else EDGE)
	for z in [1.14, 2.36]:
		b.box(Vector3(0, -0.02, z), Vector3(6.9, 0.05, 0.08), DARK)
	# Bantalan rol di bawah cincin gigi.
	for i in 14:
		var a := PI + i * PI / 13.0
		var at := Vector3(cos(a) * 3.22, 4.42, -0.2 + sin(a) * 3.22)
		b.box(at + Vector3(0, 0.07, 0), Vector3(0.22, 0.16, 0.22), DARK, Basis(Vector3.UP, -a))
		b.pipe(at + Vector3(0, -0.01, -0.08), at + Vector3(0, -0.01, 0.08), 0.06, EDGE, 8)


func _build_moving() -> void:
	var b := Builder.new()
	b.gear(0.55, 22, 0.13, STEEL, DARK)
	gear_big = _part(b, Vector3(-2.02, 2.62, -3.76))
	b = Builder.new()
	b.gear(0.3, 12, 0.13, BRASS, DARK)
	gear_small = _part(b, Vector3(-1.47, 1.95, -3.76))

	# Cincin gigi putar turret, mengelilingi operator di atas kepala.
	b = Builder.new()
	for i in 60:
		var a := i * TAU / 60
		var turn := Basis(Vector3.UP, -a)
		b.box(turn * Vector3(3.22, 0, 0), Vector3(0.2, 0.11, 0.345), STEEL if i % 6 else BRASS, turn)
		for k in [0.0, 0.5]:
			var tooth := Basis(Vector3.UP, -a - k * TAU / 60)
			b.box(tooth * Vector3(3.07, 0, 0), Vector3(0.13, 0.085, 0.085), EDGE, tooth)
		if i % 3 == 0:
			b.rivet(turn * Vector3(3.22, -0.06, 0), Vector3.DOWN, 0.045)
	ring_gear = _part(b, Vector3(0, 4.33, -0.2))

	# Batang peredam.
	for side in [-1.0, 1.0]:
		var top := Vector3(side * 2.15, 4.55, -2.2)
		var bottom := Vector3(side * 2.15, 3.72, -3.6)
		var way := (bottom - top).normalized()
		b = Builder.new()
		b.pipe(Vector3.ZERO, way * 0.85, 0.075, Color("#b9b7a4"), 10)
		b.pipe(way * 0.72, way * 0.86, 0.11, BRASS, 10)
		var home := top + way * (top.distance_to(bottom) - 0.85)
		rods.append(_part(b, home))
		rod_home.append(home)
		rod_way.append(way)

	b = Builder.new()
	b.box(Vector3.ZERO, Vector3(0.36, 0.24, 0.3), BRASS)
	b.box(Vector3(0.24, 0, -0.08), Vector3(0.2, 0.09, 0.09), STEEL)
	b.box(Vector3(-0.2, 0, 0.05), Vector3(0.1, 0.05, 0.05), RED)
	collar = _part(b, Vector3(4.86, 1.0, -3.45))

	b = Builder.new()
	for i in 6:
		var turn := Basis(Vector3.BACK, i * TAU / 6)
		b.box(turn * Vector3(0.27, 0, 0), Vector3(0.4, 0.16, 0.012), EDGE, turn * Basis(Vector3.RIGHT, 0.45))
	b.pipe(Vector3(0, 0, -0.05), Vector3(0, 0, 0.09), 0.11, BRASS, 10)
	fan = _part(b, Vector3(5.34, 3.34, -0.42))
	fan.rotation.y = -PI / 2

	b = Builder.new()
	b.ring(Vector3.ZERO, Vector3.BACK, 0.23, 0.035, EDGE, 18)
	for i in 4:
		var turn := Basis(Vector3.BACK, i * TAU / 4)
		b.box(turn * Vector3(0.11, 0, 0), Vector3(0.22, 0.045, 0.035), STEEL, turn)
	b.pipe(Vector3(0, 0, -0.14), Vector3(0, 0, 0.06), 0.05, BRASS, 8)
	b.box(Vector3(0.16, 0.0, 0.035), Vector3(0.07, 0.07, 0.03), RED)
	flywheel = _part(b, Vector3(0.66, 0.2, 0.22))

	# Kerek: troli, rantai, dan jepit yang membawa peluru.
	trolley = Node3D.new()
	trolley.position = Vector3(-5.05, 3.55, -0.4)
	add_child(trolley)
	b = Builder.new()
	b.box(Vector3.ZERO, Vector3(0.34, 0.14, 0.34), PLATE)
	for dz in [-0.13, 0.13]:
		b.pipe(Vector3(-0.2, 0.08, dz), Vector3(0.2, 0.08, dz), 0.055, EDGE, 8)
	_part(b, Vector3.ZERO, trolley)
	chain_low = Node3D.new()
	trolley.add_child(chain_low)
	b = Builder.new()
	_chain(b, Vector3.ZERO, 0.62)
	b.box(Vector3(0, -0.68, 0), Vector3(0.08, 0.1, 0.34), DARK)
	for dz in [-0.16, 0.16]:
		b.pipe(Vector3(0, -0.68, dz), Vector3(0, -0.92, dz * 1.05), 0.025, STEEL, 6)
	b.pipe(Vector3(0, -0.9, -0.26), Vector3(0, -0.9, 0.14), 0.12, Color("#5a5f4a"), 12)
	b.pipe(Vector3(0, -0.9, -0.06), Vector3(0, -0.9, 0.04), 0.126, Color("#d9a441"), 12)
	b.pipe(Vector3(0, -0.9, 0.14), Vector3(0, -0.9, 0.34), 0.12, Color("#5a5f4a"), 12, 0.03)
	_part(b, Vector3.ZERO, chain_low)

	for at in [Vector3(-4.35, 4.6, -0.15), Vector3(4.3, 4.6, -2.75), Vector3(-1.55, 4.6, -3.1)]:
		b = Builder.new()
		var long: float = 1.5 if at.z > -1.0 else 0.95
		_chain(b, Vector3.ZERO, long)
		b.ring(Vector3(0, -long - 0.09, 0), Vector3.BACK, 0.08, 0.022, STEEL, 10)
		chains.append(_part(b, at))

	# Bohlam gantung telanjang.
	bulb = Node3D.new()
	bulb.position = BULB_HANG
	add_child(bulb)
	b = Builder.new()
	b.pipe(Vector3.ZERO, Vector3(0, -BULB_DROP + 0.16, 0), 0.012, RUBBER, 5)
	b.pipe(Vector3(0, -BULB_DROP + 0.18, 0), Vector3(0, -BULB_DROP + 0.06, 0), 0.05, DARK, 8)
	b.ring(Vector3(0, -BULB_DROP - 0.04, 0), Vector3.UP, 0.1, 0.007, DARK, 10)
	for i in 4:
		var way := Vector3(cos(i * TAU / 4), 0, sin(i * TAU / 4)) * 0.1
		b.run([Vector3(0, -BULB_DROP + 0.1, 0), way + Vector3(0, -BULB_DROP - 0.04, 0), Vector3(0, -BULB_DROP - 0.16, 0)], 0.006, DARK, 4)
	_part(b, Vector3.ZERO, bulb)
	_lamp(bulb, "bohlam", Vector3(0, -BULB_DROP - 0.02, 0), 0.065)

	# Jarum pengukur: dua tekanan (dinding belakang), tiga di panel daya.
	for x in [2.98, 3.46]:
		needles.append(_needle(Vector3(x, 3.53, -2.585), 0.0, 0.15, RED))
	for z in [-2.45, -1.9, -1.35]:
		needles.append(_needle(Vector3(5.276, 2.66, z), -PI / 2, 0.16, RED))
	for long in [0.15, 0.11]:
		hands.append(_needle(Vector3(3.98, 3.53, -2.585 + long * 0.05), 0.0, long, DARK))

	for i in LAMP_NAMES.size():
		_lamp(self, LAMP_NAMES[i][0], Vector3(5.255, 2.16, -2.56 + i * 0.264), 0.055)
	_lamp(self, "sekering", Vector3(-1.98, 0.27, 0.55), 0.04)
	_lamp(self, "alarm", ALARM_AT + Vector3(0, 0, -0.42), 0.11)


func _chain(b: Builder, from: Vector3, long: float) -> void:
	var count := int(long / 0.075)
	for i in count:
		var at := from + Vector3(0, -0.04 - i * 0.075, 0)
		var turn := Basis(Vector3.UP, (PI / 2 if i % 2 else 0.0) + 0.4)
		for side in [-1.0, 1.0]:
			b.box(at + turn * Vector3(side * 0.024, 0, 0), Vector3(0.014, 0.085, 0.016), EDGE, turn)
			b.box(at + Vector3(0, side * 0.038, 0), Vector3(0.062, 0.014, 0.016), EDGE, turn)


## Jarum pada bidang yang menghadap +Z setelah diputar `turn` pada sumbu Y.
func _needle(at: Vector3, turn: float, long: float, color: Color) -> Node3D:
	var face := Node3D.new()
	face.position = at
	face.rotation.y = turn
	add_child(face)
	var arm := Node3D.new()
	face.add_child(arm)
	var b := Builder.new()
	b.box(Vector3(0, long * 0.4, 0.004), Vector3(0.014, long, 0.008), color)
	b.pipe(Vector3(0, 0, 0), Vector3(0, 0, 0.018), 0.024, DARK, 8)
	_part(b, Vector3.ZERO, arm)
	return arm


func _lamp(parent: Node3D, key: String, at: Vector3, radius: float) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	sphere.radial_segments = 10
	sphere.rings = 5
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = DARK
	sphere.material = material
	var node := MeshInstance3D.new()
	node.mesh = sphere
	node.position = at
	parent.add_child(node)
	lamps[key] = material


# ---- Debu, uap, percikan ----

func _build_effects() -> void:
	var motes := _particles(60, 9.0, 0.014, Color(1.0, 0.9, 0.7, 0.3), false)
	motes.position = Vector3(0, 2.4, -1.2)
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(4.6, 1.7, 2.0)
	motes.gravity = Vector3(0, -0.012, 0)
	motes.initial_velocity_max = 0.05
	motes.preprocess = 9.0

	dust_fall = _particles(90, 2.6, 0.022, Color(0.75, 0.68, 0.55, 0.5), true)
	dust_fall.position = Vector3(0, 4.3, -1.6)
	dust_fall.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust_fall.emission_box_extents = Vector3(4.4, 0.05, 1.8)
	dust_fall.gravity = Vector3(0, -1.1, 0)
	dust_fall.initial_velocity_max = 0.7
	dust_fall.spread = 25.0

	steam = _particles(26, 1.5, 0.3, Color(0.82, 0.84, 0.8, 0.2), true)
	steam.position = Vector3(1.85, 0.3, 0.72)
	steam.direction = Vector3(0.35, 0.8, 0.5)
	steam.spread = 18.0
	steam.initial_velocity_min = 0.5
	steam.initial_velocity_max = 1.2
	steam.gravity = Vector3(0, 0.35, 0)
	steam.lifetime_randomness = 0.4

	sparks = _particles(22, 0.6, 0.022, Color(1.0, 0.72, 0.28, 1.0), true)
	sparks.spread = 80.0
	sparks.direction = Vector3(0, 0.6, 1)
	sparks.initial_velocity_min = 0.6
	sparks.initial_velocity_max = 1.9
	sparks.gravity = Vector3(0, -4.0, 0)
	sparks.lifetime_randomness = 0.3


func _particles(amount: int, life: float, size: float, color: Color, once: bool) -> CPUParticles3D:
	var soft := GradientTexture2D.new()
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	ramp.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.0)])
	soft.gradient = ramp
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.width = 32
	soft.height = 32
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = soft
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	quad.material = material
	var node := CPUParticles3D.new()
	node.mesh = quad
	node.amount = amount
	node.lifetime = life
	node.local_coords = false
	node.direction = Vector3.DOWN
	node.gravity = Vector3.ZERO
	node.initial_velocity_min = 0.0
	node.color = color
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.15, 0.7, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])
	node.color_ramp = fade
	node.one_shot = once
	# Sekali sembur harus lahir serentak: partikel yang belum lahir digambar
	# hitam di titik asal selama semburannya berlangsung.
	node.explosiveness = 1.0 if once else 0.0
	node.emitting = not once
	add_child(node)
	return node


# ---- Karat dan noda ----

## Tekstur berulang: merah = karat, hijau = jelaga dan lelehan, biru = goresan.
func _grime() -> ImageTexture:
	const SIZE := 256
	var noise := FastNoiseLite.new()
	noise.seed = 1944
	noise.frequency = 0.018
	noise.fractal_octaves = 5
	var blotch := noise.get_seamless_image(SIZE, SIZE)
	noise.seed = 4
	noise.frequency = 0.045
	var fine := noise.get_seamless_image(SIZE, SIZE)
	var dice := RandomNumberGenerator.new()
	dice.seed = 1944
	var streak := PackedFloat32Array()
	var reach := PackedInt32Array()
	for x in SIZE:
		streak.append(pow(dice.randf(), 5.0))
		reach.append(dice.randi_range(0, SIZE - 1))
	var image := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGB8)
	for y in SIZE:
		for x in SIZE:
			var a := blotch.get_pixel(x, y).r
			var d := fine.get_pixel(x, y).r
			var rust := clampf((a * 0.75 + d * 0.45 - 0.71) * 4.0, 0.0, 1.0)
			var run := fposmod(float(reach[x] - y), SIZE) / SIZE
			var drip := (streak[x] + streak[(x + 1) % SIZE]) * 0.6 * run * run
			var soot := clampf((0.52 - a) * 2.2 + (d - 0.6) * 0.9, 0.0, 1.0)
			image.set_pixel(x, y, Color(rust, clampf(soot + drip, 0.0, 1.0), 0.0))
	for i in 260:
		var from := Vector2(dice.randf() * SIZE, dice.randf() * SIZE)
		var way := Vector2.from_angle(dice.randf_range(-0.5, 0.5))
		var bright := dice.randf_range(0.25, 1.0)
		for k in dice.randi_range(3, 18):
			var p := from + way * k
			var at := Vector2i(posmod(int(p.x), SIZE), posmod(int(p.y), SIZE))
			var c := image.get_pixelv(at)
			c.b = bright
			image.set_pixelv(at, c)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


# ---- Gerak ----

## Salin keadaan game; dipanggil main.gd selama misi berjalan.
func sync(game) -> void:
	var m: Dictionary = game.m
	az = m.act.az
	el = m.act.el
	motor = game.motor
	loader = game.loader_anim
	var now: String = m.fault.active
	if now != fault and now != "":
		next_spark = 0.0
	fault = now
	dark = game.blackout()
	heat = m.heat
	radio = m.radio_unread or m.phase == "call"
	closed = m.load.closed
	ready_to_fire = game.ready()
	seconds = m.elapsed / 1000.0


## Hentakan tembakan sendiri.
func kick() -> void:
	recoil = 1.0
	swing = 0.3
	_dust()
	steam.restart()
	for i in power.size():
		if not calm and random.randf() < 0.7:
			dips[i] = [[0.14, 0.2], [0.18, 1.0], [0.12, 0.45]]


func _dust() -> void:
	if not calm:
		dust_fall.restart()


func animate(delta: float) -> void:
	time += delta
	recoil = maxf(0.0, recoil - delta * 1.3)
	_flicker(delta)
	_events(delta)

	var turning: bool = motor[0] or motor[1]
	var shake := sin(time * 41.0) * 0.012 if turning and not calm else 0.0
	spin = lerp_angle(spin, deg_to_rad(az) * 9.0, 1.0 - exp(-delta * 10.0))
	gear_big.rotation.z = -spin
	gear_small.rotation.z = spin * 0.55 / 0.3 + 0.13
	ring_gear.rotation.y = lerp_angle(ring_gear.rotation.y, deg_to_rad(az), 1.0 - exp(-delta * 10.0))
	collar.position.y = lerpf(collar.position.y, 0.85 + clampf(el / ELEVATION_MAX, 0.0, 1.0) * 2.4, 1.0 - exp(-delta * 8.0))
	for i in rods.size():
		var back := recoil * recoil * 0.42
		rods[i].position = rod_home[i] - rod_way[i] * back

	flywheel.rotation.z -= delta * (9.0 if turning else 2.4)
	fan_spin = lerpf(fan_spin, 0.6 if fault == "lamp" else 7.0, 1.0 - exp(-delta * 0.9))
	fan.rotate_object_local(Vector3.BACK, fan_spin * delta)

	for i in chains.size():
		var sway := 0.0 if calm else swing * 0.35
		chains[i].rotation.z = sin(time * (1.7 + i * 0.23) + i * 2.0) * sway
		chains[i].rotation.x = cos(time * (1.3 + i * 0.31)) * sway * 0.6
	bulb.rotation.z = 0.0 if calm else sin(time * 2.6) * swing
	bulb.rotation.x = 0.0 if calm else sin(time * 2.1 + 1.0) * swing * 0.55
	swing = lerpf(swing, 0.045, 1.0 - exp(-delta * 0.35))

	# Kerek membawa peluru ke pemuat selama animasi pemuat berjalan.
	var k := 0.0
	if loader != null and loader.kind in ["place", "bag"]:
		k = sin(clampf(loader.t / loader.duration, 0.0, 1.0) * PI)
	var rest := Vector3(-5.05, 3.55, -0.4)
	trolley.position = trolley.position.lerp(rest + Vector3(0, 0, -1.5 * k), 1.0 - exp(-delta * 9.0))
	chain_low.position.y = lerpf(chain_low.position.y, -0.5 * k, 1.0 - exp(-delta * 9.0))
	chain_low.rotation.x = 0.0 if calm else sin(time * 1.4) * 0.03

	# Tekanan turun selama penggerak bekerja; jarumnya gemetar.
	var load_on := 1.0 if turning else 0.0
	var goals := [1.6 - load_on * 1.9 - recoil * 2.2 + shake * 6.0, -0.9 + heat * 0.55 + sin(time * 0.7) * 0.06,
		1.25 - load_on * 0.8 + sin(time * 1.9) * 0.04 + shake * 5.0, 2.2 - float(motor[0]) * 1.9 + sin(time * 3.1) * 0.03,
		2.2 - float(motor[1]) * 1.9 + sin(time * 2.3) * 0.03]
	for i in needles.size():
		var goal: float = 2.2 if dark and i >= 2 else goals[i]
		needles[i].rotation.z = lerpf(needles[i].rotation.z, goal, 1.0 - exp(-delta * 7.0))
	var tick := floorf(seconds)
	hands[0].rotation.z = -tick * TAU / 60.0
	hands[1].rotation.z = -seconds / 720.0 * TAU

	var blink := fmod(time, 0.9) < 0.45
	_glow("radio", Color("#ffb648"), radio and blink)
	_glow("az", Color("#ffb648"), motor[0])
	_glow("el", Color("#ffb648"), motor[1])
	_glow("sungsang", Color("#7ee06a"), closed)
	_glow("siap", Color("#ff5236"), ready_to_fire)
	_glow("gangguan", Color("#ff3a22"), fault != "" and blink)
	_glow("sekering", Color("#ff3a22") if fault == "lamp" else Color("#7ee06a"), fault != "lamp" or blink)
	var alarmed: bool = fault != "" or recoil > 0.0
	var turn := 0.55 + 0.45 * sin(time * 5.0)
	_glow("alarm", Color("#ff2c18").darkened(1.0 - turn), alarmed)
	_param("alarm_power", turn * 2.6 if alarmed else 0.0)
	_light()


func _glow(key: String, color: Color, on: bool) -> void:
	var want := color if on else color.darkened(0.82)
	if key == "bohlam":
		want = color
	if lamps[key].albedo_color != want:
		lamps[key].albedo_color = want


## Kedipan tidak teratur per lampu. Jeda antar kedip sengaja panjang supaya
## layarnya tidak berkedip cepat terus-menerus.
func _flicker(delta: float) -> void:
	for i in power.size():
		var goal := 1.0
		if calm:
			dips[i] = []
		elif dips[i].is_empty():
			waits[i] -= delta
			if waits[i] <= 0.0:
				var bulb_one := i == power.size() - 1
				waits[i] = random.randf_range(2.0, 7.0) if bulb_one else random.randf_range(5.0, 19.0)
				dips[i] = _pattern()
				if bulb_one or i < 2:
					sound.emit("click", -17.0, random.randf_range(1.7, 2.4))
		if not dips[i].is_empty():
			var step: Array = dips[i][0]
			goal = step[1]
			step[0] -= delta
			if step[0] <= 0.0:
				dips[i].pop_front()
		if dark:
			# Sekering putus: tinggal pijar lemah yang sesekali menyambar.
			goal = 0.16 * goal if i != power.size() - 1 else 0.3 * goal
		power[i] = lerpf(power[i], goal, 1.0 - exp(-delta * 30.0))


func _pattern() -> Array:
	match random.randi_range(0, 3):
		0:
			return [[0.13, 0.25], [0.2, 1.0], [0.14, 0.4]]
		1:
			return [[1.1, 0.45], [0.16, 0.12], [0.5, 0.7]]
		2:
			return [[0.18, 0.1]]
	return [[0.12, 0.5], [0.3, 1.1], [0.7, 0.6], [0.14, 0.2]]


## Kejadian acak: dentuman artileri di kejauhan, derit logam, uap, percikan.
func _events(delta: float) -> void:
	next_rumble -= delta
	if next_rumble <= 0.0:
		next_rumble = random.randf_range(25.0, 70.0)
		if not calm:
			var near := random.randf_range(0.4, 1.0)
			sound.emit("shot", -24.0 + near * 9.0, random.randf_range(0.34, 0.5))
			jolt.emit(near * 0.85)
			swing = maxf(swing, 0.1 + near * 0.14)
			_dust()
			for i in power.size():
				if random.randf() < near * 0.7:
					dips[i] = [[0.2, 0.3], [0.25, 1.0], [0.15, 0.55]]
	next_creak -= delta
	if next_creak <= 0.0:
		next_creak = random.randf_range(9.0, 26.0)
		sound.emit("settle", -19.0, random.randf_range(0.45, 0.75))
	next_steam -= delta
	if next_steam <= 0.0:
		next_steam = random.randf_range(1.6, 3.5) if heat > 1.4 else random.randf_range(14.0, 30.0)
		steam.restart()
		sound.emit("return", -23.0, 0.55)
	if fault != "":
		next_spark -= delta
		if next_spark <= 0.0:
			next_spark = random.randf_range(0.7, 2.4)
			sparks.position = {"jam": Vector3(0.0, 1.05, 0.45), "breech": Vector3(-4.2, 1.75, -1.15),
				"lamp": Vector3(-2.27, 0.3, 0.6)}[fault]
			sparks.restart()
			sound.emit("click", -12.0, random.randf_range(1.4, 2.0))


func _light() -> void:
	_param("flick", Vector4(power[0], power[1], power[2], power[3]))
	_param("flick_e", power[4])
	_param("bulb_power", power[5] * 2.1)
	_param("bulb_at", bulb.transform * Vector3(0, -BULB_DROP, 0) if bulb != null else BULB_HANG)
	_param("alarm_at", ALARM_AT)
	for entry in labels:
		var level: float = 0.3 + 0.7 * power[entry[1]]
		var tint := Color(0.81 * level, 0.78 * level, 0.64 * level)
		if entry[0].modulate != tint:
			entry[0].modulate = tint
	if lamps.has("bohlam"):
		_glow("bohlam", Color("#ffdf9a").darkened(clampf(1.0 - power[5], 0.0, 0.9)), true)


func _param(name: String, value) -> void:
	for material in materials:
		material.set_shader_parameter(name, value)
