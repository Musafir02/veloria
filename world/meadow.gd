extends Node3D

const STONE := Color("c5b594")
const EDGE := Color("887c68")
const RADIUS := 48
var rng := RandomNumberGenerator.new()
var materials := {}
var block := BoxMesh.new()
var crown := SphereMesh.new()

func _ready() -> void:
	rng.seed = 1415
	crown.radial_segments = 9
	crown.rings = 4
	_ground()
	_gate()
	_flowers()
	for point in [Vector2(-6, -5), Vector2(8, -9), Vector2(-12, -18), Vector2(4, 9), Vector2(-9, 5)]:
		_tree(point.x, point.y)
	for i in 32:
		var p := Vector2.from_angle(i * 2.4) * rng.randf_range(19, 39)
		_tree(p.x, p.y)
	for i in 36:
		var p := Vector2.from_angle(i * 2.4) * rng.randf_range(95, 165)
		var peak := CylinderMesh.new()
		peak.radial_segments = 7
		peak.bottom_radius = 1
		peak.top_radius = rng.randf_range(0.04, 0.35)
		peak.height = 1
		_prop(peak, Vector3(p.x, -6, p.y), Vector3(42, rng.randf_range(36, 98), 39), Color("528596"))
	_prop(block, Vector3(0, -3, 0), Vector3(400, 0.4, 400), Color("35b1bb"))
	for i in 4:
		_prop(block, Vector3(5, 0.15 + i * 0.1, -3 - i * 2), Vector3(2, 0.65 + i * 0.2, 1.7), STONE, true)

func _height(x: float, z: float) -> float:
	var distance := Vector2(x, z).length()
	var hills := 1.7 * sin(x * 0.19) + 1.1 * cos(z * 0.26)
	return hills * smoothstep(12, 27, distance) - 8 * smoothstep(39, 48, distance)

func _ground() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var width := RADIUS * 2 + 1
	for z in range(-RADIUS, RADIUS + 1):
		for x in range(-RADIUS, RADIUS + 1):
			var y := _height(x, z)
			var path := absf(x - _trail(z))
			var grass := Color("73ac47").lerp(Color("b4ce54"), 0.5 + 0.45 * cos(x * 0.6 + z * 0.28))
			var color := Color("e6c589").lerp(grass, smoothstep(1.1, 2.5, path))
			surface.set_color(color.lerp(Color("edd4a0"), smoothstep(39, 43, Vector2(x, z).length())))
			surface.add_vertex(Vector3(x, y, z))
			if x < RADIUS and z < RADIUS:
				var a := (z + RADIUS) * width + x + RADIUS
				for index in [a, a + 1, a + width, a + 1, a + width + 1, a + width]:
					surface.add_index(index)
	surface.generate_normals()
	var ground := MeshInstance3D.new()
	ground.mesh = surface.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	ground.material_override = mat
	add_child(ground)
	ground.create_trimesh_collision()

func _prop(mesh: Mesh, point: Vector3, dimensions: Vector3, color: Color, solid := false) -> void:
	if not materials.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		materials[color] = material
	var model := MeshInstance3D.new()
	model.mesh = mesh
	model.position = point
	model.scale = dimensions
	model.material_override = materials[color]
	add_child(model)
	if solid:
		var body := StaticBody3D.new()
		var collider := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = dimensions
		collider.shape = shape
		body.position = point
		body.add_child(collider)
		add_child(body)

func _tree(x: float, z: float) -> void:
	var base := Vector3(x, _height(x, z), z)
	var height := rng.randf_range(3.5, 6)
	_prop(block, base + Vector3.UP * (height * 0.45), Vector3(0.62, height + 0.5, 0.62), Color("815337"), true)
	var autumn := rng.randf() < 0.22
	for i in 4:
		var offset := Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * height * 0.29
		var tint := Color("e58c2d") if autumn else Color("368651")
		if i == 3:
			offset = Vector3.UP * height * 0.31
			tint = Color("ffc34a") if autumn else Color("7cb941")
		_prop(crown, base + offset + Vector3.UP * height, Vector3(0.88, 0.68, 0.86) * height, tint)

func _gate() -> void:
	for side in [-1, 1]:
		var base := Vector3(side * 2.8, 0, -12)
		_prop(block, base + Vector3.UP * 2.5, Vector3(1.2, 5, 1.3), STONE, true)
		for y in [0.35, 4.6]:
			_prop(block, base + Vector3.UP * y, Vector3(1.65, 0.72, 1.65), EDGE, true)
		_prop(block, base + Vector3(0, 3.4, 0.67), Vector3(0.72, 2.2, 0.08), Color("137b80"))
	_prop(block, Vector3(0, 5.3, -12), Vector3(7.8, 0.7, 1.55), STONE, true)
	_prop(block, Vector3(0, 5.8, -12), Vector3(8.2, 0.3, 1.9), EDGE, true)


func _trail(z: float) -> float:
	return 1.6 * sin(z * 0.19)

func _flowers() -> void:
	var flower := SphereMesh.new()
	flower.radial_segments = 5
	flower.rings = 2
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	flower.material = mat
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = flower
	batch.instance_count = 1600
	for group in 80:
		var center := Vector2(rng.randf_range(-18, 18), rng.randf_range(-22, 15))
		var color: Color = [Color("ffe5ad"), Color("ffb329"), Color("a899ff")][group % 3]
		for j in 20:
			var p := center + Vector2.from_angle(rng.randf_range(0, TAU)) * rng.randf_range(0, 2.5)
			if absf(p.x - _trail(p.y)) < 2:
				p.x = _trail(p.y) + signf(p.x - _trail(p.y)) * rng.randf_range(2, 3.4)
			var point := Vector3(p.x, _height(p.x, p.y) + 0.035, p.y)
			var scale_factor := rng.randf_range(0.08, 0.19)
			batch.set_instance_transform(group * 20 + j, Transform3D(Basis.IDENTITY.scaled(Vector3(1, 1.35, 1) * scale_factor), point))
			batch.set_instance_color(group * 20 + j, color)
	var field := MultiMeshInstance3D.new()
	field.multimesh = batch
	field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(field)
