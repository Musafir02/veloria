extends Node3D

const Valley := preload("res://world/valley.gd")
const Pieces := preload("res://world/pieces.gd")
var rng := RandomNumberGenerator.new()
var canopy := SphereMesh.new()
var fringe := QuadMesh.new()
var bark := ShaderMaterial.new()
var terrain: Valley

func _foliage(cards: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://world/leaves.gdshader")
	mat.set_shader_parameter("brush", preload("res://assets/nature/brush.png"))
	mat.set_shader_parameter("leaves", preload("res://assets/nature/leaves.png"))
	mat.set_shader_parameter("fringe", cards)
	return mat

func build(land: Valley) -> void:
	terrain = land
	canopy.radial_segments = 6
	canopy.rings = 2
	canopy.material = _foliage(false)
	fringe.material = _foliage(true)
	bark.shader = preload("res://world/bark.gdshader")
	bark.set_shader_parameter("brush", preload("res://assets/nature/brush.png"))
	rng.seed = 250
	for row in range(-2, 3):
		for col in range(-2, 3):
			var grove := Pieces.new()
			add_child(grove)
			grove.blob.radial_segments = 6
			grove.blob.rings = 2
			grove.tube.radial_segments = 6
			grove.tube.material = bark
			if col == -1 and row == -1:
				_tree(grove, Vector3(land.ISLET.x, 1.9, land.ISLET.y), 8.4, true)
			if col == 0 and row == 0:
				_tree(grove, Vector3(-7, land.height_at(-7, -3), -3), 7.5, false)
				_tree(grove, Vector3(10, land.height_at(10, -6), -6), 5, true)
			for i in 62:
				var x := col * 100 + rng.randf_range(-50, 50)
				var z := row * 100 + rng.randf_range(-50, 50)
				var p := Vector2(x, z)
				var h := land.height_at(x, z)
				if x > 6 and x < 22 and z > -16 and z < 7:
					continue
				if p.distance_to(land.ISLET) < 10 or p.distance_to(land.DOCK) < 5:
					continue
				if absf(x - land.FALLS.x) < 12 and absf(z - land.FALLS.y) < 10:
					continue
				if h < 1 or land.path_distance(x, z) < 4.8 or p.distance_to(land.MILL) < 10 or p.distance_to(land.FORT) < 22:
					continue
				if absf(land.height_at(x + 1, z) - h) > 0.55 or absf(land.height_at(x, z + 1) - h) > 0.55:
					continue
				if absf(x) < 13 and z > -98 and z < 9:
					continue
				if absf(x) < 31 and z < 0 and z > -50:
					continue
				var point := Vector3(x, h, z)
				if i % 5 == 0:
					var width := rng.randf_range(1, 3)
					terrain.shade_ground(point, width)
					grove.barrier(point, Vector3(1.0, 0.9, 1.0) * width)
					grove.put(grove.blob, point, Vector3(1.4, 1.18, 1.17) * width, Color("959883"))
				elif land.noise.get_noise_2d(x * 1.9, z * 1.9) > -0.11:
					_tree(grove, point, rng.randf_range(3.1, 7.6), rng.randf() < 0.14)
			grove.finish(275, true, fringe)

func _tree(grove: Pieces, base: Vector3, h: float, gold: bool) -> void:
	terrain.shade_ground(base, h * 0.92)
	var wood := Color("71422c")
	var trunk := Vector3.UP * h * 0.37
	grove.pillar(base + trunk, 0.061 * h, h * 1.08, wood)
	var low := Color("ba5516") if gold else Color("125f4c")
	var high := Color("ffcb37") if gold else Color("9acc39")
	var spread := 0.87 + 0.22 * sin(base.x)
	for i in 6:
		var angle := i * 2.4 + h
		var radial := Vector3(cos(angle), 0, sin(angle))
		var offset := radial * 0.38 * spread + Vector3.UP * (0.77 + 0.078 * i)
		if i == 5:
			offset = Vector3.UP * 1.24
		var top := base + offset * h
		var limb := top - base - trunk
		if i < 4:
			var axis := Basis(Quaternion(Vector3.UP, limb.normalized()))
			grove.put(grove.tube, base + trunk + limb * 0.5, Vector3(0.063 * h, limb.length(), 0.063 * h), wood, axis)
		var tint := low.lerp(high, 0.12 + i * 0.159)
		var axes := Basis(Vector3.UP, angle) * Basis(Vector3.FORWARD, 0.22 * sin(angle))
		grove.put(canopy, top, Vector3(0.97 * spread, 0.56, 0.82) * h, tint, axes)
		for j in 7:
			var a := j * 2.4 + angle
			var side := Vector3(cos(a), 0, sin(a))
			var up := 0.18 * sin(j * 7.4)
			var center := top + (side * 0.342 * spread + Vector3.UP * up) * h
			var facing := Basis.looking_at(-side - Vector3.UP * (0.44 + up), Vector3.UP)
			grove.put(fringe, center, Vector3(0.54, 0.41, 1) * h, tint.lightened(0.04), facing)
