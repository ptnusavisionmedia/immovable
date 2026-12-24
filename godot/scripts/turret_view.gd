extends Node3D
## Ruang turret 3D: bagian yang bergerak dan kamera tiap stasiun (sama dengan interior.js).

const Ballistics := preload("res://scripts/ballistics.gd")

# mata, titik pandang, sudut pandang tegak, geseran gambar agar tidak tertutup panel (bagian dari lebar).
const VIEWS := {
	"seat": [Vector3(0, 1.82, 3.93), Vector3(0, 1.69, -1.75), 56.0, 0.0],
	"radio": [Vector3(-1.05, 1.68, 2.12), Vector3(-2.24, 1.19, -0.1), 48.0, 0.22],
	"panel": [Vector3(2.15, 2.3, 3.15), Vector3(2.2, 1.5, -0.55), 50.0, 0.22],
	"map": [Vector3(1.68, 2.16, 2.08), Vector3(2.48, 1.03, -0.10), 48.0, 0.28],
	"loader": [Vector3(-2.75, 2.5, 0.75), Vector3(-4.0, 1.38, -1.75), 58.0, 0.22],
}
const HIDE := Vector3(0, -40, 0)
const CHAMBER := -1.45
const BLOCK := -0.62
const NEAR := 0.05
# Bilah atas dan bawah menutup layar: gambar diperlebar agar isinya sama dengan kanvas web.
const WIDEN := 1.25

var parts := {}
var camera := Camera3D.new()
var current := "seat"
var eye: Vector3 = VIEWS.seat[0]
var target: Vector3 = VIEWS.seat[1]
var fov: float = VIEWS.seat[2]
var shift: float = 0.0
var shake := 0.0
var time := 0.0


func _ready() -> void:
	var turret: Node3D = load("res://assets/turret.scn").instantiate()
	add_child(turret)
	for part in turret.get_children():
		parts[String(part.name)] = part
	add_child(camera)
	camera.current = true
	_aim()


func view(name: String) -> void:
	current = name


func shot() -> void:
	shake = 1.0


func _process(delta: float) -> void:
	var goal: Array = VIEWS[current]
	var k := 1.0 - exp(-delta * 7.0)
	eye = eye.lerp(goal[0], k)
	target = target.lerp(goal[1], k)
	fov = lerpf(fov, goal[2], k)
	shift = lerpf(shift, goal[3], k)
	shake = maxf(0.0, shake - delta * 1.8)
	time += delta
	_aim()


func _aim() -> void:
	var jolt := Vector3(sin(time * 46.0), sin(time * 71.0), 0.0) * shake * shake * 0.05
	camera.look_at_from_position(eye + jolt, target)
	var height := 2.0 * NEAR * tan(deg_to_rad(fov) * 0.5) * WIDEN
	var screen := get_viewport().get_visible_rect().size
	camera.set_frustum(height, Vector2(height * screen.x / screen.y * shift, 0.0), NEAR, 60.0)


func set_gun(az: float, el: float) -> void:
	parts.traverse.rotation.z = -deg_to_rad(az) * 6.0
	parts.elevation.rotation.z = (el - 15.0) / 30.0 * PI / 2.0


func set_lever(value: float) -> void:
	parts.lever.rotation.x = value * 1.38


## Posisi bagian pemuat mengikuti keadaan kamar dan animasi yang sedang jalan.
func set_loader(gun: Dictionary, busy: Dictionary) -> void:
	var kind: String = busy.get("kind", "")
	var k: float = minf(1.0, busy.t / busy.duration) if kind != "" else 0.0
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
