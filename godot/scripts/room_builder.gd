extends RefCounted
## Pembuat bentuk untuk mesin tambahan di ruang turret. Susunan datanya sama dengan
## turret.scn (warna di titik, alpha = pancaran sendiri), jadi shadernya sama.

# Bidang dipecah sebesar ini karena lampu dihitung per titik.
const PIECE := 0.45

var points := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var uvs := PackedVector2Array()


func tri(a: Vector3, b: Vector3, c: Vector3, color: Color, emit := 0.0) -> void:
	var normal := (b - a).cross(c - a).normalized()
	var tint := Color(color.r, color.g, color.b, emit)
	for p in [a, b, c]:
		points.append(p)
		normals.append(normal)
		colors.append(tint)
		uvs.append(Vector2(-1, -1))


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, emit := 0.0) -> void:
	var across := maxi(1, ceili(a.distance_to(b) / PIECE))
	var down := maxi(1, ceili(a.distance_to(d) / PIECE))
	for i in across:
		for j in down:
			var corner := func(u: int, v: int) -> Vector3:
				return a.lerp(b, float(u) / across).lerp(d.lerp(c, float(u) / across), float(v) / down)
			var p: Vector3 = corner.call(i, j)
			var q: Vector3 = corner.call(i + 1, j)
			var r: Vector3 = corner.call(i + 1, j + 1)
			var s: Vector3 = corner.call(i, j + 1)
			tri(p, q, r, color, emit)
			tri(p, r, s, color, emit)


func box(center: Vector3, size: Vector3, color: Color, basis := Basis.IDENTITY, emit := 0.0) -> void:
	var h := size / 2.0
	var c: Array[Vector3] = []
	for corner in [Vector3(-1, -1, -1), Vector3(1, -1, -1), Vector3(1, 1, -1), Vector3(-1, 1, -1),
			Vector3(-1, -1, 1), Vector3(1, -1, 1), Vector3(1, 1, 1), Vector3(-1, 1, 1)]:
		c.append(center + basis * (corner * h))
	for f in [[4, 5, 6, 7], [1, 0, 3, 2], [0, 4, 7, 3], [5, 1, 2, 6], [7, 6, 2, 3], [0, 1, 5, 4]]:
		quad(c[f[0]], c[f[1]], c[f[2]], c[f[3]], color, emit)


func pipe(a: Vector3, b: Vector3, radius: float, color: Color, segments := 8, radius_b := -1.0, emit := 0.0) -> void:
	var far := radius if radius_b < 0.0 else radius_b
	var axis := (b - a).normalized()
	var u := axis.cross(Vector3.RIGHT if absf(axis.y) > 0.9 else Vector3.UP).normalized()
	var v := axis.cross(u).normalized()
	for i in segments:
		var ra := u * cos(i * TAU / segments) + v * sin(i * TAU / segments)
		var rb := u * cos((i + 1) * TAU / segments) + v * sin((i + 1) * TAU / segments)
		var a0 := a + ra * radius
		var a1 := a + rb * radius
		var b0 := b + ra * far
		var b1 := b + rb * far
		quad(a0, a1, b1, b0, color, emit)
		tri(a, a1, a0, color, emit)
		tri(b, b0, b1, color, emit)


## Pipa yang mengikuti deretan titik, untuk kabel dan saluran.
func run(path: Array, radius: float, color: Color, segments := 6) -> void:
	for i in path.size() - 1:
		pipe(path[i], path[i + 1], radius, color, segments)


## Cincin pada bidang dengan sumbu `axis`: roda katup, bingkai pengukur.
func ring(center: Vector3, axis: Vector3, radius: float, thick: float, color: Color, segments := 16) -> void:
	var u := axis.cross(Vector3.RIGHT if absf(axis.y) > 0.9 else Vector3.UP).normalized()
	var v := axis.cross(u).normalized()
	for i in segments:
		var a := i * TAU / segments
		var b := (i + 1) * TAU / segments
		pipe(center + (u * cos(a) + v * sin(a)) * radius, center + (u * cos(b) + v * sin(b)) * radius, thick, color, 5)


## Paku keling: kepala kecil segi enam yang menonjol ke arah `out`.
func rivet(at: Vector3, out: Vector3, radius := 0.035, color := Color("#8d8a76")) -> void:
	pipe(at - out * 0.01, at + out * 0.025, radius, color, 6, radius * 0.6)


## Roda gigi menghadap +Z di titik asal.
func gear(radius: float, teeth: int, width: float, color: Color, dark: Color) -> void:
	pipe(Vector3(0, 0, -width / 2), Vector3(0, 0, width / 2), radius * 0.86, color, 24)
	for i in teeth:
		var a := i * TAU / teeth
		var way := Vector3(cos(a), sin(a), 0)
		box(way * radius * 0.93, Vector3(radius * 0.17, radius * PI / teeth * 0.95, width), color,
			Basis(Vector3.BACK, a))
	# Lubang peringan, poros, dan pasak: tanpa ini putarannya tidak kelihatan.
	for i in 5:
		var a := i * TAU / 5
		var at := Vector3(cos(a), sin(a), 0) * radius * 0.52
		pipe(at + Vector3(0, 0, width / 2 - 0.01), at + Vector3(0, 0, width / 2 + 0.006), radius * 0.17, dark, 10)
	pipe(Vector3(0, 0, width / 2), Vector3(0, 0, width / 2 + 0.07), radius * 0.22, Color("#8f8b72"), 10)
	box(Vector3(0, 0, width / 2 + 0.085), Vector3(radius * 0.3, radius * 0.07, 0.03), dark)


func mesh(material: Material) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var tool := SurfaceTool.new()
	tool.create_from_arrays(arrays)
	tool.index()
	var result := tool.commit()
	result.surface_set_material(0, material)
	return result
