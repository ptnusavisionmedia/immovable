extends SceneTree
## Mengubah assets/raw/turret.bin (12 angka per titik) menjadi assets/turret.scn.
## Jalankan setelah export-web-assets.cjs:  godot --headless --path godot --script res://tools/build_mesh.gd
## Lampu dihitung per titik (lihat turret_light.gdshaderinc), jadi sisi yang lebih
## panjang dari MAX_EDGE dibelah dua supaya gradasi cahayanya tetap halus.

const MAX_EDGE := 0.5


## Membelah sisi terpanjang di titik tengahnya. Sisi yang dipakai dua segitiga
## terbelah di titik yang sama, jadi tidak muncul celah.
func _split(a: PackedFloat32Array, b: PackedFloat32Array, c: PackedFloat32Array, out: Array) -> void:
	var ab := _length(a, b)
	var bc := _length(b, c)
	var ca := _length(c, a)
	var longest := maxf(ab, maxf(bc, ca))
	if longest <= MAX_EDGE:
		out.append_array([a, b, c])
	elif longest == ab:
		var m := _middle(a, b)
		_split(a, m, c, out)
		_split(m, b, c, out)
	elif longest == bc:
		var m := _middle(b, c)
		_split(a, b, m, out)
		_split(a, m, c, out)
	else:
		var m := _middle(c, a)
		_split(a, b, m, out)
		_split(m, b, c, out)


func _length(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	return Vector3(a[0], a[1], a[2]).distance_to(Vector3(b[0], b[1], b[2]))


func _flat(a: PackedFloat32Array, b: PackedFloat32Array, c: PackedFloat32Array) -> bool:
	var from := Vector3(a[0], a[1], a[2])
	return (Vector3(b[0], b[1], b[2]) - from).cross(Vector3(c[0], c[1], c[2]) - from).length() < 0.000001


func _middle(a: PackedFloat32Array, b: PackedFloat32Array) -> PackedFloat32Array:
	var m := a.duplicate()
	for i in m.size():
		m[i] = (a[i] + b[i]) * 0.5
	return m


func _init() -> void:
	var floats := FileAccess.get_file_as_bytes("res://assets/raw/turret.bin").to_float32_array()
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/raw/turret.json"))
	var atlas: Texture2D = load("res://assets/atlas.png")
	var materials: Array[ShaderMaterial] = []
	for name in ["turret", "turret_alpha"]:
		var material := ShaderMaterial.new()
		material.shader = load("res://shaders/%s.gdshader" % name)
		material.set_shader_parameter("atlas", atlas)
		materials.append(material)

	var see := {}
	for triangle in info.see:
		see[int(triangle)] = true

	var total := floats.size() / 12
	var groups: Array = [{"name": "static", "pivot": [0, 0, 0], "vertex": 0}]
	groups.append_array(info.groups)
	var root := Node3D.new()
	root.name = "Turret"
	for i in groups.size():
		var group: Dictionary = groups[i]
		var end: int = int(groups[i + 1].vertex) if i + 1 < groups.size() else total
		var pivot := Vector3(group.pivot[0], group.pivot[1], group.pivot[2])
		var mesh := ArrayMesh.new()
		for surface in 2:
			var points := PackedVector3Array()
			var normals := PackedVector3Array()
			var colors := PackedColorArray()
			var uvs := PackedVector2Array()
			for first in range(int(group.vertex), end, 3):
				if int(see.has(first / 3)) != surface:
					continue
				var pieces: Array = []
				var a := floats.slice(first * 12, first * 12 + 12)
				var b := floats.slice(first * 12 + 12, first * 12 + 24)
				var c := floats.slice(first * 12 + 24, first * 12 + 36)
				# Segitiga tanpa luas tidak pernah terlihat.
				if _flat(a, b, c):
					continue
				_split(a, b, c, pieces)
				for p: PackedFloat32Array in pieces:
					points.append(Vector3(p[0], p[1], p[2]) - pivot)
					normals.append(Vector3(p[3], p[4], p[5]))
					colors.append(Color(p[6], p[7], p[8], p[11]))
					uvs.append(Vector2(p[9], p[10]))
			if points.is_empty():
				continue
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = points
			arrays[Mesh.ARRAY_NORMAL] = normals
			arrays[Mesh.ARRAY_COLOR] = colors
			arrays[Mesh.ARRAY_TEX_UV] = uvs
			# Titik yang kembar digabung supaya lampunya dihitung sekali saja.
			var tool := SurfaceTool.new()
			tool.create_from_arrays(arrays)
			tool.index()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tool.commit_to_arrays())
			mesh.surface_set_material(mesh.get_surface_count() - 1, materials[surface])
		var part := MeshInstance3D.new()
		part.name = group.name
		part.mesh = mesh
		part.position = pivot
		root.add_child(part)
		part.owner = root

	var packed := PackedScene.new()
	packed.pack(root)
	var error := ResourceSaver.save(packed, "res://assets/turret.scn", ResourceSaver.FLAG_COMPRESS)
	print("turret.scn: %d bagian, %d titik, kode %d" % [groups.size(), total, error])
	root.free()
	quit(0 if error == OK else 1)
