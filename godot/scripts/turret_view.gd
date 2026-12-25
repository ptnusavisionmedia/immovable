extends Node3D
## Ruang turret 3D: bagian yang bergerak, kamera tiap stasiun, dan benda yang bisa disentuh (sama dengan interior.js).

const Areas := preload("res://scripts/areas.gd")
const RoomDetail := preload("res://scripts/room_detail.gd")

# mata, titik pandang, sudut pandang tegak, geseran gambar agar tidak tertutup panel (bagian dari lebar).
const VIEWS := {
	"seat": [Vector3(0, 1.82, 3.93), Vector3(0, 1.69, -1.75), 56.0, 0.0],
	"radio": [Vector3(-1.05, 1.68, 2.12), Vector3(-2.24, 1.19, -0.1), 48.0, 0.20],
	"panel": [Vector3(2.15, 2.3, 3.15), Vector3(2.2, 1.5, -0.55), 50.0, 0.23],
	"map": [Vector3(1.68, 2.16, 2.08), Vector3(2.48, 1.03, -0.10), 48.0, 0.32],
	"loader": [Vector3(-2.75, 2.5, 0.75), Vector3(-4.0, 1.38, -1.75), 58.0, 0.20],
}
const LEVER_PIVOT := Vector3(1.23, 0.94, 0.24)
const LEVER_GRIP := Vector3(1.23, 1.44, 0.14)
const LEVER_TRAVEL := 1.38
const HIDE := Vector3(0, -40, 0)
const CHAMBER := -1.45
const BLOCK := -0.62
const NEAR := 0.05
# Bilah atas dan bawah menutup layar: gambar diperlebar agar isinya sama dengan kanvas web.
const WIDEN := 1.22

var parts := {}
var detail := RoomDetail.new()
var camera := Camera3D.new()
var current := "seat"
var eye: Vector3 = VIEWS.seat[0]
var target: Vector3 = VIEWS.seat[1]
var fov: float = VIEWS.seat[2]
var shift := 0.0
var gaze := Vector2.ZERO
var recoil := 0.0
var jolt := 0.0
var driving := 0.0
var reduced := false
var time := 0.0
var lever_value := 0.0


func _ready() -> void:
	var turret: Node3D = load("res://assets/turret.scn").instantiate()
	add_child(turret)
	for part in turret.get_children():
		parts[String(part.name)] = part
	var opaque: ShaderMaterial
	var see_through: ShaderMaterial
	var room: Mesh = parts.static.mesh
	for i in room.get_surface_count():
		var material: ShaderMaterial = room.surface_get_material(i)
		if material.shader.resource_path.ends_with("turret_alpha.gdshader"):
			see_through = material
		else:
			opaque = material
	add_child(detail)
	detail.setup(opaque, see_through)
	detail.jolt.connect(func(strength: float): jolt = maxf(jolt, strength))
	add_child(camera)
	camera.current = true
	_aim(Vector3.ZERO)


func view(name: String) -> void:
	current = name
	gaze = Vector2.ZERO


## Melihat-lihat dari kursi: x dan y antara -1 dan 1.
func look(x: float, y: float) -> void:
	if current == "seat" and not reduced:
		gaze = Vector2(clampf(x, -1.0, 1.0), clampf(y, -1.0, 1.0))


func shot() -> void:
	if not reduced:
		recoil = 1.0
	detail.kick()


func _process(delta: float) -> void:
	if not visible:
		return
	detail.calm = reduced
	detail.animate(delta)
	var goal: Array = VIEWS[current]
	var k := 1.0 if reduced else 1.0 - exp(-delta * 8.5)
	eye = eye.lerp(goal[0], k)
	target = target.lerp(goal[1] + Vector3(gaze.x * 1.30, -gaze.y * 0.75, 0), k)
	fov = lerpf(fov, goal[2], k)
	shift = lerpf(shift, goal[3], k)
	recoil = maxf(0.0, recoil - delta * 1.46)
	jolt = maxf(0.0, jolt - delta * 3.4)
	time += delta * 1000.0
	# Guncangan penggerak: getar cepat gigi di atas ayunan lambat massa turret.
	var amp := recoil * recoil
	var r := 0.0 if reduced else 0.0065 * (driving + jolt * jolt * 1.8)
	_aim(Vector3(
		sin(time * 0.046) * amp * 0.035 + (sin(time * 0.071) + 0.6 * sin(time * 0.173) + 0.8 * sin(time * 0.0127)) * r,
		sin(time * 0.069) * amp * 0.031 + (sin(time * 0.093) + 0.5 * sin(time * 0.211)) * r * 0.85,
		amp * 0.08 + sin(time * 0.057) * r * 0.6))


func _aim(shake: Vector3) -> void:
	camera.look_at_from_position(eye + shake, target)
	var height := 2.0 * NEAR * tan(deg_to_rad(fov) * 0.5) * WIDEN
	var screen := get_viewport().get_visible_rect().size
	camera.set_frustum(height, Vector2(height * screen.x / screen.y * shift, 0.0), NEAR, 60.0)


func set_gun(az: float, el: float, drive: float) -> void:
	# Hentakan singkat saat penggerak mulai dan berhenti.
	if (drive > 0.0) != (driving > 0.0):
		jolt = 1.0
	driving = drive
	parts.traverse.rotation.z = -deg_to_rad(az) * 6.0
	parts.elevation.rotation.z = (el - 15.0) / 30.0 * PI / 2.0


func set_lever(value: float) -> void:
	lever_value = value
	parts.lever.rotation.x = value * LEVER_TRAVEL


## Posisi bagian pemuat mengikuti keadaan kamar dan animasi yang sedang jalan.
func set_loader(gun: Dictionary, anim) -> void:
	var kind: String = anim.kind if anim != null else ""
	var k: float = minf(1.0, anim.t / anim.duration) if anim != null else 0.0
	var where := {"shellLentera": HIDE, "shellTirai": HIDE, "shellGodam": HIDE, "bag": HIDE,
		"rammer": Vector3.ZERO, "block": Vector3(BLOCK if gun.closed else 0.0, 0, 0)}
	if gun.tray != "":
		where["shell" + gun.tray] = Vector3.ZERO
		if kind == "place":
			where["shell" + gun.tray] = Vector3(0, 0.55 * (1.0 - _ease(k)), 0)
	if kind == "ram" or kind == "bag":
		# 0-25%: kantong turun ke baki, 25-75%: didorong masuk, 75-100%: pendorong kembali.
		var drop := 0.5 * (1.0 - _ease(minf(1.0, k / 0.25))) if kind == "bag" else 0.0
		var push := CHAMBER * _ease(clampf((k - 0.25) / 0.5, 0.0, 1.0))
		var back := _ease(maxf(0.0, (k - 0.75) / 0.25))
		where["shell" + gun.tray if kind == "ram" else "bag"] = Vector3(0, drop, push)
		where["rammer"] = Vector3(0, 0, push * (1.0 - back))
	if kind == "close":
		where["block"] = Vector3(BLOCK * _ease(k), 0, 0)
	if kind == "open":
		where["block"] = Vector3(BLOCK * (1.0 - _ease(k)), 0, 0)
	for name in where:
		parts[name].position = where[name]


func _ease(v: float) -> float:
	return v * v * (3.0 - 2.0 * v)


# ---- Sentuhan di ruang 3D ----

## Nama stasiun yang benda 3D-nya disentuh, kosong bila tidak ada.
func pick(at: Vector2) -> String:
	for key in Areas.AREAS:
		var points := PackedVector2Array()
		for p in Areas.AREAS[key]:
			var world := Vector3(p[0], p[1], p[2])
			if camera.is_position_behind(world):
				points.clear()
				break
			points.append(camera.unproject_position(world))
		if points.size() > 2 and Geometry2D.is_point_in_polygon(at, points):
			return key
	return ""


func _grip(value: float) -> Vector3:
	return LEVER_PIVOT + (LEVER_GRIP - LEVER_PIVOT).rotated(Vector3.RIGHT, value * LEVER_TRAVEL)


func lever_screen(value: float) -> Vector2:
	return camera.unproject_position(_grip(value))


## Apakah titik layar mengenai gagang tuas; diberi kelonggaran untuk jari.
func on_lever(at: Vector2) -> bool:
	var grip := _grip(lever_value)
	if camera.is_position_behind(grip):
		return false
	var start := camera.unproject_position(grip - Vector3(0.15, 0, 0))
	var end := camera.unproject_position(grip + Vector3(0.15, 0, 0))
	var radius := camera.unproject_position(grip).distance_to(camera.unproject_position(grip + camera.global_basis.y * 0.065))
	return Geometry2D.get_closest_point_to_segment(at, start, end).distance_to(at) <= radius + 24.0


## Nilai tarikan tuas 3D dari geseran jari ke bawah.
func dragged_lever(dy: float) -> float:
	var start := lever_screen(0.0)
	var end := lever_screen(1.0)
	if end.y - start.y < 25.0:
		return clampf(dy / 95.0, 0.0, 1.0)
	if dy >= end.y - start.y - 2.0:
		return 1.0
	if dy <= 0.0:
		return 0.0
	var low := 0.0
	var high := 1.0
	for i in 8:
		var middle := (low + high) / 2.0
		if lever_screen(middle).y - start.y < dy:
			low = middle
		else:
			high = middle
	return (low + high) / 2.0
