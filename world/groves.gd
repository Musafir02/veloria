extends Node3D

const Valley := preload("res://world/valley.gd")
const Pieces := preload("res://world/pieces.gd")
var rng := RandomNumberGenerator.new()
var canopy := SphereMesh.new()
var distant := SphereMesh.new()
var fringe := QuadMesh.new()
var bark := ShaderMaterial.new()
const Atlas := preload("res://world/atlas.gd")
const CELL := 50
var terrain: Valley
var trees := {}
var chunks := {}
var pending: Array[Vector2i] = []
var anchor := Vector2i.MAX
var hero: Node3D
var pine := CylinderMesh.new()
var palm := SphereMesh.new()
var branch_mesh := CylinderMesh.new()


func _foliage(cards: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://world/leaves.gdshader")
	mat.set_shader_parameter("brush", preload("res://assets/nature/brush.png"))
	mat.set_shader_parameter("leaves", preload("res://assets/nature/leaves.png"))
	mat.set_shader_parameter("fringe", cards)
	return mat


func build(land: Valley, explorer: Node3D) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	terrain = land
	hero = explorer
	pine.top_radius = 0.04
	pine.radial_segments = 9
	pine.height = 1
	pine.material = _foliage(false)
	palm.radial_segments = 8
	palm.rings = 3
	palm.material = pine.material
	branch_mesh.height = 1
	branch_mesh.radial_segments = 8
	branch_mesh.top_radius = 0.22
	branch_mesh.material = bark
	canopy.radial_segments = 8 if OS.has_feature("mobile") else 10
	canopy.rings = 4 if OS.has_feature("mobile") else 5
	canopy.material = _foliage(false)
	distant.radial_segments = 6
	distant.rings = 2
	distant.material = canopy.material
	fringe.material = _foliage(true)
	bark.shader = preload("res://world/bark.gdshader")
	bark.set_shader_parameter("brush", preload("res://assets/nature/brush.png"))
	rng.seed = 250
	_register(land.ISLET, 9.8, true)
	_register(Atlas.TREE, 19.0, false)
	preload("res://world/botanical.gd").new().build(self,land)
	for i in 130:
		var slope := Vector2(rng.randf_range(-115, 143), rng.randf_range(-175, -96))
		if _suitable(slope, terrain.height_at(slope.x, slope.y)) and absf(slope.x + 58) > 11:
			_register(slope, rng.randf_range(3.6, 6.9), i % 9 == 0)
	for i in 4300:
		var p := Vector2(rng.randf_range(-340, 340), rng.randf_range(-337, 367))
		var h := terrain.height_at(p.x, p.y)
		if not _suitable(p, h):
			continue
		var forest := Atlas.region(p) == 2
		var density := land.noise.get_noise_2d(p.x * 1.9, p.y * 1.9)
		if i % 6 == 0:
			_register(p, -rng.randf_range(0.55, 2.6), false)
		elif forest or density > -0.13:
			var size := rng.randf_range(6.2, 13.0) if forest else rng.randf_range(3.2, 7.4)
			_register(p, size, rng.randf() < 0.12)
	_refresh()
	for i in mini(9, pending.size()):
		_load(pending.pop_front())


func _suitable(p: Vector2, y: float) -> bool:
	for ford: float in [Valley.WEST_FORD, Valley.EAST_FORD]:
		if absf(p.x - ford) < 4 and absf(p.y - terrain.river(ford)) < 24:
			return false
	if y < 0.9 or terrain.path_distance(p.x, p.y) < 4.8:
		return false
	if absf(p.x) < 32 and p.y > -52 and p.y < 10:
		return false
	if absf(p.x) < 13 and p.y > -98 and p.y < 9:
		return false
	if p.distance_to(Atlas.VAULT) < 19 or p.distance_to(Vector2(58, 85)) < 10:
		return false
	if p.y < -197 and absf(p.x - terrain.snow_trail(p.y)) < 4:
		return false
	if p.distance_to(Valley.FORT) < 24 or p.distance_to(Valley.ISLET) < 10 or p.distance_to(Valley.DOCK) < 6:
		return false
	if p.distance_to(Atlas.FROZEN) < 19 or p.distance_to(Atlas.CANYON) < 23 or p.distance_to(Atlas.TREE) < 14:
		return false
	if absf(terrain.height_at(p.x + 1, p.y) - y) > 0.63 or absf(terrain.height_at(p.x, p.y + 1) - y) > 0.63:
		return false
	for sites in [Atlas.HOUSES, Atlas.TEMPLES, Atlas.CAVES, Atlas.FALLS, Atlas.VIEWS]:
		for site: Vector2 in sites:
			if p.distance_squared_to(site) < 100:
				return false
	return true


func _register(p: Vector2, h: float, gold: bool) -> void:
	var key := Vector2i((p / CELL).floor())
	var point := Vector3(p.x, terrain.height_at(p.x, p.y), p.y)
	terrain.shade_ground(point, absf(h) * 0.81)
	if not trees.has(key):
		trees[key] = []
	trees[key].append([point, h, gold])


func _process(_delta: float) -> void:
	_refresh()
	if not pending.is_empty():
		_load(pending.pop_front())


func _refresh() -> void:
	var cell := Vector2i(floori(hero.position.x / CELL), floori(hero.position.z / CELL))
	if absf(hero.position.x) < 32 and hero.position.z > -100 and hero.position.z < 12:
		cell = Vector2i(0,-1)
	if cell == anchor:
		return
	anchor = cell
	pending.clear()
	for key: Vector2i in chunks.keys():
		if (key - cell).length_squared() > 30:
			chunks[key].queue_free()
			chunks.erase(key)
	for key: Vector2i in trees:
		if (key - cell).length_squared() <= 25 and not chunks.has(key):
			pending.append(key)
	pending.sort_custom(func(a, b): return (a - cell).length_squared() < (b - cell).length_squared())


func _load(key: Vector2i) -> void:
	var grove := Pieces.new()
	add_child(grove)
	chunks[key] = grove
	grove.tube.radial_segments = 8
	grove.tube.material = bark
	for data: Array in trees[key]:
		var point: Vector3 = data[0]
		var h: float = data[1]
		var region := Atlas.region(Vector2(point.x, point.z))
		if h < 0:
			var width := -h
			grove.barrier(point, Vector3(1.0, 0.83, 1.0) * width)
			grove.put(grove.blob, point, Vector3(1.4, 1.18, 1.17) * width, Color("74857b"))
			grove.put(
				grove.blob, point + Vector3.UP * width * 0.36, Vector3(1.2, 0.61, 0.93) * width, Color("668649")
			)
		elif region == 6:
			grove.pillar(point + Vector3.UP * h * 0.33, 0.042 * h, h, Color("604039"))
			for layer in 4:
				var size := Vector3(0.69 - layer * 0.11, 0.57, 0.69 - layer * 0.11) * h
				var at := point + Vector3.UP * h * (0.49 + layer * 0.18)
				grove.put(pine, at, size, Color("1e5157"))
				grove.put(pine, at + Vector3.UP * h * 0.073, size * 0.91, Color("e1f3fc"))
		elif region == 7:
			grove.pillar(point + Vector3.UP * h * 0.46, 0.033 * h, h * 1.12, Color("a16a47"))
			for j in 10:
				var axis := Basis(Vector3.UP, j * 2.4) * Basis(Vector3.RIGHT, 0.4 * sin(j * 4.0))
				grove.put(
					palm,
					point + Vector3.UP * h + axis.z * h * 0.21,
					Vector3(0.15, 0.046, 0.64) * h,
					Color("49904f"),
					axis
				)
				if j < 3:
					grove.put(
						grove.blob,
						point + Vector3.UP * h * 0.905 + axis.z * 0.17,
						Vector3.ONE * 0.32,
						Color("935331")
					)
		else:
			_tree(grove, point, h, data[2])
	# Batch both crown resolutions from the same CPU transforms.
	if grove.groups.has(canopy):
		grove.groups[distant] = grove.groups[canopy]
	grove.finish(255, true, fringe)
	var lod := 66 if OS.has_feature("mobile") else 98
	for model in grove.get_children():
		if not model is MultiMeshInstance3D:
			continue
		var mesh: Mesh = model.multimesh.mesh
		if mesh == canopy:
			model.visibility_range_end = lod
		elif mesh == distant:
			model.visibility_range_begin = lod
			model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif mesh == fringe and OS.has_feature("mobile"):
			model.visibility_range_end = 74
		elif mesh == branch_mesh:
			model.visibility_range_end = lod + 18


func _tree(grove: Pieces, base: Vector3, h: float, gold: bool) -> void:
	var wood := Color("684235")
	var trunk := Vector3.UP * h * 0.37
	grove.pillar(base + trunk, 0.061 * h, h * 1.08, wood)
	var low := Color("b95522") if gold else Color("0d6557")
	var high := Color("ffcb37") if gold else Color("86c95a")
	var spread := 1.05 + 0.29 * sin(base.x)
	var lean := Vector3(sin(base.z),0,cos(base.x))*0.15
	for i in 6:
		var angle := i * 2.4 + h
		var radial := Vector3(cos(angle), 0, sin(angle))
		var offset := radial * 0.43 * spread + lean + Vector3.UP * (0.68 + 0.093 * i + 0.082 * sin(angle))
		if i == 5:
			offset = Vector3.UP * 1.16 + lean*1.4
		var top := base + offset * h
		var limb := top - base - trunk
		if i < 4:
			var axis := Basis(Quaternion(Vector3.UP, limb.normalized()))
			grove.put(
				branch_mesh, base + trunk + limb * 0.5, Vector3(0.063 * h, limb.length(), 0.063 * h), wood, axis
			)
		var tint := low.lerp(high, 0.12 + i * 0.159)
		var axes := Basis(Vector3.UP, angle) * Basis(Vector3.FORWARD, 0.22 * sin(angle))
		grove.put(canopy, top, Vector3((1.00 + 0.13*sin(angle)) * spread, 0.56 + 0.12*cos(angle), 0.96) * h, tint, axes)
		if h > 8:
			var root := radial * h * 0.28 - Vector3.UP * 0.14 * h
			grove.put(
				branch_mesh,
				base + Vector3.UP * h * 0.12 + root * 0.5,
				Vector3(0.105 * h, root.length(), 0.105 * h),
				wood,
				Basis(Quaternion(Vector3.UP, root.normalized()))
			)
			var vine := top + radial * h * 0.27
			grove.put(branch_mesh, vine - Vector3.UP * 0.27 * h, Vector3(0.065, 0.59 * h, 0.065), Color("345c39"))
		for j in 6 if OS.has_feature("mobile") else 9:
			var a := j * 2.4 + angle
			var side := Vector3(cos(a), 0, sin(a))
			var up := 0.18 * sin(j * 7.4)
			var center := top + (side * 0.406 * spread + Vector3.UP * up) * h
			var facing := Basis.looking_at(-side - Vector3.UP * (0.44 + up), Vector3.UP)
			grove.put(fringe, center, Vector3(0.59, 0.47, 1) * h, tint.lightened(0.04), facing)
