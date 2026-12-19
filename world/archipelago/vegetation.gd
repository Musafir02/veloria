extends Node3D

const Oak := preload("res://world/archipelago/oak.gd")
const Terrain := preload("res://world/archipelago/terrain.gd")
const Botanical := preload("res://world/botanical.gd")
const Pieces := preload("res://world/pieces.gd")
const Plants := preload("res://world/archipelago/plant_meshes.gd")
const Meadow := preload("res://world/archipelago/meadow.gd")
const GRASS_TILE := 9.0
const TREE_TILE := 58.0

class Patch:
	var cell: Vector2i
	var groups := {}
	var stones := {}
	var task := -1
	var cards := PackedFloat32Array()
	var tree_boxes := {}

	func _init(key: Vector2i) -> void:
		cell = key

	func put(mesh: Mesh, base: Vector3, size: Vector3, tint: Color, axes: Basis) -> void:
		if not groups.has(mesh):
			groups[mesh] = []
		groups[mesh].append([Transform3D(axes * Basis.from_scale(size), base), tint.srgb_to_linear()])

	func measure_trees(boxes: Dictionary) -> void:
		for mesh: Mesh in groups:
			var box: AABB = boxes[mesh]
			var combined := AABB()
			for item: Array in groups[mesh]:
				var pose: Transform3D = item[0]
				var bounds := pose * box
				combined = combined.merge(bounds) if combined.has_volume() else bounds
			tree_boxes[mesh] = combined

var layers: Array[Meadow] = []
var base_scale := 1.0
var mobile := OS.has_feature("android")
var grass_bounds := {}
var grass_jobs := {}
var tree_centers := {}
var tree_jobs := {}
var tree_detail := Oak.Detail.new()
var model_heights := {}
var tree_mesh_bounds := {}
var first_frame := true
var land: Terrain
var hero: Node3D
var grass_color := ShaderMaterial.new()
var grass_mesh: Mesh
var flower_mesh: Mesh
var spires: Mesh
var pine: Mesh
var far_tree: Mesh
var bush: Mesh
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
var grid_size := 19
var last_eye := Vector3.INF
var last_view := Vector3.ZERO
var last_fov := 0.0
var last_size := Vector2.ZERO
var waiting := false

func build(terrain: Terrain, player: Node3D) -> void:
	land = terrain
	hero = player
	layers = [Meadow.new(land, self, false), Meadow.new(land, self, true)]
	land.ground.set_shader_parameter("meadow", preload("res://assets/archipelago/meadow_turf.png"))
	grass_color.shader = preload("res://world/archipelago/grass.gdshader")
	grass_mesh = Plants.sward(grass_color, false)
	close_grass = Plants.sward(grass_color, true)
	flower_mesh = Plants.daisy(grass_color)
	spires = Plants.spire(grass_color)
	pine = Plants.pine()
	far_tree = Plants.distant_tree()
	field_stone = Plants.boulder()
	var lichen := ShaderMaterial.new()
	lichen.shader = preload("res://world/archipelago/landmark_stone.gdshader")
	lichen.set_shader_parameter("relief", preload("res://assets/archipelago/ground_detail.png"))
	lichen.set_shader_parameter("loose_stone", true)
	lichen.set_shader_parameter("brush", preload("res://assets/nature/brush.png"))
	field_stone.surface_set_material(0, lichen)
	var botanist := Botanical.new()
	bush = Plants.shrub(grass_color)
	fern = botanist._models(preload("res://assets/meadow/Fern_1.gltf"), "herb", true)[0]
	trees.append(Oak.new().build(0))
	trees.append(Oak.new().build(1))
	trees.append(Oak.new().build(2))
	for mesh in trees + [pine, far_tree]:
		tree_mesh_bounds[mesh] = mesh.get_aabb()
	for mesh in trees + [pine, fern]:
		model_heights[mesh] = mesh.get_aabb().end.y
	botanist.grove.free()
	botanist.shrubs.free()
	botanist.herbs.free()

func _exit_tree() -> void:
	_drain()

func _drain() -> void:
	for layer in layers:
		layer.clear()
	for jobs: Dictionary in [grass_jobs, tree_jobs]:
		for patch: Patch in jobs.values():
			WorkerThreadPool.wait_for_task_completion(patch.task)
		jobs.clear()

func set_quality(level: int) -> void:
	_drain()
	first_frame = true
	base_scale = get_viewport().scaling_3d_scale if is_inside_tree() else 1.0
	grass_radius = [2, 3, 3][level]
	tree_radius = level + 3
	if mobile:
		tree_detail.adapt(level, 0.0)
	grid_size = [13, 19, 24][level]
	var sight: float = [12.5, 19.0, 25.0][level]
	grass_color.set_shader_parameter("sight", sight)
	for layer in layers:
		layer.configure(level, sight)
		sight = layer.reach
	for batch: Pieces in grass_cells.values():
		batch.queue_free()
	for batch: Node3D in tree_cells.values():
		batch.queue_free()
	grass_bounds.clear()
	grass_cells.clear()
	tree_cells.clear()
	tree_centers.clear()
	grass_center = Vector2i.MAX
	tree_center = Vector2i.MAX

func populate() -> void:
	var camera := get_viewport().get_camera_3d()
	var eye := camera.global_position if camera else hero.global_position
	var point := Vector2(eye.x, eye.z)
	var grass_tile := Vector2i((point / GRASS_TILE).floor())
	var tree_tile := Vector2i((point / TREE_TILE).floor())
	if grass_tile != grass_center:
		waiting = false
		grass_center = grass_tile
		for key: Vector2i in grass_bounds.keys():
			var offset := (key - grass_center).abs()
			if maxi(offset.x, offset.y) > grass_radius:
				grass_bounds.erase(key)
		_refresh(grass_tile, grass_radius, GRASS_TILE, grass_cells, grass_queue, grass_jobs)
	if tree_tile != tree_center:
		waiting = false
		tree_center = tree_tile
		tree_centers.clear()
		_refresh(tree_tile, tree_radius, TREE_TILE, tree_cells, tree_queue, tree_jobs)
	grass_color.set_shader_parameter("explorer", hero.position)
	_collect(grass_jobs, grass_center, grass_radius, _show_grass)
	_collect(tree_jobs, tree_center, tree_radius, _show_trees, 1 if mobile else 2)
	if mobile:
		var pressure := clampf((base_scale - get_viewport().scaling_3d_scale) / (base_scale * 0.21), 0.0, 1.0)
		tree_detail.adapt(tree_radius - 3, pressure)
		layers[0].set_density(1.0 - 0.31 * pressure)
		layers[1].set_density(1.0 - 0.48 * pressure)
	var pending := false
	for layer in layers:
		var tile := Vector2i((point / layer.width).floor())
		if tile != layer.center:
			waiting = false
			layer.center = tile
			layer.last_eye = Vector3.INF
			_refresh(tile, layer.radius, layer.width, layer.cells, layer.queue, layer.jobs)
		_collect(layer.jobs, tile, layer.radius, layer.display)
		pending = pending or not layer.queue.is_empty() or not layer.jobs.is_empty()
	if not pending and grass_queue.is_empty() and tree_queue.is_empty():
		waiting = grass_jobs.is_empty() and tree_jobs.is_empty()
		return
	var view := camera.global_basis.z if camera else Vector3.ZERO
	var size := get_viewport().get_visible_rect().size
	if (waiting and camera and last_eye.distance_squared_to(eye) < 0.16
			and view.dot(last_view) > 0.99996 and is_equal_approx(last_fov, camera.fov) and size == last_size):
		return
	var planes := _ground_frustum(camera) if camera else []
	var count := 2 if mobile else 4
	var grass_planes := planes
	var work := _schedule(grass_jobs, grass_queue, grass_center, GRASS_TILE, grass_planes, count, _grass, _show_grass)
	work += _schedule(tree_jobs, tree_queue, tree_center, TREE_TILE, planes, count + 1, _trees, _show_trees)
	for layer in layers:
		if layer.needs_scan(eye, view, Vector3(size.x, size.y, camera.fov if camera else 0.0)):
			if _schedule(layer.jobs, layer.queue, layer.center, layer.width, grass_planes, 1, layer.prepare, layer.display):
				layer.last_eye = Vector3.INF
		work += layer.jobs.size()
	first_frame = false
	waiting = work == 0 and grass_jobs.is_empty() and tree_jobs.is_empty()
	if waiting and camera:
		last_eye = eye
		last_view = view
		last_fov = camera.fov
		last_size = size

func _schedule(jobs: Dictionary, queue: Array[Vector2i], center: Vector2i, width: float,
		planes: Array, slots: int, prepare: Callable, display: Callable) -> int:
	var submitted := 0
	while jobs.size() < slots and not queue.is_empty():
		var key := _next_visible(queue, center, width, planes)
		if key == Vector2i.MAX:
			break
		var patch := Patch.new(key)
		if key == center and first_frame and width in [GRASS_TILE, TREE_TILE]:
			prepare.call(patch)
			display.call(patch)
		else:
			patch.task = WorkerThreadPool.add_task(prepare.bind(patch))
			jobs[key] = patch
		submitted += 1
	return submitted

func _collect(jobs: Dictionary, center: Vector2i, radius: int, display: Callable, budget := -1) -> void:
	for key: Vector2i in jobs.keys():
		var patch: Patch = jobs[key]
		if not WorkerThreadPool.is_task_completed(patch.task):
			continue
		WorkerThreadPool.wait_for_task_completion(patch.task)
		jobs.erase(key)
		var offset := (key - center).abs()
		if maxi(offset.x, offset.y) <= radius:
			display.call(patch)
			budget -= 1
			if budget == 0:
				break

func _next_visible(queue: Array[Vector2i], center: Vector2i, width: float, planes: Array) -> Vector2i:
	for i in queue.size():
		var key := queue[i]
		if key == center or planes.is_empty() or _in_view(key, width, planes):
			queue.remove_at(i)
			return key
	return Vector2i.MAX

func _ground_frustum(camera: Camera3D) -> Array[Plane]:
	var pose := camera.global_transform.orthonormalized()
	pose.origin += pose.basis.x * camera.h_offset + pose.basis.y * camera.v_offset
	var projection := camera.get_camera_projection()
	var planes: Array[Plane] = []
	for i in 6:
		planes.append(pose * projection.get_projection_plane(i))
	return planes

func _patch_bounds(key: Vector2i) -> AABB:
	if grass_bounds.has(key):
		return grass_bounds[key]
	var origin := Vector2(key) * GRASS_TILE
	const STEP := Terrain.SPACING * Terrain.TERRAIN_STEP
	var start := (origin / STEP).floor()
	var end := ((origin + Vector2.ONE * GRASS_TILE) / STEP).ceil()
	var low := INF
	var high := -INF
	for z in range(int(start.y), int(end.y) + 1):
		for x in range(int(start.x), int(end.x) + 1):
			var y := land.surface_height_at(x * STEP, z * STEP)
			low = minf(low, y)
			high = maxf(high, y)
	var bounds := AABB(Vector3(origin.x, low, origin.y), Vector3(GRASS_TILE, high - low, GRASS_TILE)).grow(1.55)
	grass_bounds[key] = bounds
	return bounds

func _in_view(key: Vector2i, width: float, planes: Array) -> bool:
	if width == GRASS_TILE:
		var box := _patch_bounds(key)
		for plane: Plane in planes:
			if plane.distance_to(box.get_center()) > plane.normal.abs().dot(box.size * 0.5):
				return false
		return true
	var mid := (Vector2(key) + Vector2.ONE * 0.5) * width
	var extra := 12.0
	var half := width * 0.5 + extra
	var center: Vector3
	if width == TREE_TILE and tree_centers.has(key):
		center = tree_centers[key]
	else:
		center = Vector3(mid.x, land.height_at(mid.x, mid.y) + extra * 0.5, mid.y)
		if width == TREE_TILE:
			tree_centers[key] = center
	var extent := Vector3(half, width * 1.5 + extra, half)
	for plane: Plane in planes:
		if plane.distance_to(center) > plane.normal.abs().dot(extent):
			return false
	return true

func _refresh(center: Vector2i, radius: int, width: float, cells: Dictionary, queue: Array[Vector2i], jobs: Dictionary) -> void:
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
			if not cells.has(key) and not jobs.has(key):
				queue.append(key)
	queue.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return (a - center).length_squared() < (b - center).length_squared())

func _grass(batch: Patch) -> void:
	var cell := batch.cell
	var origin := Vector2(cell) * GRASS_TILE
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
			var band := sin(p.x * 0.63 + p.y * 0.37 + 1.8 * cover) * cos(p.y * 0.71 - p.x * 0.16)
			var sun := clampf(0.40 + 0.42 * cover + 0.23 * band + rng.randf_range(-0.13, 0.13), 0, 1)
			var color := Color("426e36").lerp(Color("b4bf39"), sun)
			var light := smoothstep(-0.56, 0.55, band * 0.62 + cover + 0.15)
			color = color.lerp(Color("265d48"), 0.27 * (1.0 - light))
			var scale := rng.randf_range(0.58, 0.94) * (0.94 + band * 0.17)
			if biome == 4:
				color = color.lerp(Color("326d42"), 0.38)
			elif biome == 5:
				color = color.lerp(Color("52765c"), 0.6)
			if biome == 2:
				color = Color("aeb078").lerp(Color("747d45"), spread * 0.46)
				scale *= 0.68
			elif alpine:
				color = Color("7d7d4c").lerp(Color("c1a066"), sun)
				scale *= 0.60
			scale *= lerpf(1.0, 0.43, smoothstep(0.07, 0.51, path))
			color = color.lerp(Color("347352"), 0.38 * smoothstep(0.1, 0.83, -cover))
			var base := Vector3(offset.x, y - 0.033, offset.y)
			var yaw := Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, rng.randf() * TAU)
			var size := rng.randf_range(1.18, 1.42) * (1.25 if grid_size == 13 else 1.0)
			batch.put(grass_mesh, base, Vector3(size, scale, size), color, yaw)
			if biome not in [3, 4] or path > 0.30:
				continue
			var drift := sin(p.x * 0.97 + p.y * 0.52 + band) * cos(p.y * 1.17 - p.x * 0.39 + cover)
			var lush := meadow or pass_meadow
			var bloom := 0.015 + (0.46 if lush else 0.29) * smoothstep(0.43, 0.91, absf(drift))
			if rng.randf() < bloom:
				var purple := drift < -0.71 and band > 0.10 and cover < 0.12
				var petals := Color("ffd34a") if band < -0.57 else Color("fffae8")
				if purple:
					petals = Color("b28adb").lerp(Color("e4acd8"), rng.randf() * 0.67)
				var count := 2 if not purple and absf(drift) > 0.79 and grid_size > 13 else 1
				for j in count:
					var shift := yaw * Vector3(j * 0.16, 0, j * 0.074)
					var flower_scale := clampf(scale * 0.67 + rng.randf_range(0.24, 0.50), 0.70, 1.09)
					batch.put(spires if purple else flower_mesh, base + shift, Vector3.ONE * flower_scale, petals, yaw)
			if path < 0.08 and cover < -0.35 and drift > 0.53 and rng.randf() < 0.14:
				batch.put(bush, base, Vector3.ONE * rng.randf_range(0.64, 1.07), Color("effac7"), yaw)
			if biome == 4 and drift < -0.64 and path < 0.22 and rng.randf() < 0.19:
				var height := rng.randf_range(0.31, 0.77)
				batch.put(fern, base, Vector3.ONE * height / float(model_heights[fern]), Color("e0ef9a"), yaw)
	_trail_edges(batch, origin, rng)
	if grid_size > 13 and batch.groups.has(grass_mesh):
		batch.groups[close_grass] = batch.groups[grass_mesh]

func _trail_edges(batch: Patch, origin: Vector2, rng: RandomNumberGenerator) -> void:
	const BANKS := [
		Vector2(2763.5, 1876.6), Vector2(2766.8, 1877.0), Vector2(2755.1, 1873.9),
		Vector2(2763.3, 1871.7), Vector2(2754.6, 1867.0), Vector2(2766.6, 1865.9), Vector2(2772.2, 1851.8),
		Vector2(575.6, 1106.9), Vector2(583.1, 1108.1), Vector2(584.2, 1102.1),
		Vector2(1032.1, 1394.8), Vector2(1039.0, 1395.3), Vector2(1033.2, 1402.6),
		Vector2(983.3, 538.1), Vector2(990.1, 530.9), Vector2(995.6, 533.2),
		Vector2(2123.7, 2533.7), Vector2(2115.6, 2533.1), Vector2(2127.9, 2529.6)
	]
	for center: Vector2 in BANKS:
		if not Rect2(origin, Vector2.ONE * GRASS_TILE).grow(1.5).has_point(center):
			continue
		rng.seed = hash(center)
		for i in 15:
			var theta := i * 2.39996 + rng.randf_range(-0.24, 0.24)
			var point := center + Vector2.from_angle(theta) * sqrt(i / 14.0) * 1.42
			var size := rng.randf_range(0.64, 0.99)
			if Vector2i((point / GRASS_TILE).floor()) != batch.cell:
				continue
			if land.trail_at(point.x, point.y) > 0.30 or land.normal_at(point.x, point.y).y < 0.80:
				continue
			var local := point - origin
			var base := Vector3(local.x, land.surface_height_at(point.x, point.y) - 0.032, local.y)
			var yaw := Basis(Vector3.UP, theta)
			if i < 3:
				batch.put(bush, base, Vector3.ONE * size * (1.14 if i == 0 else 0.78), Color("e5f5c9"), yaw)
			else:
				var purple := i == 5 or (i == 9 and center.x > 2000.0)
				batch.put(spires if purple else flower_mesh, base, Vector3.ONE * size,
					Color("c296db") if purple else Color("fff6df"), yaw)

func _show_grass(patch: Patch) -> void:
	var batch := Pieces.new()
	add_child(batch)
	grass_cells[patch.cell] = batch
	var origin := Vector2(patch.cell) * GRASS_TILE
	batch.position = Vector3(origin.x, 0, origin.y)
	batch.groups = patch.groups
	var sight: float = grass_color.get_shader_parameter("sight")
	batch.finish(0, false)
	var shared := AABB()
	for node in batch.get_children():
		if node is MultiMeshInstance3D and node.multimesh.mesh in [grass_mesh, close_grass]:
			var bounds: AABB = node.get_aabb()
			shared = bounds if not shared.has_volume() else shared.merge(bounds)
	for node in batch.get_children():
		if node is not MultiMeshInstance3D:
			continue
		node.extra_cull_margin = 0.44
		if shared.has_volume() and node.multimesh.mesh in [grass_mesh, close_grass]:
			node.custom_aabb = shared
		var half: Vector3 = (node.custom_aabb if node.custom_aabb.has_volume() else node.get_aabb()).size * 0.5
		node.visibility_range_end = sight + half.length()
		if grid_size > 13:
			if node.multimesh.mesh == grass_mesh:
				node.visibility_range_begin = 11.5
			elif node.multimesh.mesh == close_grass:
				node.visibility_range_end = 11.5

func _trees(batch: Patch) -> void:
	var cell := batch.cell
	var origin := Vector2(cell) * TREE_TILE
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
		batch.put(mesh, base, size / float(model_heights[mesh]), tint, yaw)
		if mesh != pine:
			batch.put(far_tree, base, size, tint, yaw)
	_outcrops(batch, origin, rng)
	batch.measure_trees(tree_mesh_bounds)

func _show_trees(patch: Patch) -> void:
	var batch := Node3D.new()
	add_child(batch)
	tree_cells[patch.cell] = batch
	var origin := Vector2(patch.cell) * TREE_TILE
	batch.position = Vector3(origin.x, 0, origin.y)
	for mesh: Mesh in patch.groups:
		var items: Array = patch.groups[mesh]
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.use_colors = true
		instances.mesh = mesh
		instances.instance_count = items.size()
		instances.custom_aabb = patch.tree_boxes[mesh]
		for i in items.size():
			instances.set_instance_transform(i, items[i][0])
			instances.set_instance_color(i, items[i][1])
		var model := MultiMeshInstance3D.new()
		model.multimesh = instances
		model.visibility_range_end = (tree_radius + 1) * TREE_TILE
		batch.add_child(model)
	for cluster: Patch in patch.stones.values():
		var group := Pieces.new()
		batch.add_child(group)
		group.groups = cluster.groups
		group.finish(112.0, false)
	# Use the same bounds for each species and the combined distant mesh, so
	# their visibility ranges always hand off at the same distance on slopes.
	var bounds := AABB()
	for mesh: Mesh in patch.tree_boxes:
		if mesh == far_tree or mesh in trees:
			var box: AABB = patch.tree_boxes[mesh].grow(2.1 if mesh == far_tree else 0.65)
			bounds = box if not bounds.has_volume() else bounds.merge(box)
	var switch_at := 56.0 + (tree_radius - 3) * 15.0
	for node in batch.get_children():
		if node is not MultiMeshInstance3D:
			continue
		var mesh: Mesh = node.multimesh.mesh
		if mesh == pine:
			node.extra_cull_margin = 0.18
		elif mesh == far_tree:
			node.custom_aabb = bounds
			node.visibility_range_begin = switch_at
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif mesh in trees:
			node.custom_aabb = bounds
			node.lod_bias = [0.52, 0.76, 1.0][tree_radius - 3]
			node.visibility_range_end = switch_at
		if mobile:
			tree_detail.attach(node)

func _protected(p: Vector2) -> bool:
	var monarch := (p - Vector2(1039.06, 1426.0)) / Vector2(21.0, 30.0)
	var hollow := (p - Vector2(580.08, 1088.0)) / Vector2(18.0, 31.0)
	var meadow := (p - Vector2(2771.48, 1843.0)) / Vector2(26.0, 43.0)
	var fort := (p - Vector2(2119.14, 2474.0)) / Vector2(27.0, 38.0)
	var wreck := (p - Vector2(3540.0, 3166.0)) / Vector2(35.0, 26.0)
	return (monarch.length_squared() < 1.0 or hollow.length_squared() < 1.0 or
		meadow.length_squared() < 1.0 or fort.length_squared() < 1.0 or wreck.length_squared() < 1.0)

func _outcrops(batch: Patch, origin: Vector2, rng: RandomNumberGenerator) -> void:
	var clusters := batch.stones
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
		var normal := land.normal_at(p.x, p.y)
		var steep := 1.0 - smoothstep(0.52, 0.9, normal.y)
		width *= 1.0 + steep * 0.61
		tilt = Basis(Quaternion(Vector3.UP, Vector3.UP.lerp(normal, 0.42).normalized())) * tilt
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
			var key := Vector2i((anchor / (TREE_TILE * 0.5)).floor())
			if not clusters.has(key):
				clusters[key] = Patch.new(key)
			clusters[key].put(field_stone, Vector3(offset.x, y - size.y * 0.11, offset.y), size, tint, tilt)
