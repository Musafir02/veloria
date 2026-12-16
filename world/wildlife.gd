extends Node3D

const Atlas := preload("res://world/atlas.gd")
const Valley := preload("res://world/valley.gd")
const Pieces := preload("res://world/pieces.gd")
var land: Valley
var hero: CharacterBody3D
var climate: Node3D
var flyers: Array[Node3D] = []
var animals: Array[Node3D] = []
var fish: Array[Node3D] = []
var tracks: Array[MeshInstance3D] = []
var last_step := Vector3.ZERO
var foot := 0
var time := 0.0
var motes := CPUParticles3D.new()
var leaves := CPUParticles3D.new()


func build(scene: Node3D) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	land = scene.land
	hero = scene.get_node("Explorer")
	climate = scene.climate
	for i in 18:
		var body := Node3D.new()
		add_child(body)
		var bird := i < 6
		var scale_factor := 0.51 if bird else 0.079
		var color := Color("392938") if bird else Color("ffb542").lerp(Color("fffcd9"), float(i % 3) * 0.5)
		for side: int in [-1, 1]:
			var wing := Pieces.new()
			body.add_child(wing)
			wing.put(wing.blob, Vector3(side * 0.54, 0, 0), Vector3(1.16, 0.066, 0.42 if bird else 1.36), color)
			wing.put(wing.blob, Vector3(side * 0.77, 0, -0.17), Vector3(0.47, 0.07, 0.26), Color("ffefe4"))
			wing.finish(120, false)
		body.scale = Vector3.ONE * scale_factor
		flyers.append(body)
	for i in 8:
		_animal(i >= 5)
	for i in 21:
		var swimmer := Pieces.new()
		add_child(swimmer)
		swimmer.put(
			swimmer.blob, Vector3.ZERO, Vector3(0.14, 0.22, 0.56), Color("ffab43") if i % 4 == 0 else Color("60c6bc")
		)
		swimmer.put(swimmer.blob, Vector3(0, 0, -0.31), Vector3(0.057, 0.27, 0.18), Color("26818f"))
		swimmer.finish(48, false)
		fish.append(swimmer)
	var print_mesh := SphereMesh.new()
	print_mesh.radius = 0.082
	print_mesh.height = 0.02
	print_mesh.radial_segments = 8
	print_mesh.rings = 2
	var shadow := StandardMaterial3D.new()
	shadow.albedo_color = Color("7999b5")
	print_mesh.material = shadow
	for i in 32:
		var mark := MeshInstance3D.new()
		mark.mesh = print_mesh
		mark.scale.z = 2
		mark.visible = false
		add_child(mark)
		tracks.append(mark)
	_particles(leaves, Color("da9135"), Vector3(0.14, 0.026, 0.084), Vector3(0.58, -0.58, 0.16))
	_particles(motes, Color("e5ff6a"), Vector3.ONE * 0.055, Vector3.UP * 0.15)
	for p: Vector2 in [Vector2(279, 15), Vector2(293, -68)]:
		var current := CPUParticles3D.new()
		_particles(current, Color("d0fff8"), Vector3(0.054, 1.8, 0.054), Vector3.UP * 9.0)
		current.position = Vector3(p.x, land.height_at(p.x, p.y), p.y)
		current.emission_box_extents = Vector3(3.6, 1, 3.6)
		current.initial_velocity_min = 10
		current.initial_velocity_max = 15
		current.spread = 3


func _particles(effect: CPUParticles3D, color: Color, size: Vector3, gravity: Vector3) -> void:
	add_child(effect)
	effect.amount = 58
	effect.lifetime = 6
	effect.gravity = gravity
	effect.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	effect.emission_box_extents = Vector3(11, 2, 11)
	var mesh := SphereMesh.new()
	mesh.radial_segments = 5
	mesh.rings = 2
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if effect != leaves:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 2
	mesh.material = mat
	var arrays := mesh.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in vertices.size():
		vertices[i] *= size
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var shaped := ArrayMesh.new()
	shaped.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	shaped.surface_set_material(0, mat)
	effect.mesh = shaped
	effect.local_coords = false
	effect.angular_velocity_min = 40
	effect.angular_velocity_max = 190
	effect.visibility_range_end = 110
	effect.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _animal(deer: bool) -> void:
	var s := Pieces.new()
	add_child(s)
	var coat := Color("a36035") if deer else Color("e3caaa")
	var at := Vector3.UP * (0.98 if deer else 0.22)
	var head := at + Vector3(0, 0.67, 0.65) if deer else at + Vector3(0, 0.17, 0.19)
	s.put(s.blob, at, Vector3(0.49, 0.65, 1.23) if deer else Vector3(0.32, 0.34, 0.43), coat)
	s.put(s.blob, head, Vector3(0.32, 0.36, 0.53) if deer else Vector3.ONE * 0.24, coat)
	s.put(s.blob, at + Vector3.FORWARD * (0.61 if deer else 0.24), Vector3.ONE * 0.14, Color.WHITE)
	s.beam(at + Vector3.BACK * 0.31, head, 0.3 if deer else 0.12, coat)
	for side: int in [-1, 1]:
		s.put(
			s.blob,
			head + Vector3(side * 0.084, 0.17, 0),
			Vector3(0.065, 0.31, 0.08),
			coat,
			Basis(Vector3.BACK, -side * 0.36)
		)
		s.put(s.blob, head + Vector3(side * 0.095, 0.019, 0.073), Vector3.ONE * 0.039, Color.BLACK)
		if deer:
			var antler := head + Vector3(side * 0.35, 0.6, -0.14)
			s.beam(head, antler, 0.047, Color("5b352a"))
			s.beam(head.lerp(antler, 0.5), antler + Vector3(side * 0.24, -0.17, 0), 0.035, Color("5b352a"))
			for z in [-0.42, 0.42]:
				var leg := at + Vector3(side * 0.16, 0, z)
				s.beam(leg, leg - Vector3.UP, 0.108, coat)
	s.finish(85, false)
	animals.append(s)


func _process(delta: float) -> void:
	time += delta
	var p := Vector2(hero.position.x, hero.position.z)
	var biome := Atlas.region(p)
	leaves.position = hero.position + Vector3.UP * 6
	leaves.emitting = biome in [0, 2, 3] and not climate.sheltered
	motes.position = hero.position + Vector3.UP
	motes.emitting = climate.daylight < 0.35 and biome == 2
	for i in flyers.size():
		var actor := flyers[i]
		var bird := i < 6
		var a := time * (0.2 if bird else 0.78) + i * 2.4
		var center := Vector2(263, 21) if i < 3 else Vector2(-27, -45)
		if not bird:
			center = Vector2(-5, -6) if i % 2 else Vector2(5, -10)
		if center.distance_to(p) > (120 if bird else 34):
			actor.hide()
			continue
		actor.show()
		var spot: Vector2 = center + Vector2.from_angle(a) * (24 if bird else 2.4 + i * 0.11)
		actor.position = Vector3(spot.x, 0, spot.y)
		actor.position.y = (
			(99 if i < 3 else 31) if bird else land.height_at(spot.x, spot.y) + 1.04 + 0.46 * sin(a * 4.0)
		)
		actor.rotation.y = -a
		var flap := 0.42 * sin(a * 21.0) if bird else 0.68 + sin(a * 25) * 0.77
		actor.get_child(0).rotation.z = -flap
		actor.get_child(1).rotation.z = flap
	for i in animals.size():
		var actor := animals[i]
		var deer := i >= 5
		var center := Vector2(-248, -12) if deer else Vector2(-9, -15)
		actor.visible = p.distance_to(center) < 72
		if not actor.visible:
			continue
		var t := time * 0.72 + i * 1.81
		var spot: Vector2 = center + Vector2.from_angle(t * 0.27) * (3 + i * 0.61)
		var hop := maxf(0, sin(t * 3)) * 0.24 if not deer else 0.0
		actor.position = Vector3(spot.x, land.height_at(spot.x, spot.y) + hop, spot.y)
		actor.rotation.y = -t * 0.27
	for i in fish.size():
		var angle := time * 0.5 + i * 0.09
		var spot: Vector2 = Valley.LAKE + Vector2.from_angle(angle) * (7 + sin(i * 4) * 2.7)
		fish[i].position = Vector3(spot.x, -1.65 + 0.73 * sin(i + time), spot.y)
		fish[i].rotation.y = -angle
	if biome == 6 and hero.is_on_floor() and hero.position.distance_to(last_step) > 0.73 and not climate.sheltered:
		last_step = hero.position
		var mark := tracks[foot]
		var axis: Basis = hero.visual.global_basis
		mark.position = last_step + axis.x * (0.12 if foot % 2 else -0.12)
		mark.position.y = land.height_at(mark.position.x, mark.position.z) + 0.014
		mark.rotation.y = hero.visual.rotation.y
		mark.show()
		foot = (foot + 1) % tracks.size()
