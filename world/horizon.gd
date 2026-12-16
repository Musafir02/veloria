extends Node3D
func _ready() -> void:
	var mountains := SurfaceTool.new()
	mountains.begin(Mesh.PRIMITIVE_TRIANGLES)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.009
	noise.fractal_octaves = 2
	for layer in 2:
		for i in 451:
			var dir := Vector2.from_angle(TAU * i / 450)
			var sample := dir * 410
			var ridge := noise.get_noise_2d(sample.x * 5, sample.y * 5)
			var h := 73 + layer * 39 + noise.get_noise_2d(sample.x, sample.y + layer * 100) * 83 + ridge * 20
			for j in 8:
				var t := j / 7.0
				var r := 305 + 97 * layer + 92 * t + noise.get_noise_2d(sample.y, sample.x + 61 * t) * 29
				var y := -9 + h * t + ridge * 9 * t
				var color := Color("26536f").lerp(Color("446691"), t)
				if y > 89 + noise.get_noise_2d(sample.x, sample.y + 160) * 20 + ridge * 12:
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
