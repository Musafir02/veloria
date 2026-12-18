extends Node3D

const Terrain := preload("res://world/archipelago/terrain.gd")
const Botanical := preload("res://world/botanical.gd")
const Pieces := preload("res://world/pieces.gd")
const Plants := preload("res://world/archipelago/plant_meshes.gd")
const Flowers := preload("res://world/wildflowers.gd")
const GRASS_TILE := 9.0
const TREE_TILE := 58.0

var land: Terrain
var hero: Node3D
var grass_color := ShaderMaterial.new()
var grass_mesh: Mesh
var flower_mesh: Mesh
var spires: Mesh
var pine: Mesh
var far_tree: Mesh
var fern: Mesh
var field_stone: Mesh
var close_grass: Mesh
var trees: Array[Mesh] = []
var grass_cells: Dictionary
var tree_cells: Dictionary
var grass_queue: Array[Vector2i] = []
var tree_queue: Array[Vector2i] = []
var grass_center := Vector2i.MAX
var tree_center := Vector2i.MAX
var grass_radius := 3
var tree_radius := 4
var grid_size := 16

func build(terrain: Terrain, player: Node3D) -> void:
	land = terrain
	hero = player
	grass_color.shader = preload("res://world/archipelago/grass.gdshader")
	grass_mesh = preload("res://assets/meadow/tuft_far.obj").duplicate()
	grass_mesh.surface_set_material(0, grass_color)
	close_grass = Plants.sward(preload("res://assets/meadow/tuft.obj"), grass_color)
	flower_mesh = Flowers.blossom(grass_color, 6, 0.084, 0.021, 0.24)
	spires = Plants.spire(grass_color)
	pine = Plants.pine()
	far_tree = Plants.distant_tree()
	field_stone = Plants.boulder()
	var lichen := ShaderMaterial.new()
	lichen.shader = preload("res://world/archipelago/landmark_stone.gdshader")
	lichen.set_shader_parameter("relief", preload("res://assets/archipelago/ground_detail.png"))
	lichen.set_shader_parameter("brush", preload("res://assets/nature/brush.png"))
	field_stone.surface_set_material(0, lichen)
	var botanist := Botanical.new()
	fern = botanist._models(preload("res://assets/meadow/Fern_1.gltf"), "herb", true)[0]
	trees.append(botanist._models(preload("res://assets/meadow/CommonTree_1.gltf"), "tree", true)[0])
	trees.append(botanist._models(preload("res://assets/meadow/CommonTree_5.gltf"), "tree", true)[0])
	trees.append(botanist._models(preload("res://assets/meadow/TwistedTree_3.gltf"), "tree", true)[0])
	botanist.grove.free()
	botanist.shrubs.free()
	botanist.herbs.free()

func set_quality(level: int) -> void:
	grass_radius = level + 2
	tree_radius = level + 3
	grid_size = [12, 18, 22][level]
	grass_color.set_shader_parameter("sight", float(grass_radius - 0.3) * GRASS_TILE)
	for batch: Pieces in grass_cells.values():
		batch.queue_free()
	for batch: Pieces in tree_cells.values():
		batch.queue_free()
	grass_cells.clear()
	tree_cells.clear()
	grass_center = Vector2i.MAX
	tree_center = Vector2i.MAX

func populate() -> void:
	var point := Vector2(hero.position.x, hero.position.z)
	var grass_tile := Vector2i((point / GRASS_TILE).floor())
	var tree_tile := Vector2i((point / TREE_TILE).floor())
	if grass_tile != grass_center:
		grass_center = grass_tile
		_refresh(grass_tile, grass_radius, GRASS_TILE, grass_cells, grass_queue)
	if tree_tile != tree_center:
		tree_center = tree_tile
		_refresh(tree_tile, tree_radius, TREE_TILE, tree_cells, tree_queue)
	grass_color.set_shader_parameter("explorer", hero.position)
	if not grass_queue.is_empty():
		_grass(grass_queue.pop_front())
	if not tree_queue.is_empty():
		_trees(tree_queue.pop_front())

func _refresh(center: Vector2i, radius: int, width: float, cells: Dictionary, queue: Array[Vector2i]) -> void:
	for key: Vector2i in cells.keys():
		var offset := (key - center).abs()
		if maxi(offset.x, offset.y) > radius:
			cells[key].queue_free()
			cells.erase(key)
	queue.clear()
	var upper := floori(Terrain.WORLD_SIZE / width)
	for z in range(maxi(center.y - radius, 0), mini(center.y + radius, upper) + 1):
		for x in range(maxi(center.x - radius, 0), mini(center.x + radius, upper) + 1):
			var key := Vector2i(x, z)
			if not cells.has(key):
				queue.append(key)
	queue.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return (a - center).length_squared() < (b - center).length_squared())

func _grass(cell: Vector2i) -> void:
	var batch := Pieces.new()
	add_child(batch)
	grass_cells[cell] = batch
	var origin := Vector2(cell) * GRASS_TILE
	batch.position = Vector3(origin.x, 0, origin.y)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(cell)
	var width := GRASS_TILE / grid_size
	var meadow := origin.distance_squared_to(Vector2(2771, 1848)) < 55.0 * 55.0
	var pass_meadow := Terrain.skyfall_meadow(origin + Vector2.ONE * GRASS_TILE * 0.5) > 0.3
	for z in grid_size:
		for x in grid_size:
			var offset := (Vector2(x, z) + Vector2(rng.randf(), rng.randf())) * width
			var p := origin + offset
			var biome := land.biome_at(p.x, p.y)
			if biome < 2 or biome == 6:
				continue
			# Match the thawed shelf without changing the biome used by weather and the atlas.
			if biome >= 7 and Terrain.skyfall_meadow(p) > 0.52:
				biome = 3
			var alpine := biome >= 7
			if alpine:
				var thaw := (sin(p.x * 0.34 + p.y * 0.18) + cos(p.y * 0.53 - p.x * 0.10)) * 0.5
				if thaw < 0.57 or (biome == 8 and land.height_at(p.x, p.y) > 594.0) or rng.randf() > 0.62:
					continue
			if biome == 2 and rng.randf() > 0.17:
				continue
			var y := land.surface_height_at(p.x, p.y)
			var n := land.normal_at(p.x, p.y)
			var path := land.trail_at(p.x, p.y)
			var cover := sin(p.x * 0.23 + cos(p.y * 0.21)) * sin(p.y * 0.19 - 0.38)
			var spread := 0.93 + 0.11 * cover
			var strand := (p - Vector2(3548.83, 3171.88)) * Vector2(0.057, 0.040)
			if strand.length_squared() < 0.78 + cover * 0.23:
				continue
			var hollow := p - Vector2(580.08, 1080.08)
			if hollow.y > -21.0 and hollow.y < 10.4 and absf(hollow.x) < 5.0:
				continue
			if hollow.y >= 10.4 and hollow.y < 22.1 and hollow.x > 1.6 and hollow.x < 4.7:
				continue
			if n.y < 0.81 or path > rng.randf_range(0.35, 0.61) or y < 1.12 or rng.randf() > spread:
				continue
			var sun := 0.38 + 0.32 * cover + rng.randf_range(-0.16, 0.16)
			var color: Color = Terrain.SWATCHES[biome].lerp(Color("a7ac3c"), sun)
			var scale := rng.randf_range(0.44, 0.86) * (0.92 + cover * 0.20)
			if biome == 2:
				color = Color("aeb078").lerp(Color("747d45"), spread * 0.46)
				scale *= 0.68
			elif alpine:
				color = Color("7d7d4c").lerp(Color("c1a066"), sun)
				scale *= 0.60
			scale *= lerpf(1.0, 0.43, smoothstep(0.07, 0.51, path))
			var base := Vector3(offset.x, y - 0.033, offset.y)
			var yaw := Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, rng.randf() * TAU)
			var size := rng.randf_range(0.91, 1.21)
			batch.put(grass_mesh, base, Vector3(size, scale, size), color, yaw)
			# Small coherent drifts, with different species on adjacent banks.
			var drift := sin(p.x * 0.79 + p.y * 0.37) * cos(p.y * 0.97 - p.x * 0.22)
			var bloom := 0.021 + 0.53 * smoothstep(0.41, 0.85, drift)
			if biome == 3 and (meadow or pass_meadow):
				bloom = 0.071 + 0.63 * smoothstep(0.14, 0.81, drift)
				if grid_size > 12 and path < 0.2 and absf(drift) > 0.64:
					var tint := Color("fffaed") if drift > 0 else Color("edce59")
					for step in (2 if grid_size == 22 else 1):
						var shift := Vector3(0.11, 0, 0.13 if step == 0 else -0.14)
						batch.put(flower_mesh, base + yaw * shift, Vector3.ONE * (0.68 + step * 0.17), tint, yaw)
			if biome in [3, 4] and path < 0.37 and rng.randf() < bloom:
				var purple := sin(p.x * 0.31 + p.y * 0.39) > 0.54
				var petals := Color("c8a4f6") if purple else (Color("ffcc35") if cover < -0.21 else Color("fffdee"))
				var flower_scale := clampf(scale * 1.14, 0.66, 1.06)
				batch.put(spires if purple else flower_mesh, base, Vector3.ONE * flower_scale, petals, yaw)
			# Scatter broad fronds where the verge blends into the forest floor.
			if biome == 4 and drift < -0.64 and path < 0.22 and rng.randf() < 0.19:
				var height := rng.randf_range(0.31, 0.77)
				batch.put(fern, base, Vector3.ONE * height / fern.get_aabb().end.y, Color("e0ef9a"), yaw)
	if grid_size > 12 and batch.groups.has(grass_mesh):
		batch.groups[close_grass] = batch.groups[grass_mesh]
	batch.finish((grass_radius + 0.5) * GRASS_TILE, false)
	if grid_size > 12:
		for node in batch.get_children():
			if node is not MultiMeshInstance3D:
				continue
			if node.multimesh.mesh == grass_mesh:
				node.visibility_range_begin = 14.0
			elif node.multimesh.mesh == close_grass:
				node.visibility_range_end = 14.0

func _trees(cell: Vector2i) -> void:
	var batch := Pieces.new()
	add_child(batch)
	tree_cells[cell] = batch
	var origin := Vector2(cell) * TREE_TILE
	batch.position = Vector3(origin.x, 0, origin.y)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(cell) + 318034
	# Jittered 7 m spacing in woods, loose groups on open slopes. Avoid the
	# landmark approaches even when a cell crosses the edge of a clearing.
	for i in 64:
		var jitter := Vector2(rng.randf(), rng.randf()) * 0.74 + Vector2.ONE * 0.13
		var offset := (Vector2(i % 8, i / 8) + jitter) * (TREE_TILE / 8.0)
		var p := origin + offset
		var biome := land.biome_at(p.x, p.y)
		if biome < 3 or biome > 5:
			continue
		var grove := sin(p.x * 0.072 + cos(p.y * 0.13)) * cos(p.y * 0.099 - p.x * 0.043)
		var density := 0.69 + grove * 0.38 if biome == 4 else 0.47 + grove * 0.39
		if biome == 3:
			density = 0.013 + smoothstep(0.42, 0.90, grove) * 0.53
		if rng.randf() > density or _protected(p) or land.trail_at(p.x, p.y) > 0.16:
			continue
		if land.normal_at(p.x, p.y).y < 0.80:
			continue
		var mesh := pine if biome == 5 else trees[rng.randi_range(0, 2)]
		var height := rng.randf_range(5.6, 13.5) * (0.80 if biome == 5 else 1.0)
		var base := Vector3(offset.x, land.surface_height_at(p.x, p.y) - 0.25, offset.y)
		var spread := rng.randf_range(1.27, 1.81) if biome != 5 else 1.0
		var tint := Color("bbe1ac").lerp(Color("fff1b1"), rng.randf())
		var yaw := Basis(Vector3.UP, rng.randf() * TAU)
		var size := Vector3(spread, 1.0, spread) * height
		batch.put(mesh, base, size / mesh.get_aabb().end.y, tint, yaw)
		if mesh != pine:
			batch.put(far_tree, base, size, tint, yaw)
	_outcrops(batch, origin, rng)
	batch.finish((tree_radius + 1) * TREE_TILE, true, field_stone)
	# Use the same bounds for each species and the combined distant mesh, so
	# their visibility ranges always hand off at the same distance on slopes.
	var bounds := AABB()
	if batch.get_child_count() > 1:
		for node in batch.get_children():
			if node is MultiMeshInstance3D and node.multimesh.mesh == far_tree:
				bounds = node.get_aabb().grow(4.0)
	var switch_at := 65.0 + (tree_radius - 3) * 21.0
	for node in batch.get_children():
		if node is not MultiMeshInstance3D:
			continue
		var mesh: Mesh = node.multimesh.mesh
		if mesh == far_tree:
			node.custom_aabb = bounds
			node.visibility_range_begin = switch_at
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif mesh in trees:
			node.custom_aabb = bounds
			node.visibility_range_end = switch_at

func _protected(p: Vector2) -> bool:
	var monarch := (p - Vector2(1039.06, 1426.0)) / Vector2(21.0, 30.0)
	var hollow := (p - Vector2(580.08, 1088.0)) / Vector2(18.0, 31.0)
	var meadow := (p - Vector2(2771.48, 1843.0)) / Vector2(26.0, 43.0)
	var fort := (p - Vector2(2119.14, 2474.0)) / Vector2(27.0, 38.0)
	var wreck := (p - Vector2(3540.0, 3166.0)) / Vector2(35.0, 26.0)
	return (monarch.length_squared() < 1.0 or hollow.length_squared() < 1.0 or
		meadow.length_squared() < 1.0 or fort.length_squared() < 1.0 or wreck.length_squared() < 1.0)

func _outcrops(batch: Pieces, origin: Vector2, rng: RandomNumberGenerator) -> void:
	for i in 9:
		var anchor := Vector2(rng.randf(), rng.randf()) * TREE_TILE
		var p := origin + anchor
		var biome := land.biome_at(p.x, p.y)
		if biome < 2 or p.distance_squared_to(Vector2(580.08, 1080.08)) < 17.0 * 17.0:
			continue
		if biome == 8 and absf(p.y - 529.0) < 3.5 and absf(p.x - 990.0) < 13.0:
			continue
		var width := rng.randf_range(0.43, 1.42) * (1.55 if biome >= 6 else 1.0)
		var tilt := Basis(Vector3.UP, rng.randf() * TAU)
		var tint := Color("848182").lerp(Color("c1b69b"), rng.randf())
		for j in 3:
			var offset := anchor + Vector2.from_angle(j * 2.4 + i) * width * j * 0.84
			var point := origin + offset
			if land.trail_at(point.x, point.y) > 0.20:
				continue
			var y := land.surface_height_at(point.x, point.y)
			if y < 1.30:
				continue
			var size := Vector3(1.23, rng.randf_range(0.54, 1.23), 0.94) * width / (j + 1)
			batch.put(field_stone, Vector3(offset.x, y - size.y * 0.11, offset.y), size, tint, tilt)
