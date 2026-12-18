extends RefCounted

# Small opaque meshes for alpine slopes and flower drifts. MultiMesh reuses them per cell.
static func pine(feathered := false) -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(-1)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	mesh.set_material(material)
	_stem(mesh, 0.034, 0.94, 6, Color("765840"))
	# Stagger the boughs around the leader. Each has its own hanging tip and crest.
	for row in 8:
		var height := 0.21 + row * 0.098
		var radius := 0.253 - row * 0.028
		var needles := Color("234e47").lerp(Color("759152"), row / 7.0)
		var count := 9 - row / 3
		for j in count:
			var a := TAU * j / count + row * 1.71
			var ray := Vector3(cos(a), 0, sin(a))
			var root := Vector3(0, height + 0.095, 0)
			var axis := ray * radius * (1.0 + 0.19 * cos(j * 4.1 + row * 1.4))
			var tip := root + axis - Vector3.UP * (0.08 + 0.046 * sin(a * 3.1))
			var spread := ray.cross(Vector3.UP) * radius * 0.38
			var shoulder := root.lerp(tip, 0.62) - Vector3.UP * 0.038
			var top := root + Vector3.UP * 0.067
			var crest := root.lerp(tip, 0.61) + Vector3.UP * 0.013
			var tint := needles.lightened(0.048 + sin(j * 3.8) * 0.044)
			if feathered:
				# Split each nearby bough into paired trailing sprays of needles.
				for k in 5:
					var along := 0.27 + k * 0.125
					var join := top.lerp(tip, along)
					var bud := top.lerp(tip, along + 0.27)
					for side: float in [-1.0, 1.0]:
						var spray := spread * side * (1.15 - 0.13 * k)
						var end := bud + spray - Vector3.UP * 0.024
						var edge := join + spray * 0.81 - Vector3.UP * 0.046
						var green := tint.lightened(0.042 * sin(j * 4.7 + k))
						_face(mesh, join, edge, end, green)
						_face(mesh, join, end, bud, green.darkened(0.18))
						_face(mesh, bud, end, edge, green.darkened(0.28))
			_face(mesh, top, shoulder - spread, crest, tint)
			_face(mesh, top, crest, shoulder + spread, tint.darkened(0.12))
			_face(mesh, crest, shoulder - spread, tip, tint)
			_face(mesh, crest, tip, shoulder + spread, tint.lightened(0.045))
			_face(mesh, root, tip, shoulder - spread, tint.darkened(0.29))
			_face(mesh, root, shoulder + spread, tip, tint.darkened(0.28))
	mesh.generate_normals()
	return mesh.commit()

static func boulder() -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(-1)
	# Preserve the chipped outline across courses, then chamfer the upper lip.
	const SIDES := 12
	var previous := PackedVector3Array()
	for band: Vector2 in [Vector2(0.75, -0.32), Vector2(0.99, 0.09), Vector2(0.89, 0.36),
			Vector2(0.66, 0.62), Vector2(0.49, 0.71), Vector2(0.0, 0.73)]:
		var ring := PackedVector3Array()
		for i in SIDES:
			var angle := TAU * i / SIDES
			var direction := Vector3(cos(angle), 0, sin(angle))
			var fracture := 0.94 + 0.11 * cos(angle * 3) + 0.09 * sin(angle * 5 + band.y * 3.4)
			var point := direction * band.x * fracture
			point.y = band.y + band.x * (0.11 * cos(angle - 0.6) + 0.053 * sin(angle * 4.0))
			point.x += band.y * 0.22
			ring.append(point)
		if not previous.is_empty():
			for i in SIDES:
				var next := (i + 1) % SIDES
				var tint := Color("b8b6b2").lerp(Color.WHITE, band.y * 1.27)
				_face(mesh, previous[i], previous[next], ring[i], tint)
				if band.x > 0.0:
					_face(mesh, previous[next], ring[next], ring[i], tint.darkened(0.036))
		previous = ring
	mesh.generate_normals()
	return mesh.commit()

static func sward(source: Mesh, material: Material) -> ArrayMesh:
	# The curved tuft supplies the long blades. Narrow paired edges and add a
	# shorter layer between them without another MultiMesh or alpha test.
	var arrays := source.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var pairs := {}
	for i in vertices.size():
		if pairs.has(uv[i]):
			var j: int = pairs[uv[i]]
			var mid := vertices[i].lerp(vertices[j], 0.5)
			vertices[i] = vertices[i].lerp(mid, 0.34)
			vertices[j] = vertices[j].lerp(mid, 0.34)
		else:
			pairs[uv[i]] = i
	for i in 14:
		var a := i * 2.39996
		var ray := Vector3(cos(a), 0, sin(a))
		var across := ray.cross(Vector3.UP) * (0.017 + 0.008 * sin(i * 1.35))
		var base := ray * (0.23 + 0.071 * cos(i * 2.2)) - Vector3.UP * 0.06
		var tip := base + ray * 0.107 + Vector3.UP * (0.385 + 0.11 * sin(i * 4.4))
		var start := vertices.size()
		var hue := 0.03 + 0.27 * (i % 5) / 4.0
		vertices.append_array([base - across, base + across, tip])
		uv.append_array([Vector2(hue, 0), Vector2(hue, 0), Vector2(hue, 0.90)])
		indices.append_array([start, start + 1, start + 2])
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_TEX_UV] = uv
	data[Mesh.ARRAY_INDEX] = indices
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	result.surface_set_material(0, material)
	return result

static func spire(material: Material) -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_material(material)
	for axis in [Vector3.RIGHT, Vector3.BACK]:
		_flower_face(mesh, -axis * 0.012, axis * 0.012, Vector3(0.033, 0.74, 0), -1)
		_flower_face(mesh, Vector3.UP * 0.29, Vector3.UP * 0.44, axis * 0.15 + Vector3.UP * 0.40, -1)
	for row in 6:
		var y := 0.37 + row * 0.065
		var radius := 0.095 - row * 0.010
		for i in 4:
			var angle := i * TAU / 4.0 + row * 0.71
			var side := Vector3(cos(angle), 0, sin(angle))
			var center := Vector3(0.046 * y, y, 0)
			var root := center + side * radius * 0.30
			var width := side.cross(Vector3.UP) * radius * 0.45
			var upper := center + side * radius + Vector3.UP * 0.043
			_flower_face(mesh, root, upper + width, upper - width, 1)
	return mesh.commit()

static func _stem(mesh: SurfaceTool, radius: float, height: float, sides: int, tint: Color) -> void:
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var low_a := Vector3(cos(a), 0, sin(a)) * radius
		var low_b := Vector3(cos(b), 0, sin(b)) * radius
		var top_a := Vector3.UP * height + low_a * 0.32
		var top_b := Vector3.UP * height + low_b * 0.32
		_face(mesh, low_a, low_b, top_a, tint)
		_face(mesh, low_b, top_b, top_a, tint.darkened(0.11))

static func _face(mesh: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	for p in [a, b, c]:
		mesh.set_color(tint.srgb_to_linear())
		mesh.add_vertex(p)

static func _flower_face(mesh: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, kind: float) -> void:
	for p: Vector3 in [a, b, c]:
		mesh.set_uv(Vector2(kind, clampf(p.y / 0.75, 0.0, 1.0)))
		mesh.add_vertex(p)

# Opaque broadleaf silhouette for distant cells. Offset crowns share a flared stem.
static func distant_tree() -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(-1)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	mesh.set_material(material)
	_stem(mesh, 0.033, 0.61, 5, Color("634832"))
	for i in 5:
		var angle := i * 2.4
		var center := Vector3(cos(angle), 0.0, sin(angle)) * (0.167 if i else 0.02)
		center.y = 0.775 if i == 0 else 0.54 + 0.093 * sin(i * 1.7)
		var radius := 0.212 if i == 0 else 0.16
		var upper := center + Vector3(0.035, 0.206, 0.01)
		var lower := center + Vector3(-0.04, -0.14, 0.02)
		var ring := PackedVector3Array()
		var cap := PackedVector3Array()
		for j in 9:
			var a := j * TAU / 9 + angle
			var ray := Vector3(cos(a), 0.29 * sin(3.0 * a), sin(a))
			ring.append(center + ray * radius * (1.0 + 0.26 * sin(a * 4.0)))
			cap.append(center + Vector3.UP * 0.132 + ray * radius * (0.69 + 0.15 * cos(3.0 * a)))
		for j in 9:
			var next := (j + 1) % 9
			var shade := Color("436b42").lerp(Color("92a740"), 0.49 + sin(j * 4.2 + angle) * 0.24)
			_face(mesh, cap[j], cap[next], upper, shade.lightened(0.09))
			_face(mesh, ring[j], ring[next], cap[j], shade)
			_face(mesh, ring[next], cap[next], cap[j], shade.lightened(0.04))
			_face(mesh, ring[next], ring[j], lower, Color("38583a"))
	mesh.generate_normals()
	return mesh.commit()
