extends Node3D

const Pieces := preload("res://world/pieces.gd")

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 98
	var mountains := SurfaceTool.new()
	mountains.begin(Mesh.PRIMITIVE_TRIANGLES)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.008
	noise.fractal_octaves = 2
	for layer in 2:
		for i in 451:
			var dir := Vector2.from_angle(TAU * i / 450)
			var sample := dir * 410
			var h := 75 + layer * 44 + noise.get_noise_2d(sample.x, sample.y + layer * 100) * 90
			for j in 8:
				var t := j / 7.0
				var r := 305 + 97 * layer + 92 * t + noise.get_noise_2d(sample.y, sample.x + 61 * t) * 29
				var y := -9 + h * t
				var color := Color("447c82").lerp(Color("7e90ac"), t)
				if y > 108 + noise.get_noise_2d(sample.x, sample.y + 160) * 20:
					color = Color("f2faff")
				mountains.set_color(color.srgb_to_linear())
				mountains.add_vertex(Vector3(dir.x * r, y, dir.y * r))
				if i < 450 and j < 7:
					var a := (layer * 451 + i) * 8 + j
					for idx in [a, a + 1, a + 8, a + 8, a + 1, a + 9]:
						mountains.add_index(idx)
	mountains.generate_normals()
	var peaks := MeshInstance3D.new()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	peaks.material_override = material
	peaks.mesh = mountains.commit()
	peaks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(peaks)
	var clouds := Pieces.new()
	add_child(clouds)
	for i in 38:
		var angle := i * 2.4
		var center := Vector3(cos(angle) * 345, rng.randf_range(83, 218), sin(angle) * 345)
		for j in 9:
			var offset := Vector3(rng.randf_range(-58, 58), 0, rng.randf_range(-15, 15))
			var h := rng.randf_range(12, 45) * (1 - absf(offset.x) / 88)
			clouds.put(clouds.blob, center + offset + Vector3.UP * h * 0.37, Vector3(59, h, 46), Color.WHITE)
	clouds.finish(0, false)
