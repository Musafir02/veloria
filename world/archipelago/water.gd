extends Node3D

const Terrain := preload("res://world/archipelago/terrain.gd")
const LAKE := Rect2(608, 1720, 464, 390)
const RIVER_LEVELS := [27.0, 21.0, 16.0, 12.0, 7.0, 3.0, 0.05]

var land: Terrain
var spine: PackedVector3Array
var surface := ShaderMaterial.new()
var materials: Array[ShaderMaterial] = []
var elapsed := 99.0
var splash := Vector2.ZERO
var swimmer := Vector2(-10000, -10000)

func build(terrain: Terrain) -> void:
	land = terrain
	surface.shader = preload("res://world/archipelago/water.gdshader")
	var depth := Image.create_empty(513, 513, false, Image.FORMAT_RF)
	for z in 513:
		for x in 513:
			var y := land.height_at(x * Terrain.SPACING * 4, z * Terrain.SPACING * 4)
			depth.set_pixel(x, z, Color(y, 0, 0))
	surface.set_shader_parameter("heightfield", ImageTexture.create_from_image(depth))
	var ocean := PlaneMesh.new()
	ocean.size = Vector2(5800, 5800)
	_add_surface(ocean, Vector3(2000, 0, 2000), false)
	var lake := PlaneMesh.new()
	lake.size = LAKE.size
	_add_surface(lake, Vector3(LAKE.get_center().x, 27, LAKE.get_center().y), true)

	for index in land.river.size():
		var point: Array = land.river[index]
		spine.append(Vector3(point[0], RIVER_LEVELS[index], point[1]))
	# Keep the visible ribbon and gameplay water query on the same centerline and bank widths.
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(spine.size() - 1):
		var a := spine[i]
		var b := spine[i + 1]
		var across := (b - a).cross(Vector3.UP).normalized() * _bank_width(i)
		var corners := [a - across, a + across, b - across, b + across]
		for vertex in [0, 2, 1, 1, 2, 3]:
			mesh.set_normal(Vector3.UP)
			mesh.add_vertex(corners[vertex])
	_add_surface(mesh.commit(), Vector3.ZERO, true)

func splash_at(at: Vector2) -> void:
	splash = at
	elapsed = 0.0

func update(delta: float, hero: CharacterBody3D) -> void:
	elapsed += delta
	if elapsed > 2.2 and not hero.swimming and swimmer.x < 0:
		return
	swimmer = Vector2(hero.position.x, hero.position.z) if hero.swimming else Vector2(-10000, -10000)
	for material: ShaderMaterial in materials:
		material.set_shader_parameter("swimmer", swimmer)
		material.set_shader_parameter("splash_center", splash)
		material.set_shader_parameter("splash_age", elapsed)

func surface_at(at: Vector2) -> float:
	var altitude := land.height_at(at.x, at.y)
	if LAKE.has_point(at) and altitude < 27.0:
		return 27.0
	if at.x > 580 and at.x < 910 and at.y >= 2040 and at.y < 2770:
		var level := -INF
		for i in range(spine.size() - 1):
			var a := Vector2(spine[i].x, spine[i].z)
			var b := Vector2(spine[i + 1].x, spine[i + 1].z)
			var delta := b - a
			var t := (at - a).dot(delta) / delta.length_squared()
			if t >= 0.0 and t <= 1.0 and at.distance_squared_to(a + delta * t) <= pow(_bank_width(i), 2):
				level = maxf(level, lerpf(spine[i].y, spine[i + 1].y, t))
		if altitude < level:
			return level
	return 0.0

func _bank_width(segment: int) -> float:
	return 16.0 if segment < 4 else 21.0

func _add_surface(mesh: Mesh, at: Vector3, fresh: bool) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	var material := surface.duplicate() as ShaderMaterial
	material.set_shader_parameter("freshwater", fresh)
	instance.material_override = material
	materials.append(material)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
