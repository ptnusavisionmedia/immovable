extends Control
## Lembar peta dengan seluruh lapisan versi web: benang, kabut, warga, sasaran, rute konvoi, tembakan.
## Sentuh atau seret untuk merentangkan benang dari turret.

signal plotted

const Kit := preload("res://scripts/ui/kit.gd")
const Ballistics := preload("res://scripts/ballistics.gd")
const Convoy := preload("res://scripts/convoy.gd")
const Data := preload("res://scripts/content.gd")
const SHEET := Vector2(700, 480)
const THREAD := Color("#9c3b24")

static var _fog: GradientTexture2D

var game
var texture: Texture2D = load("res://assets/map.png")
var k := 1.0                      # piksel per satuan peta


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	resized.connect(_fit)
	_fit()


func _fit() -> void:
	custom_minimum_size = Vector2(0, roundf(size.x * SHEET.y / SHEET.x))


func _p(point) -> Vector2:
	if point is Vector2:
		return point * k
	return Vector2(point[0], point[1]) * k


static func _fog_texture() -> GradientTexture2D:
	if _fog == null:
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0.0, 0.72, 1.0])
		var white := Color("#eef0ea")
		ramp.colors = PackedColorArray([Color(white, 0.6), Color(white, 0.55), Color(white, 0.0)])
		_fog = GradientTexture2D.new()
		_fog.gradient = ramp
		_fog.fill = GradientTexture2D.FILL_RADIAL
		_fog.fill_from = Vector2(0.5, 0.5)
		_fog.fill_to = Vector2(1.0, 0.5)
		_fog.width = 128
		_fog.height = 128
	return _fog


func _text(at, text: String, units: float, color: Color, align := 0, face: Font = null, halo := true) -> void:
	if face == null:
		face = Kit.font("serif", 700)
	var size_px := maxi(11, roundi(units * k))
	var width := face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	var spot: Vector2 = _p(at) - Vector2(width * align / 2.0, 0)
	if halo:
		draw_string_outline(face, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, 4, Color("#eee5c5"))
	draw_string(face, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, color)


func _ring(center, units: float, color: Color, width := 1.2, dash := 0.0, fill := Color.TRANSPARENT) -> void:
	var middle := _p(center)
	var radius := units * k
	if fill.a > 0.0:
		draw_circle(middle, radius, fill)
	if dash <= 0.0:
		draw_arc(middle, radius, 0.0, TAU, 72, color, maxf(1.0, width * k), true)
		return
	var pieces := maxi(6, int(TAU * units / (dash * 2.0)))
	for i in pieces:
		var from := TAU * i / pieces
		draw_arc(middle, radius, from, from + TAU / pieces * 0.55, 6, color, maxf(1.0, width * k), true)


func _path(points: Array, color: Color, width: float, dash := 0.0) -> void:
	var line := PackedVector2Array()
	for point in points:
		line.append(_p(point))
	if dash <= 0.0:
		draw_polyline(line, color, maxf(1.0, width * k), true)
		return
	for i in range(1, line.size()):
		draw_dashed_line(line[i - 1], line[i], color, maxf(1.0, width * k), dash * k, true, true)


func _cross(at: Vector2) -> void:
	var c := _p(at)
	var arm := 6.0 * k
	var color := Color("#1d1a12")
	draw_line(c - Vector2(arm, arm), c + Vector2(arm, arm), color, maxf(2.0, 3.0 * k), true)
	draw_line(c + Vector2(-arm, arm), c + Vector2(arm, -arm), color, maxf(2.0, 3.0 * k), true)


func _impact(shot: Dictionary) -> void:
	var at := Ballistics.to_map(shot.impact)
	_cross(at)
	_text(at + Vector2(9, -7), "T%d" % shot.n, 13, Color("#1d1a12"), 0, Kit.font("mono", 700))


func _draw() -> void:
	if game == null or size.x < 2.0:
		return
	k = size.x / SHEET.x
	draw_texture_rect(texture, Rect2(Vector2.ZERO, SHEET * k), false)
	var m: Dictionary = game.m
	var def: Dictionary = m.def
	var called: bool = m.phase != "call"

	if called:
		for blob in m.weather.blobs:
			if blob.kind == "dense":
				var reach: float = (blob.r + 14.0) * k
				draw_texture_rect(_fog_texture(), Rect2(Vector2(blob.x, blob.y) * k - Vector2(reach, reach), Vector2(reach, reach) * 2.0), false)
		for blob in m.weather.blobs:
			if blob.kind != "dense":
				_ring([blob.x, blob.y], blob.r, Color("#7a6a1e"), 1.6, 4.0, Color(Color("#f6e7a8"), 0.2))
		for site in Data.SITES:
			_ring(site.at, site.radius / 10.0, Color("#2f5a3c"), 1.0, 2.5, Color(Color("#3d6b4a"), 0.1))
			_text([site.at[0], site.at[1] + site.radius / 10.0 + 9.0], "warga", 9, Color("#2f5a3c"), 1, Kit.font("mono", 700))

	if def.get("mark") != null and called:
		_ring(def.target, 11.0, Color("#3b4a66"), 1.6, 3.5)
		_text([def.target[0], def.target[1] - 16.0], def.mark, 11, Color("#2f3c55"), 1)

	if m.convoy != null and called:
		var convoy: Dictionary = m.convoy
		_path(def.route, Color("#8a5a14", 0.85), 1.6, 5.0)
		if convoy.gun:
			_path(Convoy.slice(def, def.zone[0], def.zone[1]), Color("#a8402e", 0.38), 7.0)
		var end: Array = def.route[def.route.size() - 1]
		_text([end[0], end[1] - 12.0], "Pos medis", 11, Color("#2f3c55"), 2)
		for effect in convoy.effects:
			var light: bool = effect.kind == "light"
			_ring(effect.at, effect.radius / 10.0, Color("#b07a12") if light else Color("#4a5046"), 1.2, 0.0,
				Color(Color("#f0b84a"), 0.3) if light else Color(Color("#6f766c"), 0.5))
		for shot in m.shots:
			if shot.report != "":
				_impact(shot)
		var head := Convoy.point_at(def, convoy.s)
		var c := _p(head)
		var arm := 7.0 * k
		var diamond := PackedVector2Array([c + Vector2(0, -arm), c + Vector2(arm, 0), c + Vector2(0, arm), c + Vector2(-arm, 0)])
		draw_colored_polygon(diamond, Color("#22422e"))
		draw_polyline(diamond + PackedVector2Array([diamond[0]]), Color("#f4ecd0"), maxf(1.0, 1.5 * k), true)
		_text([head[0] + (-10.0 if head[0] > 600.0 else 10.0), head[1] - 6.0], "%d truk" % convoy.trucks, 11, Color("#1d1a12"),
			2 if head[0] > 600.0 else 0, Kit.font("mono", 700))

	var turret := Ballistics.TURRET
	if m.convoy == null:
		for shot in m.shots:
			_path([turret, Ballistics.map_point(shot.az, 2300.0 + shot.n * 170.0)], Color("#4a5240", 0.75), 1.0, 5.0)
			# Titik jatuh yang pasti hanya diketahui dari foto; setelah misi selesai semuanya dibuka.
			if shot.photo or (game.over() and shot.report != ""):
				_impact(shot)

	_ring(turret, 37.0, Color("#5c5238"))
	for i in 12:
		var way := Vector2(sin(i * PI / 6.0), -cos(i * PI / 6.0))
		_path([turret + way * 30.0, turret + way * 37.0], Color("#5c5238"), 1.2)
	var mark := Ballistics.map_point(m.plot.bearing, m.plot.range)
	_path([turret, mark], THREAD, 2.0)
	_ring(mark, 9.0, THREAD, 1.8)
	_path([mark - Vector2(14, 0), mark + Vector2(14, 0)], THREAD, 1.8)
	_path([mark - Vector2(0, 14), mark + Vector2(0, 14)], THREAD, 1.8)
	draw_rect(Rect2(_p(turret - Vector2(7, 7)), Vector2(14, 14) * k), Color("#343e30"))
	draw_rect(Rect2(_p(turret - Vector2(7, 7)), Vector2(14, 14) * k), Color("#e9dfbd"), false, maxf(1.0, 1.5 * k))
	_text(turret + Vector2(42, 14), "Turret", 13, Color("#424938"))


func _gui_input(event: InputEvent) -> void:
	var press: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT
	var drag: bool = event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT
	if not (press or drag) or not game.can_edit():
		return
	var at: Vector2 = event.position / k
	var aim := Ballistics.polar(at.x, at.y)
	game.move_plot(aim.bearing, aim.range)
	queue_redraw()
	plotted.emit()
	accept_event()
