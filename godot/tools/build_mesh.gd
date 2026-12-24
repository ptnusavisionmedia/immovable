extends SceneTree
## Mengubah assets/raw/turret.bin (12 angka per titik) menjadi assets/turret.scn.
## Jalankan setelah export-web-assets.cjs:  godot --headless --path godot --script res://tools/build_mesh.gd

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
			for v in range(int(group.vertex), end):
				if int(see.has(v / 3)) != surface:
					continue
				var o := v * 12
				points.append(Vector3(floats[o], floats[o + 1], floats[o + 2]) - pivot)
				normals.append(Vector3(floats[o + 3], floats[o + 4], floats[o + 5]))
				colors.append(Color(floats[o + 6], floats[o + 7], floats[o + 8], floats[o + 11]))
				uvs.append(Vector2(floats[o + 9], floats[o + 10]))
			if points.is_empty():
				continue
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = points
			arrays[Mesh.ARRAY_NORMAL] = normals
			arrays[Mesh.ARRAY_COLOR] = colors
			arrays[Mesh.ARRAY_TEX_UV] = uvs
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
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
