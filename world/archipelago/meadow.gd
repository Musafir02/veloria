extends RefCounted

const SCATTER_STRIDE := 1097
const Terrain := preload("res://world/archipelago/terrain.gd")
const CARD_SHADER := preload("res://world/archipelago/meadow.gdshader")
const CARDS := preload("res://assets/archipelago/meadow_cards.png")

var width: float
var reach: float
var grid: int
var density := 1.0
var mesh := QuadMesh.new()
var cells := {}
var jobs := {}
var queue: Array[Vector2i] = []
var center := Vector2i.MAX
var radius: int
var distant: bool
var land: Terrain
var parent: Node3D
var last_eye := Vector3.INF
var last_view := Vector3.ZERO
var last_lens := Vector3.ZERO

func _init(terrain: Terrain, owner: Node3D, far_layer: bool) -> void:
	land = terrain
	parent = owner
	distant = far_layer
	width = 96.0 if distant else 48.0
	mesh.material = ShaderMaterial.new()
	mesh.material.shader = CARD_SHADER
	mesh.material.set_shader_parameter("cards", CARDS)

func set_density(fraction: float) -> void:
	if is_equal_approx(density, fraction):
		return
	density = fraction
	for node: MultiMeshInstance3D in cells.values():
		if node.multimesh:
			node.multimesh.visible_instance_count = ceili(node.multimesh.instance_count * density)

func configure(level: int, start: float) -> void:
	density = 1.0
	grid = [21, 27, 33][level] if distant else [27, 35, 42][level]
	reach = [140.0, 192.0, 234.0][level] if distant else [54.0, 74.0, 94.0][level]
	radius = ceili(reach / width)
	mesh.material.set_shader_parameter("start", start)
	mesh.material.set_shader_parameter("reach", reach)
	mesh.material.set_shader_parameter("outer", distant)

func clear() -> void:
	for patch in jobs.values():
		WorkerThreadPool.wait_for_task_completion(patch.task)
	jobs.clear()
	for node in cells.values():
		node.queue_free()
	cells.clear()
	queue.clear()
	center = Vector2i.MAX
	last_eye = Vector3.INF

func needs_scan(eye: Vector3, view: Vector3, lens: Vector3) -> bool:
	if queue.is_empty() or not jobs.is_empty():
		return false
	if lens == last_lens and eye.distance_squared_to(last_eye) < 4.0 and view.dot(last_view) > 0.999:
		return false
	last_eye = eye
	last_view = view
	last_lens = lens
	return true

func prepare(patch) -> void:
	var origin := Vector2(patch.cell) * width
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(patch.cell) + (81733 if distant else 13361)
	var step := width / grid
	var data := PackedFloat32Array()
	data.resize(grid * grid * 16)
	var count := 0
	for i in grid * grid:
		var index := (i * SCATTER_STRIDE) % (grid * grid)
		var x := index % grid
		var z := index / grid
		var offset := (Vector2(x, z) + Vector2(rng.randf(), rng.randf())) * step
		var p := origin + offset
		if p.x >= Terrain.WORLD_SIZE or p.y >= Terrain.WORLD_SIZE:
			continue
		var biome := land.biome_at(p.x, p.y)
		if biome >= 7 and Terrain.skyfall_meadow(p) > 0.52:
			biome = 3
		if biome < 3 or biome > 5 or land.trail_at(p.x, p.y) > 0.23:
			continue
		var n := land.normal_at(p.x, p.y)
		if n.y < 0.82:
			continue
		var y := land.surface_height_at(p.x, p.y)
		if y < 1.4 or Rect2(574.8, 1059, 10.6, 31.5).has_point(p) or Rect2(581.6, 1090.5, 3.2, 11.8).has_point(p):
			continue
		if ((p - Vector2(3548.83, 3171.88)) * Vector2(0.057, 0.040)).length_squared() < 0.94:
			continue
		var cover := sin(p.x * 0.23 + cos(p.y * 0.21)) * sin(p.y * 0.19 - 0.38)
		var sweep := sin(p.x * 0.31 + p.y * 0.54 + cover) * cos(p.y * 0.29 - p.x * 0.14)
		var tone := clampf(0.48 + 0.39 * cover + 0.19 * sweep + rng.randf_range(-0.17, 0.17), 0, 1)
		var color := Color(0.046, 0.147, 0.052).lerp(Color(0.41, 0.50, 0.042), tone)
		var kind := 0
		if biome != 3:
			color = color.lerp(Color(0.03, 0.14, 0.058), 0.56)
		if cover < -0.36 and sweep < -0.21 and rng.randf() < 0.57:
			kind = 3
			color = Color(0.23, 0.36, 0.048)
		elif biome != 5 and rng.randf() < 0.035 + 0.83 * smoothstep(0.39, 0.88, absf(sweep)):
			kind = 2 if sweep < -0.67 and cover < 0.15 else 1
		var span := rng.randf_range(1.12, 1.56) * step
		var height := rng.randf_range(0.52, 0.82) * (1.32 if distant else 1.0)
		if kind == 3:
			span *= 0.9
			height *= 1.95
		var base := count * 16
		data[base] = span
		data[base + 1] = n.x * height
		data[base + 3] = offset.x
		data[base + 5] = n.y * height
		data[base + 7] = y - 0.055
		data[base + 9] = n.z * height
		data[base + 10] = 1.0
		data[base + 11] = offset.y
		data[base + 12] = color.r
		data[base + 13] = color.g
		data[base + 14] = color.b
		data[base + 15] = float(kind) / 3.0
		count += 1
	data.resize(count * 16)
	patch.cards = data

func display(patch) -> void:
	var node := MultiMeshInstance3D.new()
	cells[patch.cell] = node
	parent.add_child(node)
	if patch.cards.is_empty():
		return
	node.position = Vector3(patch.cell.x * width, 0, patch.cell.y * width)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = mesh
	batch.instance_count = patch.cards.size() / 16
	batch.buffer = patch.cards
	batch.visible_instance_count = ceili(batch.instance_count * density)
	node.multimesh = batch
	node.extra_cull_margin = 4.5 if distant else 2.4
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = reach + node.get_aabb().size.length() * 0.5 + 3.0
