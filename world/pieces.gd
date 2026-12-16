extends Node3D

static var dressed_stone: ShaderMaterial
var cube := BoxMesh.new()
var tube := CylinderMesh.new()
var roof := CylinderMesh.new()
var blob := SphereMesh.new()
var groups := {}
var solids := StaticBody3D.new()

func _init() -> void:
	tube.radial_segments = 20
	tube.height = 1
	roof.radial_segments = 20
	roof.height = 1
	roof.top_radius = 0
	blob.radial_segments = 8
	blob.rings = 4
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1
	for mesh in [cube, tube, roof, blob]:
		mesh.material = material
	add_child(solids)

func weathered() -> void:
	if not dressed_stone:
		dressed_stone = ShaderMaterial.new()
		dressed_stone.shader = preload("res://world/masonry.gdshader")
		dressed_stone.set_shader_parameter("brush",preload("res://assets/nature/brush.png"))
	for mesh in [cube,tube,roof]:
		mesh.material = dressed_stone

func beam(a: Vector3, b: Vector3, width: float, color: Color) -> void:
	put(tube,(a+b)*0.5,Vector3(width,a.distance_to(b),width),color,Basis(Quaternion(Vector3.UP,a.direction_to(b))))

func put(mesh: Mesh, point: Vector3, size: Vector3, color: Color, rotation_basis := Basis.IDENTITY) -> void:
	if not groups.has(mesh):
		groups[mesh] = []
	groups[mesh].append([Transform3D(rotation_basis * Basis.from_scale(size), point), color.srgb_to_linear()])

func box(point: Vector3, size: Vector3, color: Color, solid := false, yaw := 0.0) -> void:
	var axes := Basis(Vector3.UP, yaw)
	put(cube, point, size, color, axes)
	if solid:
		barrier(point, size, axes)

func barrier(point: Vector3, size: Vector3, axes := Basis.IDENTITY) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	_collide(point, shape, axes)

func pillar(point: Vector3, radius: float, height: float, color: Color) -> void:
	put(tube, point, Vector3(radius * 2, height, radius * 2), color)
	var shape := CylinderShape3D.new()
	shape.height = height
	shape.radius = radius
	_collide(point, shape, Basis.IDENTITY)

func _collide(point: Vector3, shape: Shape3D, axes: Basis) -> void:
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.transform = Transform3D(axes, point)
	solids.add_child(collider)

func finish(distance := 0.0, shadows := true, detail: Mesh = null) -> void:
	for mesh: Mesh in groups:
		var items: Array = groups[mesh]
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.mesh = mesh
		batch.instance_count = items.size()
		for i in items.size():
			batch.set_instance_transform(i, items[i][0])
			batch.set_instance_color(i, items[i][1])
		var model := MultiMeshInstance3D.new()
		model.multimesh = batch
		if not shadows or mesh == detail:
			model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		model.visibility_range_end = 112.0 if mesh == detail else distance
		add_child(model)
	groups.clear()
