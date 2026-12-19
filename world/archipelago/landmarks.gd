extends Node3D

const Oak := preload("res://world/archipelago/oak.gd")
const Terrain := preload("res://world/archipelago/terrain.gd")
const Pieces := preload("res://world/pieces.gd")
const Botanical := preload("res://world/botanical.gd")
const STONE := Color("968979")
const DARK := Color("635951")
const MOSS := Color("777d58")
const TRIM := Color("b7ac94")
const WOOD := Color("76543c")
const METAL := Color("a5aead")
const GOLD := Color("bd9351")

const Plants := preload("res://world/archipelago/plant_meshes.gd")
var land: Terrain
var tree_detail: Oak.Detail
var coast := preload("res://world/archipelago/coastal_sites.gd").new()
var alpine_tree: Mesh
var sanctuaries := preload("res://world/archipelago/sanctuaries.gd").new()
var sites: Dictionary
var crystal: ArrayMesh
var glowing_crystal: ArrayMesh
var rock: ArrayMesh
var mossy_rock: ArrayMesh
var worldroot: Mesh
var far_oak: Mesh
var far_veteran: Mesh
var fir: Mesh
var timber := CylinderMesh.new()
var leaf := SphereMesh.new()
var pending: Array
var camera_tile := Vector2i.MAX

func build(terrain: Terrain, spawn: Vector3) -> void:
	land = terrain
	coast.setup(terrain)
	timber.radial_segments = 9
	timber.top_radius = 0.43
	timber.bottom_radius = 0.5
	timber.height = 1.0
	leaf.radial_segments = 5
	leaf.rings = 2
	var pigment := StandardMaterial3D.new()
	pigment.vertex_color_use_as_albedo = true
	pigment.roughness = 0.96
	timber.material = pigment
	leaf.material = pigment
	alpine_tree = Plants.pine()
	crystal = _faceted([Vector3(0, 0, 0.64), Vector3(0.21, 0.74, 1.0), Vector3(0.53, 1.0, 0.002)], 6)
	glowing_crystal = crystal.duplicate()
	var mineral := ShaderMaterial.new()
	mineral.shader = preload("res://world/archipelago/crystal.gdshader")
	glowing_crystal.surface_set_material(0, mineral)
	rock = _faceted([Vector3(0.13, -0.38, 0.54), Vector3(-0.13, 0.13, 1.0), Vector3(0.17, 0.52, 0.67)], 7)
	mossy_rock = Plants.boulder()
	var lichen := ShaderMaterial.new()
	lichen.shader = preload("res://world/archipelago/landmark_stone.gdshader")
	lichen.set_shader_parameter("relief", preload("res://assets/archipelago/ground_detail.png"))
	lichen.set_shader_parameter("loose_stone", true)
	lichen.set_shader_parameter("brush", preload("res://assets/nature/brush.png"))
	mossy_rock.surface_set_material(0, lichen)
	var botanist := Botanical.new()
	worldroot = Oak.new().build(2)
	far_oak = Plants.distant_tree()
	far_veteran = Plants.distant_tree(true)
	sanctuaries.prepare(terrain, botanist)
	botanist.grove.free()
	botanist.shrubs.free()
	botanist.herbs.free()
	pending = land.landmarks.duplicate()
	pending.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _point(a).distance_squared_to(spawn) < _point(b).distance_squared_to(spawn))
	update(spawn)

func update(at: Vector3) -> void:
	while not pending.is_empty():
		var next: Dictionary = pending[0]
		if _point(next).distance_squared_to(at) > 350.0 * 350.0:
			break
		_make(pending.pop_front())
	if not pending.is_empty():
		_make(pending.pop_front())
	var tile := Vector2i(floori(at.x / 35), floori(at.z / 35))
	if tile != camera_tile:
		camera_tile = tile
		for site: Pieces in sites.values():
			_collision(site, at)

func _collision(site: Pieces, at: Vector3) -> void:
	var nearby := Vector2(site.position.x - at.x, site.position.z - at.z).length_squared() < 220.0 * 220.0
	site.solids.collision_layer = 1 if nearby else 0

func _point(marker: Dictionary) -> Vector3:
	return Vector3(marker.x_m, marker.terrain_y_m, marker.z_m)

func _make(marker: Dictionary) -> void:
	var site := Pieces.new()
	site.name = marker.id + "_" + String(marker.kind)
	site.position = _point(marker)
	site.weathered()
	add_child(site)
	sites[marker.id] = site
	var kind: String = marker.kind
	match kind:
		"giant_sword": _blade(site)
		"giant_statue":
			sanctuaries.monarch(site, worldroot)
			_log(site, Vector2(-10.5, -31.0), Vector2(-6.5, -26.2))
			_log(site, Vector2(9.0, -18.8), Vector2(14.2, -18.1))
			_verge(site, Vector2(1.1, -34.4), 1.56)
			_verge(site, Vector2(9.2, -34), 1.27)
		"floating_islands": _skyfall(site, float(marker.asset_y_m) - site.position.y)
		"cave_entrance":
			sanctuaries.hollow(site, worldroot, glowing_crystal)
			_log(site, Vector2(-11.2, 19.3), Vector2(-6.3, 16.8))
			_verge(site, Vector2(5.7, 24.2), 1.95)
			_verge(site, Vector2(-6.9, 22.0), 1.64)
		"sea_cave": _sea_cave(site)
		"fortress": _fortress(site)
		"shipwreck":
			coast.wreck(site)
			_tree(site, Vector2(-26.5, -19.5), 13.4)
			_tree(site, Vector2(-21.3, -25), 9.4)
			_verge(site, Vector2(-30.6, -11.1), 1.78)
			_verge(site, Vector2(-26.7, -20.0), 1.33)
		"giant_fossil": _fossil(site)
		"ancient_observatory": _observatory(site)
		"giant_tree": _root(site)
		"ancient_portal": _arch(site, Vector3.ZERO, 9.2, 0.7)
		"aqueduct": _aqueduct(site)
		"lighthouse", "watchtower": _tower(site, Vector3.ZERO, 5.0, 23.0, kind == "lighthouse")
		"ruin_maze": _maze(site)
		"ruined_city", "village", "monastery": _settlement(site, kind)
		"submerged_temple", "island_ruins", "coastal_ruins", "shrine": _shrine(site, kind)
		"mountain_viewpoint", "wetland": _lookout(site, kind == "wetland")
	_tree_groups(site)
	site.finish(0.0, true, sanctuaries.roots)
	_collision(site, get_parent().get_node("Explorer").position)

func _tree_groups(site: Pieces) -> void:
	var cells := {}
	var broadleaf := [worldroot, sanctuaries.oak, sanctuaries.veteran]
	var distant := [far_oak, far_veteran]
	var crowns := broadleaf + distant
	for mesh in broadleaf + [fir, alpine_tree]:
		if not mesh or not site.groups.has(mesh):
			continue
		for item in site.groups[mesh]:
			var pose: Transform3D = item[0]
			var key := Vector3i(floori(pose.origin.x / 24.0), int(mesh == sanctuaries.veteran), floori(pose.origin.z / 24.0))
			if not cells.has(key):
				cells[key] = Pieces.new()
				site.add_child(cells[key])
			var cell: Pieces = cells[key]
			if not cell.groups.has(mesh):
				cell.groups[mesh] = []
			cell.groups[mesh].append(item)
			if mesh in broadleaf:
				var proxy := far_veteran if mesh == sanctuaries.veteran else far_oak
				if not cell.groups.has(proxy):
					cell.groups[proxy] = []
				pose.basis = pose.basis.scaled(Vector3.ONE * mesh.get_aabb().end.y)
				cell.groups[proxy].append([pose, item[1]])
		site.groups.erase(mesh)
	for cell: Pieces in cells.values():
		cell.finish()
		var bounds := AABB()
		for node in cell.get_children():
			if node is MultiMeshInstance3D and node.multimesh.mesh in crowns:
				var box: AABB = node.get_aabb()
				bounds = box if not bounds.has_volume() else bounds.merge(box)
		for node in cell.get_children():
			if node is not MultiMeshInstance3D:
				continue
			if tree_detail:
				tree_detail.attach(node)
			var tree: Mesh = node.multimesh.mesh
			if tree in crowns:
				node.custom_aabb = bounds.grow(2.0)
				var handoff := maxf(75.0, bounds.size.y * 6.0)
				if tree in distant:
					node.visibility_range_begin = handoff
					node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				else:
					node.visibility_range_end = handoff
			else:
				node.extra_cull_margin = 0.45

func _grade(site: Pieces, x: float, z: float) -> float:
	return land.height_at(site.position.x + x, site.position.z + z) - site.position.y

func _stone(site: Pieces, p: Vector3, size: Vector3, tint: Color, yaw: float) -> void:
	site.put(mossy_rock, p, size, tint, Basis(Vector3.UP, yaw))

func _verge(site: Pieces, center: Vector2, size: float) -> void:
	# Split stones sit along the bank with leaf clusters growing out of the joints.
	for i in 6:
		var axis := Vector2.from_angle(2.4 * i + center.y)
		var p := center + axis * size * (0.9 if i else 0.0)
		var world := Vector2(site.position.x, site.position.z) + p
		if land.trail_at(world.x, world.y) > 0.27:
			continue
		var base := Vector3(p.x, land.surface_height_at(world.x, world.y) - site.position.y, p.y)
		var width := size * (1.0 if i == 0 else 0.26 + 0.13 * sin(3.8 * i))
		_stone(site, base - Vector3.UP * width * 0.07, Vector3(width * 1.1, width * 0.92, width),
			STONE.lerp(Color("80847a"), 0.42), center.x + i)
		if i > 0:
			var scale := (0.56 + 0.18 * cos(i * 5.3)) / sanctuaries.fern.get_aabb().end.y
			site.put(sanctuaries.fern, base, Vector3.ONE * scale, Color("e9efa6"), Basis(Vector3.UP, i * 1.9))

func _foot(site: Pieces, offset: Vector2) -> Vector3:
	var world := Vector2(site.position.x, site.position.z) + offset
	return Vector3(offset.x, land.surface_height_at(world.x, world.y) - site.position.y, offset.y)

func _log(site: Pieces, a: Vector2, b: Vector2) -> void:
	var start := _foot(site, a) + Vector3.UP * 0.27
	var end := _foot(site, b) + Vector3.UP * 0.23
	var axis := Basis(Quaternion(Vector3.UP, start.direction_to(end)))
	var size := Vector3(0.78, start.distance_to(end), 0.78)
	site.put(timber, (start + end) * 0.5, size, Color("604232"), axis)
	site.barrier((start + end) * 0.5, size * 0.9, axis)
	for point: Vector3 in [start, end]:
		site.put(timber, point, Vector3(0.59, 0.03, 0.59), Color("d69b5f"), axis)
		site.put(timber, point, Vector3(0.35, 0.038, 0.35), Color("a66c45"), axis)
	for j in 7:
		var join := start.lerp(end, 0.1 + j * 0.125)
		var limb := (Vector3.UP + axis.x * sin(j * 2.7)).normalized()
		if j % 3 == 1:
			var stub := Basis(Quaternion(Vector3.UP, limb))
			var height := 0.68 + 0.23 * sin(j * 1.4)
			site.put(timber, join + limb * height * 0.5, Vector3(0.18, height, 0.18), WOOD, stub)
			site.put(timber, join + limb * height, Vector3(0.124, 0.022, 0.124), Color("c79957"), stub)
		site.put(leaf, join + limb * 0.31, Vector3(0.32, 0.086, 0.61 + 0.16 * sin(j)), MOSS.lerp(Color("78853c"), 0.45 + 0.35 * sin(j)), Basis(Quaternion(Vector3.UP, limb)) * Basis(Vector3.UP, j))
	_verge(site, a, 0.74)

func _remnant(site: Pieces, origin: Vector2, yaw: float) -> void:
	var axes := Basis(Vector3.UP, yaw)
	var along := Vector2(axes.x.x, axes.x.z)
	for j in 7:
		var foot := _foot(site, origin + along * (j * 1.14))
		var rows := 5 if j == 1 else 3 if j < 3 else 2 if j == 3 or j == 6 else 1
		for row in rows:
			var pos := foot + Vector3.UP * (0.15 + row * 0.48) + axes.x * (0.11 * sin(row * 3.7))
			site.box(pos, Vector3(1.12, 0.49, 0.86), STONE.lerp(TRIM, 0.4 + 0.27 * cos(j + row)), true, yaw)
		var cap := foot + Vector3.UP * (rows * 0.48 + 0.014)
		site.box(cap, Vector3(1.16, 0.24, 0.95), MOSS, false, yaw + 0.054 * sin(j * 4.1))
		if j in [0, 2, 4, 6]:
			var offset := origin + along * (j * 1.14) + Vector2(axes.z.x, axes.z.z) * (0.8 + 0.27 * cos(j))
			var chunk := _foot(site, offset)
			site.put(site.cube, chunk, Vector3(0.54, 0.32, 0.47), STONE, axes * Basis(Vector3.FORWARD, 0.33 * cos(j)) * Basis(Vector3.UP, j))
			for chip in 3:
				var scatter := offset + Vector2.from_angle(chip * 2.39 + j) * 0.46
				_stone(site, _foot(site, scatter), Vector3(0.21, 0.15, 0.19) * (1.0 - 0.22 * chip), TRIM, j + chip)
		for k in 3:
			var start := cap + axes.x * (k * 0.34 - 0.36) + axes.z * (0.46 + 0.033 * sin(j * 3.1 + k))
			var length := mini(rows * 3, 3 + (j * 7 + k * 5) % 11)
			for i in length:
				var drop := start - Vector3.UP * i * 0.117 + axes.x * sin(i * 0.72 + k + j) * 0.096
				drop += axes.z * (0.045 + sin(i + j) * 0.028)
				var tint := Color("354d29").lerp(Color("809437"), 0.46 + 0.43 * sin(i + k + j))
				site.put(leaf, drop, Vector3(0.252, 0.164, 0.073) * (1.0 - 0.31 * i / length), tint, axes * Basis(Vector3.BACK, 0.72 if i % 2 else -0.72))
		if j % 2 == 0:
			_verge(site, origin + along * (j * 1.14) + Vector2(axes.z.x, axes.z.z), 0.76)

func _bluff(site: Pieces, origin: Vector2, yaw: float, scale: float) -> void:
	var axes := Basis(Vector3.UP, yaw)
	for i in 8:
		var offset := origin + Vector2(axes.x.x, axes.x.z) * (i - 3.5) * 3.2 * scale
		offset += Vector2(axes.z.x, axes.z.z) * (1.7 * sin(i * 2.35 + yaw) + 0.62 * cos(i * 3.2))
		var foot := _foot(site, offset)
		var rise := (3.8 + 1.13 * sin(i * 4.33) - 0.54 * absf(i - 3.5)) * scale
		var tilt := axes * Basis(Vector3.UP, i * 2.39) * Basis(Vector3.FORWARD, 0.08 + 0.23 * sin(i * 1.78))
		var size := Vector3((3.41 + sin(i * 1.42)) * scale, rise * 1.53, 3.2 * scale)
		site.put(mossy_rock, foot, size, Color("938d87"), tilt)
		site.barrier(foot + Vector3.UP * rise * 0.46, Vector3(4.0 * scale, rise, 4.0 * scale), tilt)
		_verge(site, offset + Vector2(axes.z.x, axes.z.z) * 2.8 * scale, 1.34 * scale)

func _blade(site: Pieces) -> void:
	const SCALE := 0.88
	var rake := Basis(Vector3.UP, -0.16) * Basis(Vector3.BACK, -0.547) * Basis(Vector3.RIGHT, -0.09)
	var sword := sanctuaries.carving(preload("res://assets/archipelago/buried_blade.glb"))
	site.put(sword, Vector3.ZERO, Vector3.ONE * SCALE, Color.WHITE, rake)
	site.barrier(rake * Vector3.UP * 9.0 * SCALE, Vector3(6.75, 26, 1.36) * SCALE, rake)
	site.barrier(rake * Vector3.UP * 23.48 * SCALE, Vector3(14, 1.92, 2.2) * SCALE, rake)
	site.barrier(rake * Vector3.UP * 29.65 * SCALE, Vector3(2.05, 10.8, 1.96) * SCALE, rake)
	# Two lengths of silk stream from the collar below the open ring.
	for i in 2:
		var twist := Basis(Vector3.UP, 0.18 - i * 0.51) * Basis(Vector3.BACK, -0.53 - i * 0.37)
		coast.add_canvas(site, rake * Vector3(0.57, 32.56, 0.45) * SCALE, twist,
			Vector2(15.1 - i * 4.3, 1.35 - i * 0.51) * SCALE, Color("df4224"), true)

	var sentinel := sanctuaries.carving(preload("res://assets/archipelago/meadow_sentinel.glb"))
	# The paired inscriptions face the winding trail. Leave the central fork open.
	for mark: Vector3 in [Vector3(-7.5, 1.28, 7), Vector3(16, 1.49, 16), Vector3(-10, 0.71, 19),
			Vector3(14, 0.47, 25), Vector3(-14, 0.43, 33), Vector3(9, 0.76, -7)]:
		var base := Vector3(mark.x, _grade(site, mark.x, mark.z), mark.z)
		var axes := Basis(Vector3.UP, -signf(mark.x) * 0.44) * Basis(Vector3.BACK, sin(mark.x) * 0.18)
		site.put(sentinel, base, Vector3.ONE * mark.y, Color.WHITE, axes)
		site.barrier(base + axes.y * mark.y * 2.72, Vector3(2.5, 6.2, 1.64) * mark.y, axes)
		_verge(site, Vector2(mark.x + 1.28, mark.z + 0.52), 1.6 * mark.y)
	for i in 17:
		var angle := i * 2.4
		var offset := Vector2.from_angle(angle) * (2.7 + 1.89 * sin(i * 3.86))
		var size := 1.23 + 0.67 * cos(i * 1.45)
		var foot := Vector3(offset.x, _grade(site, offset.x, offset.y) - 0.28, offset.y)
		site.put(sanctuaries.outcrop, foot, Vector3(1.46, 0.82, 0.87) * size, Color("e5dfb7"),
			Basis(Vector3.UP, angle) * Basis(Vector3.BACK, 0.4))
	_bluff(site, Vector2(39, 14), -0.43, 1.22)
	_bluff(site, Vector2(-54, -14), 0.18, 1.84)
	_remnant(site, Vector2(20.4, 33.5), 0.36)
	_tree(site, Vector2(-24, 45), 12.8)
	_tree(site, Vector2(-25, 29), 7.9)
	_tree(site, Vector2(24, 23), 7.8)
	_tree(site, Vector2(-22.4, 58), 17.8, true)
	for offset: Vector2 in [Vector2(-22, 56), Vector2(-18, 56), Vector2(1, 51),
			Vector2(-13, 38), Vector2(16, 31), Vector2(-3, 59), Vector2(3, 63), Vector2(-18.2, 60.8)]:
		_verge(site, offset, 1.6 + 0.56 * sin(offset.x))

func _skyfall(site: Pieces, altitude: float) -> void:
	var stone := ShaderMaterial.new()
	stone.shader = preload("res://world/archipelago/isle.gdshader")
	stone.set_shader_parameter("detail", preload("res://assets/nature/terrain.png"))
	stone.set_shader_parameter("relief", preload("res://assets/archipelago/ground_detail.png"))
	var water := ShaderMaterial.new()
	water.shader = preload("res://world/archipelago/falls.gdshader")
	var banner := sanctuaries.carving(preload("res://assets/archipelago/skyfall_standard.glb"))
	var gate := sanctuaries.carving(preload("res://assets/archipelago/skyfall_gate.glb"))
	_valley_clouds(site, altitude)
	# Offset, drop below the manifest terrace, radius and keel depth. The satellite
	# islands step down toward the valley, clear of the northern snow ridge.
	var shelves := [
		[Vector2.ZERO, 0, 41, 49], [Vector2(-54, -65), 16, 17, 24],
		[Vector2(81, -79), 38, 12, 15], [Vector2(21, 87), 38, 20, 28],
		[Vector2(-82, -6), 77, 18, 26]
	]
	for i in shelves.size():
		var offset: Vector2 = shelves[i][0]
		var top := Vector3(offset.x, altitude - float(shelves[i][1]), offset.y)
		var span := float(shelves[i][2])
		var height := float(shelves[i][3])
		var island := _isle_mass(span, height, i)
		island.surface_set_material(0, stone)
		site.put(island, top, Vector3.ONE, Color.WHITE)
		site._collide(top, island.create_trimesh_shape(), Basis.IDENTITY)
		var gate_base := top + _shelf(-0.24, 0.27) * span
		var scale := span * (0.079 if i == 0 else 0.082)
		var yaw := -1.27 - 0.19 * sin(i * 3.8)
		_sky_gate(site, gate, gate_base, scale, yaw)
		if i == 0:
			site.put(banner, gate_base + Vector3.UP * 3.92 * scale, Vector3.ONE * scale, Color.WHITE,
				Basis(Vector3.UP, yaw))
			for j in 3:
				var plinth := top + _shelf(-0.31, -0.34 + j * 0.19) * span
				var size := 8.1 + 3.5 * sin(2.6 * j)
				site.pillar(plinth + Vector3.UP * size * 0.43, 1.19, size, TRIM)
				site.box(plinth + Vector3.UP * size * 0.94, Vector3(2.78, 0.81, 2.78), STONE)
		_cliff_fins(site, top, span, height, i)
		_terrace_ruins(site, top, span, i)
		if i != 2:
			_cascade(site, water, top, span, height, i)
	_overlook(site, gate)

func _valley_clouds(site: Pieces, altitude: float) -> void:
	var mist := MeshInstance3D.new()
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(670, 490)
	var clouds := ShaderMaterial.new()
	clouds.shader = preload("res://world/archipelago/cloud_bank.gdshader")
	clouds.set_shader_parameter("brush", preload("res://assets/nature/brush.png"))
	mist.mesh = sheet
	mist.name = "ValleyClouds"
	mist.material_override = clouds
	mist.position = Vector3(164, altitude - 135, 89)
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mist.visibility_range_end = 750.0
	site.add_child(mist)

func _cliff_fins(site: Pieces, top: Vector3, span: float, height: float, i: int) -> void:
	# Split basalt fins merge into the taper below each shelf.
	for j in 17:
		var angle := j * TAU / 17.0 + i * 0.24
		var outward := _shelf(0.65 * cos(angle), 1.17 * sin(angle))
		var ledge := top + outward * span * 0.83
		var width := span * (0.11 + 0.056 * sin(j * 3.8 + i))
		_stone(site, ledge - Vector3.UP * 1.67, Vector3(width * 1.5, 2.53, width), MOSS, angle)
		var depth := height * (0.185 + 0.125 * cos(i + j * 2.8))
		var aim := Basis(Vector3.UP, -angle) * Basis(Vector3.BACK, -0.36)
		site.put(sanctuaries.outcrop, ledge - Vector3.UP * depth - outward * depth * 0.41,
			Vector3(width, depth, width * 0.84), Color("869dc0"), aim)
		if j % 5 == 1:
			var chip := top + outward * span * 1.21 - Vector3.UP * depth * 1.5
			site.put(sanctuaries.outcrop, chip, Vector3(0.29, 0.48, 0.29) * width, Color("b1b9c9"), aim)

func _terrace_ruins(site: Pieces, top: Vector3, span: float, i: int) -> void:
	for side: float in [-1.0, 1.0]:
		var ruin := top + _shelf(-0.27, side * 0.66) * span - Vector3.UP * 0.34
		_arch(site, ruin, span * 0.159, side * 0.27 - 1.24)
		for k in 7:
			var angle := (k + 0.5) * 0.39
			var pine_base := top + _shelf(cos(angle) * 0.48, sin(angle) * 0.94 * side) * span
			var tree_size := 4.2 + sin(k * 4.5 + i) * 2.1
			site.put(alpine_tree, pine_base - Vector3.UP * 0.58, Vector3.ONE * tree_size, Color.WHITE,
				Basis(Vector3.UP, angle + i))
		for j in 3:
			var edge := top + _shelf(0.27 - j * 0.22, side * (0.79 + 0.06 * sin(j))) * span - Vector3.UP * 0.48
			var size := 6.52 + 2.32 * sin(j * 1.82 + side + i)
			site.put(alpine_tree, edge, Vector3.ONE * size, Color.WHITE, Basis(Vector3.UP, j))
			var pier := edge - Vector3.BACK * side * 1.6
			site.pillar(pier + Vector3.UP * size * 0.48, 0.61, size, TRIM)
			site.box(pier + Vector3.UP * size, Vector3(1.65, 0.57, 1.65), STONE)

func _overlook(site: Pieces, gate: Mesh) -> void:
	# A thawed pass gives a clear west-to-east view under the broken colonnade.
	_tree(site, Vector2(-183.5, -12.8), 12.7)
	_verge(site, Vector2(-178, 0.3), 1.32)
	_verge(site, Vector2(-173, 1.2), 1.18)
	var overlook := Vector3(-166, _grade(site, -166, -12), -12)
	_sky_gate(site, gate, overlook, 1.08, -1.17)
	for p: Vector2 in [Vector2(-176, -15), Vector2(-165, -19), Vector2(-161, -16),
			Vector2(-157, -6), Vector2(-169, 9), Vector2(-178, 8), Vector2(-184, -11)]:
		_verge(site, p, 2.4)
	fir = Plants.pine(true)
	var ridge := Vector2(-171.1, 4.65)
	var trunk := Vector3(ridge.x, _grade(site, ridge.x, ridge.y) - 0.41, ridge.y)
	site.put(fir, trunk, Vector3(14.2, 15.6, 14.2), Color.WHITE, Basis(Vector3.UP, 1.75))
	for p: Vector2 in [Vector2(-179, -22), Vector2(-165, -22), Vector2(-151, -18),
			Vector2(-136, -13), Vector2(-146, 15), Vector2(-167, 19)]:
		var base := Vector3(p.x, _grade(site, p.x, p.y) - 0.32, p.y)
		site.put(fir, base, Vector3.ONE * (11.5 + 3.4 * sin(p.x)), Color.WHITE, Basis(Vector3.UP, p.x))

	for p: Vector3 in [Vector3(-173.5, 16.3, 14.7), Vector3(-157, 7.9, 4), Vector3(-144, 14.9, 12),
			Vector3(-159, 5.8, -5), Vector3(-149, 9.3, -7), Vector3(-150, 7.3, 19)]:
		var foot := Vector3(p.x, _grade(site, p.x, p.z) - 0.18, p.z)
		site.put(fir, foot, Vector3.ONE * p.y, Color.WHITE, Basis(Vector3.UP, p.z))
		site.barrier(foot + Vector3.UP * p.y * 0.15, Vector3(0.052, 0.3, 0.052) * p.y)
	# An asymmetric broken wall and a rocky shoulder flank the trail.
	for j in 6:
		var z := -8.3 + j * 0.98
		var x := -166.0 + j * 0.36
		var base := Vector3(x, _grade(site, x, z), z)
		for row in (3 if j == 4 else 2 if j < 2 else 1):
			site.box(base + Vector3.UP * (0.18 + row * 0.54), Vector3(1.19, 0.58, 1.01),
				STONE.lerp(TRIM, 0.5 + sin(j + row) * 0.4), true, 0.34)
		if j == 4:
			site.box(base + Vector3.UP * 1.72, Vector3(1.51, 0.32, 1.38), MOSS, false, 0.34)
	for j in 9:
		var x := -174.0 + j * 1.8
		var z := 8.7 + 1.29 * sin(j * 1.9)
		var base := Vector3(x, _grade(site, x, z) - 0.54, z)
		site.put(sanctuaries.outcrop, base, Vector3(2.4, 2.58 + sin(j * 1.6), 2.08),
			Color("dbd4bd"), Basis(Vector3.UP, j))

# The stepped grass shelf rises to the east. Its rim, rocks and ruins share this grade.
func _shelf(x: float, z: float) -> Vector3:
	return Vector3(x, 0.36 * x + 0.096 * z, z)

func _sky_gate(site: Pieces, mesh: Mesh, point: Vector3, size: float, yaw: float) -> void:
	var axes := Basis(Vector3.UP, yaw)
	site.put(mesh, point, Vector3.ONE * size, Color.WHITE, axes)
	for side: float in [-1.0, 1.0]:
		var leg := point + axes * Vector3(2.78 * side, 1.91, 0) * size
		site.barrier(leg, Vector3(1.58, 5.94, 1.73) * size, axes)
	for j in 7:
		var angle := (j + 0.5) * PI / 7.0
		var center := Vector3(2.8 * cos(angle), 4.88 + 2.8 * sin(angle), 0)
		site.barrier(point + axes * center * size, Vector3(1.4, 1.38, 1.64) * size,
			axes * Basis(Vector3.BACK, angle))

func _cascade(site: Pieces, water: Material, top: Vector3, span: float, depth: float, index: int) -> void:
	# The upper lip curls out over the rocks before separating into mist.
	var fall := MeshInstance3D.new()
	var ribbon := QuadMesh.new()
	var length := depth * 1.31
	ribbon.size = Vector2(maxf(3.5, span * 0.126), length)
	ribbon.subdivide_depth = 28
	fall.mesh = ribbon
	fall.material_override = water
	var lip := _shelf(-0.53, -0.14) if index == 0 else _shelf(-0.49, 0.41)
	fall.position = top + lip * span - Vector3.UP * length * 0.5
	fall.rotation.y = -1.45
	fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	site.add_child(fall)

func _isle_mass(span: float, height: float, seed: int) -> ArrayMesh:
	# Broken strata flare toward the grass shelf. Long facets taper into separate stone point clusters.
	var profile := [
		Vector2(-0.98, 0.09), Vector2(-0.71, 0.33), Vector2(-0.53, 0.62),
		Vector2(-0.32, 0.78), Vector2(-0.18, 0.88), Vector2(-0.095, 1.0), Vector2(-0.01, 0.91)
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = 93499 + seed * 173
	const SIDES := 18
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(-1)
	var rings: Array[PackedVector3Array] = []
	var offsets := PackedFloat32Array()
	var scars := PackedFloat32Array()
	for i in SIDES:
		offsets.append(rng.randf_range(0.81, 1.17))
		scars.append(rng.randf_range(-1.0, 1.0))
	for row in profile.size():
		var ring := PackedVector3Array()
		var band: Vector2 = profile[row]
		for i in SIDES:
			var theta := TAU * float(i) / SIDES + 0.24 * seed
			var drift := 0.155 * (1.0 - band.y) * span
			var shake := 1 + 0.055 * sin(row * 2.7 + i * 1.96)
			var radius := span * band.y * offsets[i] * shake
			var point := _shelf(cos(theta) * radius * 0.65 + drift, sin(theta) * radius * 1.17 + drift * 0.45)
			point.y += band.x * height + scars[i] * (0.34 if row == profile.size() - 1 else height * 0.042)
			ring.append(point)
		rings.append(ring)
	for row in range(rings.size() - 1):
		for i in SIDES:
			var next := (i + 1) % SIDES
			var stone := Color("686e67").lerp(Color("aaa097"), 0.40 + 0.27 * scars[i] + 0.055 * row)
			if row == rings.size() - 2:
				stone = stone.lerp(Color("697a51"), 0.44)
			for vertex: Vector3 in [rings[row][i], rings[row][next], rings[row + 1][i],
				rings[row][next], rings[row + 1][next], rings[row + 1][i]]:
				mesh.set_color(stone.srgb_to_linear())
				mesh.add_vertex(vertex)
	for i in SIDES:
		var next := (i + 1) % SIDES
		for vertex: Vector3 in [Vector3.ZERO, rings[-1][i], rings[-1][next]]:
			mesh.set_color(Color("7b934d").lerp(Color("a5ad61"), 0.42 + 0.36 * scars[i]).srgb_to_linear())
			mesh.add_vertex(vertex)
		for vertex: Vector3 in [Vector3(0.155 * span, -height, 0.07 * span), rings[0][next], rings[0][i]]:
			mesh.set_color(Color("5d6765").srgb_to_linear())
			mesh.add_vertex(vertex)
	mesh.generate_normals()
	return mesh.commit()

func _sea_cave(site: Pieces) -> void:
	# Use separate roof and wall meshes with a clear entrance and a floor that follows the hillside.
	var entry := Vector3(0, _grade(site, 0, 8), 8)
	for i in 8:
		var z := entry.z - i * 2.2
		var width := 5.5 + sin(i * 1.8) * 0.59
		var h := 5.1 + sin(i) * 0.45
		var section := Vector3(0, _grade(site, 0, z), z)
		for side: float in [-1.0, 1.0]:
			_stone(site, section + Vector3(side * width, h * 0.38, 0), Vector3(2.75, h * 1.14, 2.43), DARK, i * side)
			site.barrier(section + Vector3(side * width, 2.3, 0), Vector3(2.8, 4.6, 2.8))
			_stone(site, section + Vector3(side * width * 0.77, h * 0.73, -0.3),
				Vector3(2.7, 4.7, 2.7), STONE.lerp(MOSS, 0.33), i * 0.58 * side)
		_stone(site, section + Vector3(0, h * 0.99, -0.6), Vector3(width + 1.8, 3.95, 2.7), STONE, i * 0.32)
		site.barrier(section + Vector3(0, h + 0.7, 0), Vector3(width * 2, 1.6, 2.65))
		var side := -1.0 if i % 2 else 1.0
		for j in range(2, 5):
			site.put(glowing_crystal, section + Vector3(side * (3.6 + j * 0.37), 0.13, j * 0.4 - 0.8),
				Vector3(0.48, 1.05 + 0.18 * i + j * 0.19, 0.48), Color("5ce2ce"),
				Basis(Vector3.FORWARD, side * 0.13 * j))
	site.barrier(Vector3(0, _grade(site, 0, -10) + 2.5, -10), Vector3(11, 6, 2.3))
	_arch(site, entry + Vector3(0, 0, 2.0), 3.8, 0.0)
	for p: Vector2 in [Vector2(-10, 11), Vector2(9, 13), Vector2(11, 6), Vector2(-10, 1), Vector2(8, -4)]:
		var base := Vector3(p.x, _grade(site, p.x, p.y) + 0.74, p.y)
		_stone(site, base, Vector3(4.2, 4.0, 3.0), MOSS.lerp(STONE, 0.65), p.y)
		site.barrier(base, Vector3(4.0, 2.45, 3.1))

func _fortress(site: Pieces) -> void:
	for x: float in [-13, 13]:
		for z: float in [-13, 13]:
			_tower(site, Vector3(x, 0, z), 4.3, 16.0 if z < 0 else 13.3)
	for side: float in [-1.0, 1.0]:
		_wall(site, Vector3(side * 13, 0, -13), Vector3(side * 13, 0, 13), 8.2)
		_wall(site, Vector3(side * 13, 0, 13), Vector3(side * 5, 0, 13), 7.0)
	_wall(site, Vector3(-13, 0, -13), Vector3(13, 0, -13), 8.2)
	_arch(site, Vector3(0, 0, 13), 4.4, 0.0)
	_tower(site, Vector3(0, 0, -4), 5.6, 24.0)
	coast.fortress_details(site)
	_tree(site, Vector2(-13.2, 63.0), 15.6)
	_arch(site, _foot(site, Vector2(-5.8, 53.1)), 2.85, 0.12)
	_bluff(site, Vector2(63.5, 11.3), 0.07, 1.45)
	_bluff(site, Vector2(97.0, 8.0), -0.47, 1.12)
	_bluff(site, Vector2(44.0, 17.5), 0.74, 1.24)
	_verge(site, Vector2(9.4, 62.0), 1.59)
	_verge(site, Vector2(5.2, 71.0), 1.76)
	var flag := _foot(site, Vector2(8.5, 54.6))
	site.put(timber, flag + Vector3.UP * 2.5, Vector3(0.17, 5.6, 0.17), WOOD)
	site.beam(flag + Vector3(-1.92, 4.9, 0), flag + Vector3(0.24, 4.9, 0), 0.14, WOOD)
	coast.add_canvas(site, flag + Vector3(-1.76, 4.87, 0), Basis.IDENTITY, Vector2(1.54, 2.93), Color("234967"), false)
	var last := Vector3.ZERO
	for j in 6:
		var post := _foot(site, Vector2(10.6 + sin(j * 0.61) * 1.7, 42 + j * 3.4))
		var head := post + Vector3.UP * (1.04 + 0.11 * sin(j * 2.53))
		site.put(timber, post + Vector3.UP * 0.45, Vector3(0.21, 1.43, 0.24), WOOD)
		if j > 0:
			var middle := last.lerp(head, 0.5) - Vector3.UP * 0.27
			site.beam(last, middle, 0.062, WOOD)
			site.beam(middle, head, 0.062, WOOD)
		last = head
	_remnant(site, Vector2(6.6, 32.2), -0.73)
	_remnant(site, Vector2(-14.0, 24.2), 0.49)
	_bluff(site, Vector2(32.4, 3.5), -0.95, 1.49)
	_tree(site, Vector2(-12.8, 38), 12.4)
	_tree(site, Vector2(14.5, 32), 9.5)
	_tree(site, Vector2(-9, 30), 10.1)
	_verge(site, Vector2(4.2, 37.0), 1.77)
	_verge(site, Vector2(12.4, 38.7), 2.05)

func _fossil(site: Pieces) -> void:
	for i in 12:
		var z := i * 4.0 - 24.0
		var x := sin(i * 0.32) * 6.0
		var spine := Vector3(x, _grade(site, x, z) + 6.5, z)
		_stone(site, spine, Vector3(2.3, 2.5, 1.9), TRIM, i)
		for side: float in [-1.0, 1.0]:
			var previous := spine
			for section in range(1, 6):
				var angle := section * PI / 8.0
				var tip := spine + Vector3(side * sin(angle) * 5.3, cos(angle) * 5 - 5, section * 0.26)
				site.beam(previous, tip, 0.65 - section * 0.075, TRIM)
				previous = tip

func _observatory(site: Pieces) -> void:
	_tower(site, Vector3.ZERO, 10.0, 6.0)
	site.put(site.blob, Vector3(0, 7.0, 0), Vector3(16, 8.2, 16), METAL)
	_arch(site, Vector3(0, 11.0, 0), 6.3, 0.68)
	site.beam(Vector3(-5, 9, -2), Vector3(6, 15, 3), 1.9, GOLD)

func _root(site: Pieces) -> void:
	_tree(site, Vector2.ZERO, 42.0)
	for i in 7:
		var tip := Vector2.from_angle(i * TAU / 7.0) * (11 + i * 1.65)
		var end := Vector3(tip.x, _grade(site, tip.x, tip.y), tip.y)
		var joint := Vector3(tip.x * 0.44, end.y * 0.52 + 2.0, tip.y * 0.44)
		site.beam(Vector3.UP * 4, joint, 3.3, WOOD)
		site.beam(joint, end, 1.5, WOOD)

func _tree(site: Pieces, offset: Vector2, height: float, framing := false) -> void:
	var base := Vector3(offset.x, _grade(site, offset.x, offset.y) - 0.15, offset.y)
	var model := sanctuaries.veteran if framing else worldroot
	var size := height / model.get_aabb().end.y
	var yaw := 0.53 if framing else 0.3 + offset.x
	site.put(model, base, Vector3(1.46, 1.14 if framing else 1.0, 1.52) * size, Color.WHITE, Basis(Vector3.UP, yaw))
	site.barrier(base + Vector3.UP * height * 0.18, Vector3(0.095, 0.38, 0.095) * height)

func _aqueduct(site: Pieces) -> void:
	for i in range(-3, 4):
		var x := i * 12.5
		_arch(site, Vector3(x, _grade(site, x, 0) * 0.22, 0), 5.3, 0.0)
	for i in range(-4, 5):
		site.box(Vector3(i * 10, 13.0 + i * 0.04, 0), Vector3(10.1, 1.7, 4.5), TRIM, true)

func _maze(site: Pieces) -> void:
	for i in 5:
		var radius := 7.0 + i * 4.4
		var axis := Vector2.from_angle(i * 1.3)
		for edge in 8:
			if edge == (i * 3) % 8 or edge == (i * 3 + 1) % 8:
				continue
			var a := axis.rotated(edge * TAU / 8) * radius
			var b := axis.rotated((edge + 1) * TAU / 8) * radius
			_wall(site, Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), 3.1)

func _settlement(site: Pieces, kind: String) -> void:
	var count := 5 if kind == "village" else 8
	for i in count:
		var p := Vector2.from_angle(i * 2.4) * (7 + i * 2.3)
		var base := Vector3(p.x, _grade(site, p.x, p.y), p.y)
		if kind == "village":
			site.box(base + Vector3.UP * 2.1, Vector3(7, 4.4, 5.3), WOOD, true, 0.3 * i)
			site.put(site.roof, base + Vector3.UP * 5.0, Vector3(9, 3, 7), Color("875235"))
		else:
			_arch(site, base, 2.9 + (i % 3) * 0.36, i * 0.6)
			_wall(site, base + Vector3(3, 0, 0), base + Vector3(3, 0, -5.3), 4.6)
	if kind != "village":
		_tower(site, Vector3.ZERO, 5.3, 14.0 if kind == "monastery" else 18.0)

func _shrine(site: Pieces, kind: String) -> void:
	var size := 8.0 if kind == "submerged_temple" else 4.6
	for i in 3:
		site.put(site.tube, Vector3.UP * (i * 0.62), Vector3(size * (2.35 - i * 0.23), 0.65, size * (2.35 - i * 0.23)), STONE)
	for i in 6:
		var angle := i * TAU / 6.0
		var p := Vector2.from_angle(angle) * size
		var height := 3.0 + (i % 3) * 1.5
		site.pillar(Vector3(p.x, height * 0.5 + 1.45, p.y), 0.55, height, STONE)
	_arch(site, Vector3(0, 1.7, -size * 0.6), size * 0.52, 0.0)

func _lookout(site: Pieces, wet: bool) -> void:
	var length := 16.0 if wet else 7.0
	site.box(Vector3(0, 0.6, length * 0.25), Vector3(3.1, 0.55, length), WOOD if wet else STONE, true)
	for side: float in [-1.0, 1.0]:
		for i in 4:
			site.pillar(Vector3(side * 1.45, 0.9, i * length / 5.0 - length * 0.2), 0.14, 2.3, WOOD if wet else TRIM)
	if wet:
		_bridge(site, Vector2(-29, 28), Vector2(24, 28))

func _bridge(site: Pieces, a: Vector2, b: Vector2) -> void:
	var start := Vector3(a.x, _grade(site, a.x, a.y) + 0.08, a.y)
	var finish := Vector3(b.x, _grade(site, b.x, b.y) + 0.08, b.y)
	var count := ceili(start.distance_to(finish) / 1.05)
	var side := Vector3.UP.cross(start.direction_to(finish)).normalized()
	var previous := start
	for i in count:
		var t := float(i + 1) / count
		var end := start.lerp(finish, t) + Vector3.UP * sin(t * PI) * 0.86
		var center := (previous + end) * 0.5
		var forward := previous.direction_to(end)
		var basis := Basis(side, forward.cross(side).normalized(), forward)
		var size := Vector3(3.7, 0.24, previous.distance_to(end) + 0.028)
		site.put(site.cube, center, size, WOOD.lerp(TRIM, 0.1 + 0.095 * sin(i * 3.1)), basis)
		site.barrier(center, size, basis)
		if i % 5 == 0:
			for direction: float in [-1.0, 1.0]:
				site.beam(center + side * direction * 1.69 - Vector3.UP * 2.7,
					center + side * direction * 1.69 + Vector3.UP * 0.95, 0.26, WOOD)
		previous = end

func _arch(site: Pieces, p: Vector3, radius: float, yaw: float) -> void:
	var axes := Basis(Vector3.UP, yaw)
	var leg := radius * 0.79
	var block := radius * 0.34
	for side: float in [-1.0, 1.0]:
		var base := p + axes * Vector3(side * radius, leg * 0.45, 0)
		site.box(base, Vector3(block * 1.18, leg * 1.17, block * 1.33), STONE, true, yaw)
		for ledge: float in [-0.43, 0.43]:
			site.box(base + Vector3.UP * leg * ledge, Vector3(block * 1.5, block * 0.22, block * 1.55), TRIM, false, yaw)
	for i in 11:
		var angle := PI * i / 10.0
		var point := Vector3(cos(angle) * radius, leg + sin(angle) * radius, 0)
		var wedge := axes * Basis(Vector3.BACK, angle - PI * 0.5)
		var tint := STONE.lerp(TRIM, float((i * 4) % 7) * 0.11)
		site.put(site.cube, p + axes * point, Vector3(radius * 0.35, block, block * 1.3), tint, wedge)
		if i % 2 == 0:
			site.barrier(p + axes * point, Vector3(radius * 0.65, block, block * 1.3), wedge)

func _tower(site: Pieces, p: Vector3, radius: float, height: float, lantern := false) -> void:
	var base := p
	base.y += _grade(site, p.x, p.z)
	site.pillar(base + Vector3.UP * (height * 0.44), radius, height * 1.12, STONE)
	for ring: float in [0.08, 0.52, 0.86, 0.966]:
		site.put(site.tube, base + Vector3.UP * (height * ring), Vector3(radius * 2.13, 0.55, radius * 2.13), TRIM)
	if not lantern:
		for i in 12:
			var yaw := TAU * i / 12.0
			var axes := Basis(Vector3.UP, yaw)
			var outward := axes.z * (radius + 0.045)
			var ledge := base + outward + Vector3.UP * (height * 0.85)
			site.put(site.cube, ledge, Vector3(0.61, 0.89, 0.62), STONE, axes)
			site.put(site.cube, ledge + Vector3.UP * 0.43, Vector3(0.85, 0.23, 0.83), TRIM, axes)
			if i % 2:
				var slit := base + outward + Vector3.UP * (height * 0.69)
				site.put(site.cube, slit, Vector3(0.34, 1.72, 0.135), Color("383939"), axes)
				site.put(site.cube, slit + Vector3.UP * 0.85, Vector3(0.77, 0.19, 0.28), TRIM, axes)
				site.put(site.cube, slit - Vector3.UP * 0.85, Vector3(0.74, 0.22, 0.30), TRIM, axes)
	for merlon in 9:
		var theta := merlon * TAU / 9.0
		var direction := Vector2.from_angle(theta) * radius * 0.90
		site.box(base + Vector3(direction.x, height + 0.8, direction.y), Vector3(1.24, 1.62, 1.3), TRIM, false, -theta)
	if lantern:
		site.put(site.tube, base + Vector3.UP * (height + 2.3), Vector3(radius, 3.4, radius), GOLD)
		site.put(site.roof, base + Vector3.UP * (height + 5.2), Vector3(radius * 1.47, 2.8, radius * 1.47), DARK)

func _wall(site: Pieces, start: Vector3, end: Vector3, height: float) -> void:
	var difference := end - start
	var yaw := atan2(-difference.z, difference.x)
	var length := difference.length()
	var segments := maxi(1, ceili(length / 5.0))
	for i in segments:
		var p := start.lerp(end, (i + 0.5) / segments)
		p.y = _grade(site, p.x, p.z)
		var top := height * (0.97 + 0.07 * sin(i * 5.1))
		site.box(p + Vector3.UP * (top * 0.38), Vector3(length / segments + 0.09, top * 1.23, 2.0), STONE, true, yaw)
		site.box(p + Vector3.UP * top, Vector3(length / segments + 0.08, 0.38, 2.28), TRIM, false, yaw)

func _faceted(layers: Array, sides: int) -> ArrayMesh:
	# offset, height and radius define each ring.
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(-1)
	for row in range(layers.size() - 1):
		for side in sides:
			var a := _ring_vertex(layers[row], side, sides)
			var b := _ring_vertex(layers[row], side + 1, sides)
			var c := _ring_vertex(layers[row + 1], side, sides)
			var d := _ring_vertex(layers[row + 1], side + 1, sides)
			for vertex: Vector3 in [a, b, c, b, d, c]:
				mesh.set_color(Color.WHITE)
				mesh.add_vertex(vertex)
	for side in range(1, sides - 1):
		for vertex: Vector3 in [
			_ring_vertex(layers[0], 0, sides), _ring_vertex(layers[0], side + 1, sides), _ring_vertex(layers[0], side, sides),
			_ring_vertex(layers[-1], 0, sides), _ring_vertex(layers[-1], side, sides), _ring_vertex(layers[-1], side + 1, sides)
		]:
			mesh.set_color(Color.WHITE)
			mesh.add_vertex(vertex)
	mesh.generate_normals()
	var result := mesh.commit()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.87
	result.surface_set_material(0, material)
	return result

func _ring_vertex(layer: Vector3, side: int, sides: int) -> Vector3:
	var angle := side * TAU / sides
	return Vector3(layer.x + cos(angle) * layer.z, layer.y, sin(angle) * layer.z)
