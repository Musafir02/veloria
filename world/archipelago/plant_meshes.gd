extends RefCounted

# Small opaque meshes for alpine slopes and flower drifts. MultiMesh reuses them per cell.
static func pine(feathered := false) -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(-1)
	var material := ShaderMaterial.new()
	material.shader = preload("res://world/archipelago/fir.gdshader")
	mesh.set_material(material)
	_stem(mesh, 0.034, 0.94, 6, Color("765840"))
	# Stagger the boughs around the leader. Each has its own hanging tip and crest.
	for row in 8:
		var height := 0.376 + row * 0.074 if feathered else 0.21 + row * 0.098
		var radius := (0.264 - row * 0.029) * (1.0 + 0.1 * sin(row * 4.7))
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
			var top := root + Vector3.UP * (0.028 if feathered else 0.067)
			var crest := root.lerp(tip, 0.61) + Vector3.UP * 0.013
			var tint := needles.lightened(0.048 + sin(j * 3.8) * 0.044)
			if feathered:
				# Split each nearby bough into paired trailing sprays of needles.
				for k in 5:
					var along := 0.18 + k * 0.154
					var join := top.lerp(tip, along)
					var bud := top.lerp(tip, along + 0.27)
					for side: float in [-1.0, 1.0]:
						var spray := spread * side * (1.13 - 0.12 * k) * (1.0 + 0.24 * sin(k * 4.1 + a))
						var end := bud + spray - Vector3.UP * (0.042 + 0.024 * sin(j + 3.7 * k))
						var edge := join + spray * 0.52 - Vector3.UP * 0.025
						var green := tint.lightened(0.042 * sin(j * 4.7 + k))
						for tooth in 4:
							var t := tooth * 0.227
							var base := edge.lerp(end, t)
							var next := edge.lerp(end, t + 0.27)
							var length := 0.18 + 0.15 * sin(2.4 * tooth + k * 1.9 + j)
							var needle := next + spray * length + axis * 0.068 - Vector3.UP * (0.013 + length * 0.031)
							_face(mesh, base, next, needle, green.lightened(0.035 * tooth))
						_face(mesh, join, edge, end, green)
						_face(mesh, join, end, bud, green.darkened(0.18))
						_face(mesh, bud, end, edge, green.darkened(0.28))
			if feathered:
				spread *= 0.40
			_face(mesh, top, shoulder - spread, crest, tint)
			_face(mesh, top, crest, shoulder + spread, tint.darkened(0.12))
			_face(mesh, crest, shoulder - spread, tip, tint)
			_face(mesh, crest, tip, shoulder + spread, tint.lightened(0.045))
			_face(mesh, root, tip, shoulder - spread, tint.darkened(0.29))
			_face(mesh, root, shoulder + spread, tip, tint.darkened(0.28))
	mesh.generate_normals()
	if not feathered:
		return mesh.commit()
	var data := mesh.commit_to_arrays()
	const STEM_VERTICES := 6 * 2 * 3
	const NEEDLES := 5 * 2 * (3 + 4) * 3
	const BOUGH := 6 * 3
	var indices := PackedInt32Array()
	for i in STEM_VERTICES:
		indices.append(i)
	for start in range(STEM_VERTICES, data[Mesh.ARRAY_VERTEX].size(), NEEDLES + BOUGH):
		for i in range(start + NEEDLES, start + NEEDLES + BOUGH):
			indices.append(i)
	var full := PackedInt32Array()
	full.resize(data[Mesh.ARRAY_VERTEX].size())
	for i in full.size():
		full[i] = i
	data[Mesh.ARRAY_INDEX] = full
	var fir := ArrayMesh.new()
	fir.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data, [], {0.017: indices})
	fir.surface_set_material(0, material)
	return fir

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
	var data := mesh.commit_to_arrays()
	var full := PackedInt32Array()
	full.resize(data[Mesh.ARRAY_VERTEX].size())
	for i in full.size():
		full[i] = i
	data[Mesh.ARRAY_INDEX] = full
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data, [], {
		0.009: _stone_indices(SIDES, 2, [0, 1, 3, 4]),
		0.024: _stone_indices(SIDES, 3, [0, 1, 3])
	})
	return result

static func _stone_indices(sides: int, stride: int, bands: Array) -> PackedInt32Array:
	var indices := PackedInt32Array()
	for i in range(0, sides, stride):
		var next := (i + stride) % sides
		for j in bands.size() - 1:
			var low := int(bands[j]) * sides * 6
			var high := int(bands[j + 1]) * sides * 6
			var step := 3 if bands[j + 1] == 4 else 6
			indices.append_array(PackedInt32Array([low + i * 6, low + next * 6, high + i * step,
				low + next * 6, high + next * step, high + i * step]))
		var last := int(bands.back()) * sides * 6
		var top_step := 3 if bands.back() == 4 else 6
		indices.append_array(PackedInt32Array([last + i * top_step, last + next * top_step, 4 * sides * 6 + 2]))
	return indices

static func _plant(material: Material) -> SurfaceTool:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_material(material)
	return mesh

static func _point(mesh: SurfaceTool, p: Vector3, kind: float, rise: float, tone := 1.0) -> void:
	mesh.set_uv(Vector2(kind, rise))
	mesh.set_color(Color(tone, tone, tone))
	mesh.add_vertex(p)

static func sward(material: Material, close: bool) -> ArrayMesh:
	var mesh := _plant(material)
	for i in (26 if close else 10):
		var angle := i * 2.39996
		var ray := Vector3(cos(angle), 0, sin(angle))
		var side := ray.cross(Vector3.UP)
		var base := ray * (0.055 + 0.205 * fmod(i * 0.38197, 1.0)) - Vector3.UP * 0.055
		var h := 0.51 + 0.12 * cos(i * 4.4) + 0.048 * sin(i * 1.7)
		var along := Vector3.UP * h
		var arc := ray * (0.17 + 0.079 * sin(i * 3.8)) + side * 0.062
		var tip := base + along + arc
		var spread := side * (0.032 + 0.009 * sin(i * 1.35))
		var hue := 0.09 + 0.24 * (i % 5) / 4.0
		if close and i < 10:
			var mid := base + along * 0.54 + arc * 0.26
			var wing := spread * 0.80 + ray * 0.01
			for v: Vector3 in [base - spread, base + spread, mid - wing, mid - wing, base + spread, mid + wing, mid - wing, mid + wing, tip]:
				_point(mesh, v, hue, clampf((v.y + 0.055) / h, 0.0, 1.0))
		else:
			var wide := spread * (1.02 if close else 2.18)
			_point(mesh, base - wide, hue, 0.0)
			_point(mesh, base + wide, hue, 0.0)
			_point(mesh, tip, hue, 1.0)
	mesh.index()
	return mesh.commit()

static func _stalk(mesh: SurfaceTool, a: Vector3, b: Vector3, width: float) -> void:
	for axis: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
		var side := axis * width
		_flower_face(mesh, a - side, a + side, b - side * 0.54, -1)
		_flower_face(mesh, b - side * 0.54, b + side * 0.54, a + side, -1)

static func daisy(material: Material) -> ArrayMesh:
	var mesh := _plant(material)
	var hub := Vector3(0.061, 0.57, 0.023)
	_stalk(mesh, Vector3.DOWN * 0.04, hub, 0.007)
	for i in 3:
		var yaw := Basis(Vector3.UP, i * 2.40)
		var knot := hub * (0.32 + 0.13 * i)
		var end := knot + yaw.x * 0.12 + Vector3.UP * 0.094
		_flower_face(mesh, knot, end, knot.lerp(end, 0.54) + yaw.z * 0.032, -1)
		_flower_face(mesh, knot, end, knot.lerp(end, 0.54) - yaw.z * 0.032, -1)
	var axes := Basis(Vector3.RIGHT, 0.36)
	for i in 7:
		var angle := i * TAU / 7.0
		var ray := axes * Vector3(cos(angle), 0, sin(angle))
		var side := ray.cross(axes.y)
		var base := hub + ray * 0.012
		var tip := hub + ray * (0.092 + 0.008 * cos(i * 4.1)) + axes.y * (0.018 + 0.011 * sin(i * 2.3))
		var mid := base.lerp(tip, 0.67) + axes.y * 0.004
		var wing := side * 0.024
		for v: Vector3 in [base, mid - wing, mid + wing, mid - wing, tip - wing * 0.39, mid + wing, mid + wing, tip - wing * 0.39, tip + wing * 0.39]:
			_point(mesh, v, 1.0, v.y, 0.68 if v == base else 1.0)
		var rim := hub + ray * 0.024 + axes.y * 0.008
		var next := hub + ray.rotated(axes.y, -TAU / 7.0) * 0.024 + axes.y * 0.008
		_flower_face(mesh, rim, next, hub + axes.y * 0.021, 2)
	mesh.index()
	return mesh.commit()

static func spire(material: Material) -> ArrayMesh:
	var mesh := _plant(material)
	var top := Vector3(0.043, 0.68, 0)
	_stalk(mesh, Vector3.DOWN * 0.03, top, 0.009)
	for row in 8:
		var radius := 0.071 - row * 0.005
		var center := top * (0.47 + row * 0.073)
		for i in 4:
			var angle := i * TAU / 4.0 + row * 0.82
			var side := Vector3(cos(angle), 0, sin(angle))
			var width := side.cross(Vector3.UP) * radius * 0.52
			var lip := center + side * radius * 0.82 + Vector3.UP * 0.021
			var bud := center + side * radius * 0.76 + Vector3.UP * 0.057
			var tip := lip + side * 0.011 + Vector3.UP * 0.014
			for v: Vector3 in [center, lip + width, tip, center, tip, lip - width, lip + width, bud, tip, tip, bud, lip - width]:
				_point(mesh, v, 1.0, v.y, (0.51 + row * 0.062) * (1.0 if v == tip else 0.63 if v == center else 0.79))
	mesh.index()
	return mesh.commit()

static func shrub(material: Material) -> ArrayMesh:
	var mesh := _plant(material)
	for stem in 10:
		var yaw := Basis(Vector3.UP, stem * 2.39996)
		var spread := sqrt(stem / 10.0)
		var tip := yaw.x * spread * 0.58 + Vector3.UP * (0.94 - spread * 0.48 + 0.061 * cos(stem * 2.9))
		_stalk(mesh, Vector3.DOWN * 0.06, tip, 0.014)
		for k in 6:
			var join := tip * (0.34 + k * 0.13)
			var ray := yaw.x.rotated(Vector3.UP, 2.4 * k)
			var size := 0.249 + 0.057 * sin(k * 4.1 + stem * 1.2)
			var delta := (ray + Vector3.UP * (0.32 + 0.39 * sin(k + stem))) * size
			var end := join + delta
			var ridge := join + delta * 0.45 + Vector3.UP * 0.043
			for sign_x: float in [-1.0, 1.0]:
				var side := ray.cross(Vector3.UP) * size * sign_x
				var a := join + delta * 0.25 + side * 0.31 + Vector3.UP * 0.017
				var b := join + delta * 0.62 + side * 0.29 + Vector3.UP * 0.018
				for v: Vector3 in [join, a, ridge, ridge, a, b, ridge, b, end]:
					var light := 0.70 + 0.13 * sign_x + 0.09 * cos(k * 5.1 + stem)
					_point(mesh, v, 3.0, v.y, 1.0 if v == ridge else light)
	mesh.index()
	return mesh.commit()

static func _stem(mesh: SurfaceTool, radius: float, height: float, sides: int, tint: Color, taper := 0.32) -> void:
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var low_a := Vector3(cos(a), 0, sin(a)) * radius
		var low_b := Vector3(cos(b), 0, sin(b)) * radius
		var top_a := Vector3.UP * height + low_a * taper
		var top_b := Vector3.UP * height + low_b * taper
		_face(mesh, low_a, low_b, top_a, tint)
		_face(mesh, low_b, top_b, top_a, tint.darkened(0.11))

static func _face(mesh: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	for p in [a, b, c]:
		mesh.set_color(tint.srgb_to_linear())
		mesh.add_vertex(p)

static func _flower_face(mesh: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, kind: float) -> void:
	for p: Vector3 in [a, b, c]:
		mesh.set_color(Color.WHITE)
		mesh.set_uv(Vector2(kind, clampf(p.y, 0.0, 1.0)))
		mesh.add_vertex(p)

# Opaque broadleaf silhouette for distant cells. Offset crowns share a flared stem.
static func distant_tree(mature := false) -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(-1)
	var material := ShaderMaterial.new()
	material.shader = preload("res://world/archipelago/canopy.gdshader")
	material.set_shader_parameter("mature", mature)
	material.set_shader_parameter("brush", preload("res://assets/nature/brush.png"))
	mesh.set_material(material)
	const STEM := 5 * 2 * 3
	const FORK := 4 * 3 * 3
	const WEDGE := 2 * 3
	const RING := 6 * WEDGE
	var horizon := PackedInt32Array()
	_stem(mesh, 0.044 if mature else 0.038, 0.61, 5, Color("634832"), 0.57)
	for vertex in STEM:
		horizon.append(vertex)
	for i in 9:
		var angle := i * 2.4
		var center := Vector3(cos(angle), 0.0, sin(angle)) * (0.193 + 0.038 * sin(i * 3.7) if i else 0.02)
		center.y = 0.82 if i == 0 else 0.717 + 0.085 * sin(i * 1.7)
		var radius := 0.196 if i == 0 else 0.147 + 0.021 * sin(i * 5.17)
		if mature:
			center.x += 0.04
			if i == 3:
				center = Vector3(0.323, 0.486, 0.01)
				radius = 0.136
			elif i == 8:
				center = Vector3(0.174, 0.514, 0.061)
				radius = 0.137
		var joint := Vector3(0, 0.29 + i * 0.013, 0)
		var elbow := joint.lerp(center, 0.62) - Vector3.UP * 0.058
		var limb := Color("674834")
		var first := STEM + i * (FORK + 2 * RING)
		for k in 4:
			var start := first + k * 9
			if k < 2:
				horizon.append_array(PackedInt32Array([start, start + 18, start + 8]))
			var dir := Vector3(cos(k * PI * 0.5), 0, sin(k * PI * 0.5))
			var side := Vector3(-dir.z, 0, dir.x)
			_face(mesh, joint + dir * 0.021, joint + side * 0.021, elbow + dir * 0.012, limb)
			_face(mesh, joint + side * 0.021, elbow + side * 0.012, elbow + dir * 0.012, limb)
			_face(mesh, elbow + dir * 0.012, elbow + side * 0.012, center, limb)
		for layer in 2:
			var pivot := center
			var span := radius
			if layer == 1:
				pivot += Vector3(-sin(angle), -0.32 + 0.55 * cos(i * 4.1), cos(angle)) * radius * 0.82
				span *= 0.74
			var upper := pivot + Vector3(0.38 * sin(angle), 0.78, 0.29 * cos(angle)) * span
			var lower := pivot + Vector3(-0.21, -0.71, 0.12) * span
			var ring := PackedVector3Array()
			for j in 6:
				var a := j * TAU / 6 + angle + layer * 0.49
				if layer == 0:
					a = (j / 3) * PI + (j % 3) * PI * 0.25 + angle
				var ray := Vector3(cos(a), 0.035 + 0.17 * sin(2.31 * a + i), sin(a))
				ring.append(pivot + ray * span * (0.98 + 0.16 * sin(a * 3.0 + i)))
			for j in 6:
				var next := (j + 1) % 6
				var base := first + FORK + layer * RING + j * WEDGE
				if (layer == 0 and j % 3 != 1) or (layer == 1 and j % 2 == 0):
					var end := base + WEDGE if layer == 1 or j % 3 == 0 else base
					horizon.append_array(PackedInt32Array([base, end + 1, base + 2, end + 3, base + 4, base + 5]))
				var shade := Color("436b42").lerp(Color("92a740"), 0.51 + sin(j * 4.2 + angle) * 0.24)
				_face(mesh, ring[j], ring[next], upper, shade)
				_face(mesh, ring[next], ring[j], lower, Color("38583a"))
	mesh.generate_normals()
	var data := mesh.commit_to_arrays()
	var full := PackedInt32Array()
	full.resize(data[Mesh.ARRAY_VERTEX].size())
	for i in full.size():
		full[i] = i
	data[Mesh.ARRAY_INDEX] = full
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data, [], {0.016: horizon})
	result.surface_set_material(0, material)
	return result
