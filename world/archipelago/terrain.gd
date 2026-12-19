extends Node3D

const SPACING := 4000.0 / 2048.0
const WORLD_SIZE := 4000.0
const WIDTH := 2049
const CHUNK_SIZE := 250.0
const CHUNKS := 16
const QUADS := 128
const HORIZON_STEP := 8
const TERRAIN_STEP := 2
const SWATCHES := [
	Color("326b70"), Color("658c75"), Color("c5ab77"), Color("819447"), Color("557a43"),
	Color("507569"), Color("999185"), Color("a0a3a0"), Color("e5eced")
]

var landmarks: Array
var river: Array
var ground := ShaderMaterial.new()
var heights: PackedByteArray
var biomes: PackedByteArray
var trails: PackedByteArray
var distant: Dictionary
var detailed: Dictionary
var pending: Array[Vector2i] = []
var center := Vector2i(-10, -10)
var fringe: Array[Vector2i] = []
var prepared: Dictionary
var worker := -1
var worker_tile := Vector2i.MAX
var worker_arrays: Array

func load_pack() -> bool:
	heights = FileAccess.get_file_as_bytes("res://assets/archipelago/height.r16")
	biomes = FileAccess.get_file_as_bytes("res://assets/archipelago/biomes.bin")
	var trail_data := FileAccess.get_file_as_bytes("res://assets/archipelago/trails.bin")
	trails = trail_data.decompress(WIDTH * WIDTH, FileAccess.COMPRESSION_DEFLATE)
	var manifest: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/archipelago/manifest.json"))
	if heights.size() != WIDTH * WIDTH * 2 or biomes.size() != WIDTH * WIDTH or trails.size() != WIDTH * WIDTH or not manifest is Dictionary:
		push_error("Veloria world pack is missing its 2049 × 2049 height, biome, trail, or manifest data.")
		return false
	_inlet(Vector2(2186, 2518), Vector2(2110, 2770), 34.0, 72.0)
	_inlet(Vector2(3598, 3204), Vector2(3890, 3350), 31.0, 76.0)
	_coastal_path()
	landmarks = manifest.landmarks
	river = manifest.river_centerline_m
	ground.shader = preload("res://world/archipelago/terrain.gdshader")
	ground.set_shader_parameter("relief", preload("res://assets/archipelago/ground_detail.png"))
	ground.set_shader_parameter("detail", preload("res://assets/nature/terrain.png"))
	var trail_image := Image.create_from_data(WIDTH, WIDTH, false, Image.FORMAT_R8, trails)
	ground.set_shader_parameter("trail_mask", ImageTexture.create_from_image(trail_image))
	return true

func _coastal_path() -> void:
	for z in range(1281, 1305):
		var south := z * SPACING
		var center_x := 2128.0 - 0.29 * (south - 2504.0) + 0.86 * sin((south - 2504.0) * 0.31)
		var end := 1.0 - smoothstep(2538.0, 2546.0, south)
		for x in range(1080, 1093):
			var delta := absf(x * SPACING - center_x)
			var index := z * WIDTH + x
			var paint := (1.0 - smoothstep(0.49, 2.7, delta)) * end
			trails[index] = maxi(trails[index], roundi(255 * paint))

func _inlet(head: Vector2, mouth: Vector2, inner: float, outer: float) -> void:
	var axis := mouth - head
	var margin := Vector2.ONE * (outer + 42.0)
	var start := Vector2i(((head.min(mouth) - margin) / SPACING).floor().max(Vector2.ZERO))
	var end := Vector2i(((head.max(mouth) + margin) / SPACING).ceil().min(Vector2.ONE * WIDTH))
	for z in range(start.y, end.y):
		for x in range(start.x, end.x):
			var p := Vector2(x, z) * SPACING
			var t := clampf((p - head).dot(axis) / axis.length_squared(), 0.0, 1.0)
			var delta := p - head.lerp(mouth, t)
			var width := lerpf(inner, outer, smoothstep(0.0, 1.0, t))
			var distance := delta.length() - width
			if distance > 40.0:
				continue
			var shore := distance + 2.1 * sin(p.x * 0.18 + p.y * 0.06) + 1.42 * cos(p.y * 0.27)
			var bank := 15.0 + 12.0 * smoothstep(-0.4, 0.4, sin(p.x * 0.037 + p.y * 0.029))
			if shore > bank:
				continue
			var floor_y := _read(x, z)
			var preserve := smoothstep(0.02, 0.35, trails[z * WIDTH + x] / 255.0)
			var beach := clampf(shore * 0.235, -7.4, 2.5)
			var y := minf(floor_y, lerpf(beach, floor_y, maxf(preserve, smoothstep(6.0, bank, shore))))
			if y >= floor_y:
				continue
			var index := z * WIDTH + x
			heights.encode_u16(index * 2, roundi((y + 60.0) * 65535.0 / 740.0))
			if y < 0.0:
				biomes[index] = 0
			elif y < 3.8:
				biomes[index] = 2
			elif shore < bank * 0.86:
				biomes[index] = 6

func height_at(x: float, z: float) -> float:
	var px := clampf(x / SPACING, 0, WIDTH - 1)
	var pz := clampf(z / SPACING, 0, WIDTH - 1)
	var ix := mini(floori(px), WIDTH - 2)
	var iz := mini(floori(pz), WIDTH - 2)
	return lerpf(
		lerpf(_read(ix, iz), _read(ix + 1, iz), px - ix),
		lerpf(_read(ix, iz + 1), _read(ix + 1, iz + 1), px - ix), pz - iz
	)

func surface_height_at(x: float, z: float) -> float:
	# Sample the actual detailed triangle, including stitched boundary heights.
	var tile_x := clampi(floori(x / CHUNK_SIZE), 0, CHUNKS - 1) * QUADS
	var tile_z := clampi(floori(z / CHUNK_SIZE), 0, CHUNKS - 1) * QUADS
	var px := clampf((x / SPACING - tile_x) / TERRAIN_STEP, 0.0, QUADS / TERRAIN_STEP)
	var pz := clampf((z / SPACING - tile_z) / TERRAIN_STEP, 0.0, QUADS / TERRAIN_STEP)
	var ix := mini(floori(px), QUADS / TERRAIN_STEP - 1)
	var iz := mini(floori(pz), QUADS / TERRAIN_STEP - 1)
	var sx := ix * TERRAIN_STEP
	var sz := iz * TERRAIN_STEP
	var u := px - ix
	var v := pz - iz
	var a := _edge_height(tile_x, tile_z, sx, sz)
	var b := _edge_height(tile_x, tile_z, sx + TERRAIN_STEP, sz)
	var c := _edge_height(tile_x, tile_z, sx, sz + TERRAIN_STEP)
	if u + v <= 1.0:
		return a + (b - a) * u + (c - a) * v
	var d := _edge_height(tile_x, tile_z, sx + TERRAIN_STEP, sz + TERRAIN_STEP)
	return d + (c - d) * (1.0 - u) + (b - d) * (1.0 - v)

func _edge_height(x: int, z: int, sx: int, sz: int) -> float:
	if sz == 0 or sz == QUADS:
		var dx := sx % HORIZON_STEP
		if dx != 0:
			return lerpf(_read(x + sx - dx, z + sz), _read(x + sx - dx + HORIZON_STEP, z + sz), float(dx) / HORIZON_STEP)
	if sx == 0 or sx == QUADS:
		var dz := sz % HORIZON_STEP
		if dz != 0:
			return lerpf(_read(x + sx, z + sz - dz), _read(x + sx, z + sz - dz + HORIZON_STEP), float(dz) / HORIZON_STEP)
	return _read(x + sx, z + sz)

func trail_at(x: float, z: float) -> float:
	# Match the shader's linear sampler instead of clearing square patches at the verge.
	var px := clampf(x / SPACING, 0.0, WIDTH - 1)
	var pz := clampf(z / SPACING, 0.0, WIDTH - 1)
	var ix := mini(floori(px), WIDTH - 2)
	var iz := mini(floori(pz), WIDTH - 2)
	var i := iz * WIDTH + ix
	return lerpf(lerpf(trails[i], trails[i + 1], px - ix),
		lerpf(trails[i + WIDTH], trails[i + WIDTH + 1], px - ix), pz - iz) / 255.0

func biome_at(x: float, z: float) -> int:
	var ix := clampi(roundi(x / SPACING), 0, WIDTH - 1)
	var iz := clampi(roundi(z / SPACING), 0, WIDTH - 1)
	return biomes[iz * WIDTH + ix]

func normal_at(x: float, z: float) -> Vector3:
	return _normal(roundi(x / SPACING), roundi(z / SPACING), 1)

func _read(x: int, z: int) -> float:
	return heights.decode_u16((clampi(z, 0, WIDTH - 1) * WIDTH + clampi(x, 0, WIDTH - 1)) * 2) * (740.0 / 65535.0) - 60.0

func _normal(x: int, z: int, step: int) -> Vector3:
	return Vector3(_read(x - step, z) - _read(x + step, z), 2.0 * step * SPACING,
		_read(x, z - step) - _read(x, z + step)).normalized()

func update_nearby(at: Vector3, velocity: Vector3) -> void:
	var tile := Vector2i(clampi(floori(at.x / CHUNK_SIZE), 0, CHUNKS - 1),
		clampi(floori(at.z / CHUNK_SIZE), 0, CHUNKS - 1))
	if tile == center:
		return
	center = tile
	var required: Array[Vector2i] = []
	for z in range(maxi(0, tile.y - 1), mini(CHUNKS, tile.y + 2)):
		for x in range(maxi(0, tile.x - 1), mini(CHUNKS, tile.x + 2)):
			var key := Vector2i(x, z)
			required.append(key)
			if not detailed.has(key):
				var mesh := _take_detail(key)
				var node := _show(mesh, key)
				# The visual mesh and collision use the same triangulation.
				node.create_trimesh_collision()
				var occluder := OccluderInstance3D.new()
				var surface := ArrayOccluder3D.new()
				var data := mesh.surface_get_arrays(0)
				surface.set_arrays(data[Mesh.ARRAY_VERTEX], data[Mesh.ARRAY_INDEX])
				occluder.occluder = surface
				node.add_child(occluder)
				detailed[key] = node
			if distant.has(key):
				distant[key].hide()
	for key: Vector2i in detailed.keys():
		if key in required:
			continue
		var node: Node3D = detailed[key]
		node.queue_free()
		detailed.erase(key)
		_ensure_distant(key)
		distant[key].show()
	var predicted := Vector2(at.x + velocity.x * 7.0, at.z + velocity.z * 7.0) / CHUNK_SIZE
	pending.clear()
	fringe.clear()
	for key: Vector2i in prepared.keys():
		var offset := (key - tile).abs()
		if maxi(offset.x, offset.y) > 2:
			prepared.erase(key)
	for z in range(maxi(0, tile.y - 2), mini(CHUNKS, tile.y + 3)):
		for x in range(maxi(0, tile.x - 2), mini(CHUNKS, tile.x + 3)):
			var key := Vector2i(x, z)
			if key not in required and not prepared.has(key) and key != worker_tile:
				fringe.append(key)
	fringe.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return (Vector2(a) + Vector2.ONE * 0.5).distance_squared_to(predicted) < (Vector2(b) + Vector2.ONE * 0.5).distance_squared_to(predicted))
	for z in CHUNKS:
		for x in CHUNKS:
			var key := Vector2i(x, z)
			if not distant.has(key) and not detailed.has(key):
				pending.append(key)
	pending.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return Vector2(a).distance_squared_to(predicted) < Vector2(b).distance_squared_to(predicted))

func build_horizon(budget_usec: int) -> void:
	_collect_detail(false)
	if worker < 0 and not fringe.is_empty():
		worker_tile = fringe.pop_front()
		worker = WorkerThreadPool.add_task(_prepare_detail.bind(worker_tile))
	var deadline := Time.get_ticks_usec() + budget_usec
	while not pending.is_empty() and Time.get_ticks_usec() < deadline:
		_ensure_distant(pending.pop_front())

func _prepare_detail(key: Vector2i) -> void:
	# The worker reads immutable pack samples. Resources and the scene tree stay on the main thread.
	worker_arrays = _geometry(key, TERRAIN_STEP)

func _collect_detail(wait: bool) -> void:
	if worker < 0 or (not wait and not WorkerThreadPool.is_task_completed(worker)):
		return
	WorkerThreadPool.wait_for_task_completion(worker)
	var offset := (worker_tile - center).abs()
	if maxi(offset.x, offset.y) <= 2:
		prepared[worker_tile] = worker_arrays
	worker_arrays = []
	worker_tile = Vector2i.MAX
	worker = -1

func _take_detail(key: Vector2i) -> ArrayMesh:
	if key == worker_tile:
		_collect_detail(true)
	if prepared.has(key):
		var arrays: Array = prepared[key]
		prepared.erase(key)
		return _mesh(arrays)
	return _chunk(key, TERRAIN_STEP)

func _exit_tree() -> void:
	if worker >= 0:
		WorkerThreadPool.wait_for_task_completion(worker)

func _ensure_distant(key: Vector2i) -> void:
	if not distant.has(key):
		distant[key] = _show(_chunk(key, HORIZON_STEP), key)

func _show(mesh: ArrayMesh, key: Vector2i) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = ground
	instance.position = Vector3(key.x * CHUNK_SIZE, 0, key.y * CHUNK_SIZE)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
	return instance

func _chunk(key: Vector2i, step: int) -> ArrayMesh:
	return _mesh(_geometry(key, step))

# A sheltered strip of meadow follows the pass below Skyfall's snow line.
static func skyfall_meadow(p: Vector2) -> float:
	var distance := ((p - Vector2(996, 536)) / Vector2(57, 33)).length_squared()
	return 1.0 - smoothstep(0.35, 1.0, distance)

func _ground_color(x: int, z: int) -> Color:
	var biome := biomes[z * WIDTH + x]
	var color: Color = SWATCHES[biome]
	if biome >= 7:
		color = color.lerp(Color("869545"), skyfall_meadow(Vector2(x, z) * SPACING))
	return color.srgb_to_linear()

func _geometry(key: Vector2i, step: int) -> Array:
	var side := QUADS / step + 1
	var vertex_count := side * side
	var positions := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	positions.resize(vertex_count)
	normals.resize(vertex_count)
	colors.resize(vertex_count)
	indices.resize((side - 1) * (side - 1) * 6)
	var index := 0
	for row in side:
		var local_z := row * step
		var z := key.y * QUADS + local_z
		for col in side:
			var local_x := col * step
			var x := key.x * QUADS + local_x
			var vertex := row * side + col
			var along_x := row == 0 or row == side - 1
			var border := along_x or col == 0 or col == side - 1
			var h := _read(x, z)
			var n := _normal(x, z, HORIZON_STEP if border else step)
			var tint: Color = _ground_color(x, z)
			if border:
				# Both LODs describe the same straight line between shared boundary samples.
				var offset := posmod((x if along_x else z), HORIZON_STEP)
				if offset != 0:
					var dx := offset if along_x else 0
					var dz := 0 if along_x else offset
					var x0 := x - dx
					var z0 := z - dz
					var x1 := x0 + (HORIZON_STEP if along_x else 0)
					var z1 := z0 + (0 if along_x else HORIZON_STEP)
					var blend := float(offset) / HORIZON_STEP
					h = lerpf(_read(x0, z0), _read(x1, z1), blend)
					n = _normal(x0, z0, HORIZON_STEP).lerp(_normal(x1, z1, HORIZON_STEP), blend).normalized()
					var start: Color = _ground_color(x0, z0)
					var finish: Color = _ground_color(x1, z1)
					tint = start.lerp(finish, blend)
			positions[vertex] = Vector3(local_x * SPACING, h, local_z * SPACING)
			normals[vertex] = n
			colors[vertex] = tint
			if col < side - 1 and row < side - 1:
				indices[index] = vertex
				indices[index + 1] = vertex + 1
				indices[index + 2] = vertex + side
				indices[index + 3] = vertex + 1
				indices[index + 4] = vertex + side + 1
				indices[index + 5] = vertex + side
				index += 6
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = positions
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays

func _mesh(arrays: Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
