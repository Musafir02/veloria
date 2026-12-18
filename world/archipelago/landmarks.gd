extends Node3D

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
var coast := preload("res://world/archipelago/coastal_sites.gd").new()
var alpine_tree: Mesh
var sanctuaries := preload("res://world/archipelago/sanctuaries.gd").new()
var sites: Dictionary
var crystal: ArrayMesh
var glowing_crystal: ArrayMesh
var blade: ArrayMesh
var rock: ArrayMesh
var mossy_rock: ArrayMesh
var worldroot: Mesh
var pending: Array
var camera_tile := Vector2i.MAX

func build(terrain: Terrain, spawn: Vector3) -> void:
	land = terrain
	coast.setup(terrain)
	alpine_tree = Plants.pine()
	crystal = _faceted([Vector3(0, 0, 0.64), Vector3(0.21, 0.74, 1.0), Vector3(0.53, 1.0, 0.002)], 6)
	glowing_crystal = crystal.duplicate()
	var mineral := ShaderMaterial.new()
	mineral.shader = preload("res://world/archipelago/crystal.gdshader")
	glowing_crystal.surface_set_material(0, mineral)
	blade = _faceted([Vector3(0, -0.15, 0.70), Vector3(0, 0.0, 1.0), Vector3(0, 0.87, 1.0), Vector3(0, 1.0, 0.68)], 4)
	rock = _faceted([Vector3(0.13, -0.38, 0.54), Vector3(-0.13, 0.13, 1.0), Vector3(0.17, 0.52, 0.67)], 7)
	mossy_rock = Plants.boulder()
	var lichen := ShaderMaterial.new()
	lichen.shader = preload("res://world/archipelago/landmark_stone.gdshader")
	lichen.set_shader_parameter("relief", preload("res://assets/archipelago/ground_detail.png"))
	lichen.set_shader_parameter("brush", preload("res://assets/nature/brush.png"))
	mossy_rock.surface_set_material(0, lichen)
	var botanist := Botanical.new()
	worldroot = botanist._models(preload("res://assets/meadow/TwistedTree_3.gltf"), "tree", true)[0]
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
			_verge(site, Vector2(1.1, -34.4), 1.56)
			_verge(site, Vector2(9.2, -34), 1.27)
		"floating_islands": _skyfall(site, float(marker.asset_y_m) - site.position.y)
		"cave_entrance":
			sanctuaries.hollow(site, worldroot, glowing_crystal)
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
	site.finish(0.0, true, sanctuaries.roots)
	_collision(site, get_parent().get_node("Explorer").position)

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

func _blade(site: Pieces) -> void:
	var rake := Basis(Vector3.FORWARD, -0.30) * Basis(Vector3.RIGHT, -0.15)
	var base := Vector3.DOWN * 1.4
	site.put(blade, base, Vector3(3.45, 27.2, 0.83), METAL, rake)
	site.barrier(base + rake * Vector3.UP * 11.5, Vector3(4.0, 23.5, 1.1), rake)
	site.put(blade, base + rake * Vector3(0, 1.0, 0.74), Vector3(0.51, 22.9, 0.13), DARK, rake)
	site.put(blade, base + rake * Vector3(0, 1.0, -0.74), Vector3(0.51, 22.9, 0.13), DARK, rake)
	var guard := base + rake * Vector3.UP * 25.8
	site.put(rock, guard, Vector3(4.7, 1.95, 1.36), GOLD, rake)
	for side: float in [-1.0, 1.0]:
		var wing := guard + rake * Vector3(side * 3.55, 0.3, 0)
		site.put(rock, wing, Vector3(2.5, 1.65, 1.45), STONE,
			rake * Basis(Vector3.FORWARD, side * 0.38))
		site.put(crystal, wing + rake * Vector3(side * 1.35, 0.02, 0), Vector3(0.53, 1.37, 0.73), GOLD, rake)
	site.put(site.tube, guard + rake * Vector3.UP * 2.78, Vector3(1.31, 4.7, 1.31), WOOD, rake)
	for i in 8:
		site.put(site.tube, guard + rake * Vector3.UP * (0.74 + i * 0.59), Vector3(1.42, 0.095, 1.42), DARK, rake)
	site.put(site.blob, guard + rake * Vector3.UP * 5.2, Vector3(1.64, 1.41, 1.64), GOLD, rake)
	coast.add_canvas(site, guard + rake * Vector3(0.45, 4.98, 0.10), rake,
		Vector2(6.7, 1.66), Color("b85237"), true)
	for i in 9:
		var offset := Vector2.from_angle(i * 2.399) * (7.0 + i * 2.6)
		var h := _grade(site, offset.x, offset.y)
		_stone(site, Vector3(offset.x, h + 0.47, offset.y),
			Vector3(0.9 + 0.4 * (i % 3), 4.5 - 0.35 * (i % 4), 1.1), STONE.lerp(MOSS, 0.23), i * 0.82)
		if i % 2 == 0:
			site.barrier(Vector3(offset.x, h + 0.8, offset.y), Vector3(1.2, 3.0, 1.2))
	_tree(site, Vector2(-21, 45), 12.8)
	_verge(site, Vector2(0.15, 60.2), 2.15)
	_verge(site, Vector2(-9.3, 61.3), 1.5)
	_tree(site, Vector2(-16, 34), 9.0)
	_tree(site, Vector2(13, 25), 6.8)
	_tree(site, Vector2(-18, 56), 12.5)
	for offset: Vector2 in [Vector2(-19, 56), Vector2(-17, 55), Vector2(1, 51), Vector2(-7, 39), Vector2(16, 31)]:
		_stone(site, Vector3(offset.x, _grade(site, offset.x, offset.y) - 0.1, offset.y), Vector3(2.5, 1.65, 1.5), STONE.lerp(MOSS, 0.48), offset.y)

func _skyfall(site: Pieces, altitude: float) -> void:
	var stone := ShaderMaterial.new()
	stone.shader = preload("res://world/archipelago/isle.gdshader")
	stone.set_shader_parameter("detail", preload("res://assets/nature/terrain.png"))
	stone.set_shader_parameter("relief", preload("res://assets/archipelago/ground_detail.png"))
	var water := ShaderMaterial.new()
	water.shader = preload("res://world/archipelago/falls.gdshader")
	for i in 5:
		var x := 0.0 if i == 0 else cos(i * 2.4) * (73 + i * 12)
		var z := 0.0 if i == 0 else sin(i * 2.4) * (63 + i * 10)
		var level := altitude - i * 12.5
		var span := 29.0 - i * 3
		var top := Vector3(x, level, z)
		var height := 54.0 - i * 5.0
		var island := _isle_mass(span, height, i)
		island.surface_set_material(0, stone)
		site.put(island, top, Vector3.ONE, Color.WHITE)
		site._collide(top, island.create_trimesh_shape(), Basis.IDENTITY)
		_arch(site, top + Vector3(0, 0, -5), 6.6 - i * 0.64, -1.4 + i * 0.46)
		# Broken buttresses below the lip and planted ledges break up the cone.
		for j in 13:
			var angle := j * TAU / 13.0 + i * 0.24
			var outward := Vector3(cos(angle), 0, 0.72 * sin(angle))
			var ledge := top + outward * span * 0.83
			var width := span * (0.17 + 0.05 * sin(j * 3.8 + i))
			_stone(site, ledge - Vector3.UP * 1.9, Vector3(width * 1.5, 3.35, width), MOSS, angle)
			var depth := height * (0.31 + 0.13 * cos(i + j * 2.8))
			var spur := ledge - Vector3.UP * depth * 0.39 - outward * 1.45
			var aim := Basis(Vector3.UP, -angle) * Basis(Vector3.BACK, -0.21) * Basis(Vector3.RIGHT, PI)
			site.put(rock, spur, Vector3(width, depth, width), STONE.lerp(DARK, j * 0.041), aim)
		for j in 3:
			var step := Vector3(-span * (0.41 - j * 0.31), 0, span * 0.36)
			var tree_height := 7.55 + 1.86 * sin(i * 2.9 + j)
			site.put(alpine_tree, top + step - Vector3.UP * 0.38, Vector3.ONE * tree_height,
				Color.WHITE, Basis(Vector3.UP, i + j))
			var ruin := top + Vector3(span * (j - 1) * 0.35, 0, -span * 0.41)
			site.pillar(ruin + Vector3.UP * 1.13, 0.65, 2.7, TRIM)
		var fall := MeshInstance3D.new()
		var ribbons := QuadMesh.new()
		ribbons.size = Vector2(5.4 - i * 0.47, height * 1.1)
		ribbons.subdivide_depth = 15
		fall.mesh = ribbons
		fall.material_override = water
		fall.position = top + Vector3(-span * 0.93, -height * 0.55 - 0.36, span * 0.21)
		fall.rotation.y = -1.34
		fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		site.add_child(fall)
	# This lower ruin frames the first view up toward the suspended terraces.
	var overlook := Vector3(-164, _grade(site, -164, 0), 0)
	_arch(site, overlook, 2.55, 0.84)
	for i in 14:
		var offset := Vector2(-177 + i * 4.1, -19.0 - 5.7 * sin(i * 2.5))
		var y := _grade(site, offset.x, offset.y)
		site.put(alpine_tree, Vector3(offset.x, y - 0.22, offset.y),
			Vector3.ONE * (6.2 + 2.6 * sin(i * 3.6)), Color.WHITE, Basis(Vector3.UP, i))
	for p: Vector2 in [Vector2(-173, -15), Vector2(-165, -19), Vector2(-161, 4), Vector2(-157, 5)]:
		_stone(site, Vector3(p.x, _grade(site, p.x, p.y) - 0.23, p.y),
			Vector3(2.8, 2.5, 2.2), Color("87909c"), p.x)
	for p: Vector2 in [Vector2(-162, 4), Vector2(-158, 5), Vector2(-153, 0)]:
		var base := Vector3(p.x, _grade(site, p.x, p.y) - 0.32, p.y)
		site.put(alpine_tree, base, Vector3.ONE * (7.7 + 2.4 * sin(p.x)), Color.WHITE, Basis(Vector3.UP, p.x))

func _isle_mass(span: float, height: float, seed: int) -> ArrayMesh:
	# Broken strata flare toward the grass shelf. Long facets taper into separate stone point clusters.
	var profile := [
		Vector2(-0.98, 0.09), Vector2(-0.79, 0.22), Vector2(-0.53, 0.44),
		Vector2(-0.32, 0.66), Vector2(-0.18, 0.72), Vector2(-0.095, 1.0), Vector2(-0.01, 0.91)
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
			var drift := 0.25 * (1.0 - band.y) * span
			var shake := 1 + 0.055 * sin(row * 2.7 + i * 1.96)
			ring.append(Vector3(cos(theta) * span * band.y * offsets[i] * shake + drift,
				band.x * height + scars[i] * (0.65 if row == profile.size() - 1 else height * 0.042),
				sin(theta) * span * 0.72 * band.y * offsets[i] * shake + drift * 0.45))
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
		for vertex: Vector3 in [Vector3(0.24 * span, -height, 0.11 * span), rings[0][next], rings[0][i]]:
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
	_tree(site, Vector2(0.9, 36), 12.4)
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

func _tree(site: Pieces, offset: Vector2, height: float) -> void:
	var base := Vector3(offset.x, _grade(site, offset.x, offset.y) - 0.15, offset.y)
	var size := height / worldroot.get_aabb().end.y
	site.put(worldroot, base, Vector3(1.46, 1.0, 1.52) * size, Color.WHITE, Basis(Vector3.UP, 0.3 + offset.x))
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
	# offset, height and radius define each ring. Diamond sections give the blade its bevels.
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
