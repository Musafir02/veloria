extends Node3D

const Valley := preload("res://world/valley.gd")
const Pieces := preload("res://world/pieces.gd")
var rng := RandomNumberGenerator.new()

func build(land: Valley) -> void:
	rng.seed = 250
	for row in range(-2, 3):
		for col in range(-2, 3):
			var grove := Pieces.new()
			add_child(grove)
			grove.blob.radial_segments = 6
			grove.blob.rings = 2
			grove.tube.radial_segments = 6
			if col == 0 and row == 0:
				_tree(grove, Vector3(-7, land.height_at(-7, -3), -3), 7.5, false)
				_tree(grove, Vector3(10, land.height_at(10, -6), -6), 5, true)
			for i in 62:
				var x := col * 100 + rng.randf_range(-50, 50)
				var z := row * 100 + rng.randf_range(-50, 50)
				var p := Vector2(x, z)
				var h := land.height_at(x, z)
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
					grove.pillar(point, width * 0.44, width * 0.86, Color("758079"))
					grove.put(grove.blob, point, Vector3(1.4, 1.18, 1.17) * width, Color("959883"))
				elif land.noise.get_noise_2d(x * 1.9, z * 1.9) > -0.11:
					_tree(grove, point, rng.randf_range(3.1, 7.6), rng.randf() < 0.14)
			grove.finish(275)

func _tree(grove: Pieces, base: Vector3, h: float, gold: bool) -> void:
	var bark := Color("69402a")
	grove.pillar(base + Vector3.UP * h * 0.35, 0.065 * h, h * 1.14, bark)
	var tint := Color("d38022") if gold else Color("287148")
	for i in 6:
		var angle := i * 2.4 + h
		var radial := Vector3(cos(angle), 0, sin(angle))
		var offset := radial * 0.36 + Vector3.UP * (0.82 + 0.06 * i)
		if i == 5:
			offset = Vector3.UP * 1.29
		var top := base + offset * h
		var branch := base + Vector3.UP * h * 0.47
		if i < 3:
			grove.put(grove.tube, (branch + top) / 2, Vector3(0.068, 0.65, 0.068) * h, bark, Basis(Quaternion(Vector3.UP, (top - branch).normalized())))
		var color := tint.lerp(Color("ffcb45") if gold else Color("9cce3d"), i * 0.165)
		grove.put(grove.blob, top, Vector3(0.94, 0.68, 0.87) * h, color)
		if i == 2 or i == 4:
			grove.put(grove.blob, top + (0.24 * radial + Vector3.UP * 0.14) * h, Vector3(0.59, 0.43, 0.5) * h, color.lightened(0.06))
