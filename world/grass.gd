extends Node3D

const Valley := preload("res://world/valley.gd")
const Flowers := preload("res://world/wildflowers.gd")
const TILE := 8
const RADIUS := 2
const GRID := 21
const COUNT := GRID * GRID
const FLOWERS := [Color("fffbe2"), Color("fffdf4"), Color("ffcd46")]

var land: Valley
var hero: Node3D
var active := {}
var pending: Array[Vector2i] = []
var center := Vector2i.MAX
var tuft: Mesh
var distant_tuft: Mesh
var bloom: Mesh
var filling := false
var grass_material := ShaderMaterial.new()

func build(terrain: Valley, target: Node3D) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	land = terrain
	hero = target
	grass_material.shader = preload("res://world/grass.gdshader")
	tuft = preload("res://assets/meadow/tuft.obj").duplicate()
	distant_tuft = preload("res://assets/meadow/tuft_far.obj").duplicate()
	tuft.surface_set_material(0,grass_material)
	distant_tuft.surface_set_material(0,grass_material)
	bloom = Flowers.blossom(grass_material,5,0.078,0.028,0.38)
	_refresh()
	for i in 9:
		_fill(pending.pop_front())

func _process(_delta: float) -> void:
	grass_material.set_shader_parameter("explorer", hero.global_position)
	_refresh()
	for patch: Node3D in active.values():
		if not patch.get_child_count():
			continue
		var center_xz := Vector2(patch.position.x,patch.position.z) + Vector2.ONE * TILE * 0.5
		var distance := center_xz.distance_squared_to(Vector2(hero.position.x,hero.position.z))
		var blades: MultiMesh = patch.get_child(0).multimesh
		if distance > 121 and blades.mesh == tuft:
			blades.mesh = distant_tuft
		elif distance < 81 and blades.mesh == distant_tuft:
			blades.mesh = tuft
	if not filling and not pending.is_empty():
		filling = true
		await _fill(pending.pop_front(), true)
		filling = false

func _refresh() -> void:
	var cell := Vector2i(floori(hero.position.x / TILE), floori(hero.position.z / TILE))
	if cell == center:
		return
	center = cell
	pending.clear()
	for key: Vector2i in active.keys():
		var distance := (key - cell).abs()
		if maxi(distance.x, distance.y) > RADIUS:
			active[key].queue_free()
			active.erase(key)
	for ring in RADIUS + 1:
		for z in range(-ring, ring + 1):
			for x in range(-ring, ring + 1):
				var key := cell + Vector2i(x, z)
				if maxi(absi(x), absi(z)) == ring and not active.has(key):
					pending.append(key)

func _batch(parent: Node3D, mesh: Mesh, count: int) -> MultiMesh:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = mesh
	batch.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.multimesh = batch
	node.visibility_range_end = 21.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return batch

func _fill(cell: Vector2i, stream := false) -> void:
	var patch := Node3D.new()
	add_child(patch)
	active[cell] = patch
	patch.position = Vector3(cell.x * TILE, 0, cell.y * TILE)
	if patch.position.z < -240 or patch.position.z > 235:
		return
	var count := COUNT
	var blades := _batch(patch, tuft, count)
	var petals := _batch(patch, bloom, 96)
	var total := 0
	var flowers := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(cell)
	blades.visible_instance_count = 0
	petals.visible_instance_count = 0
	for i in count:
		if stream and i > 0 and i % 221 == 0:
			await get_tree().process_frame
			if not is_instance_valid(patch):
				return
		var u := i % GRID + rng.randf_range(0.11,0.89)
		var v := floorf(float(i) / GRID) + rng.randf_range(0.11,0.89)
		var offset := Vector3(u,0,v) * (float(TILE) / GRID)
		var p := patch.position + offset
		var y := land.height_at(p.x, p.z)
		var verge := land.path_distance(p.x,p.z) + land.noise.get_noise_2d(p.x*16,p.z*16) * 0.46
		if p.z < -221 or p.z > 235 or y < 1.0 or verge < rng.randf_range(0.96,1.38):
			continue
		if absf(land.height_at(p.x + 1, p.z) - y) > 0.62 or absf(land.height_at(p.x, p.z + 1) - y) > 0.62:
			continue
		if absf(p.x - 17) < 2.1 and absf(p.z + 5) < 8.7:
			continue
		if absf(p.x) < 2.95 and absf(p.z - land.BRIDGE_Z) < 14.4:
			continue
		if Vector2(p.x,p.z).distance_to(land.Atlas.VAULT) < 18:
			continue
		if Vector2(p.x, p.z).distance_to(land.FORT) < 14:
			continue
		var n := land.noise.get_noise_2d(p.x * 9, p.z * 9)
		var growth := (0.47 + 0.53 * smoothstep(1.05,2.38,verge)) * smoothstep(0.96,1.36,y + 0.13*n)
		var s := (rng.randf_range(0.88,1.16) + n * 0.23) * growth
		offset.y = y - 0.065
		var pose := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1,s,1)), offset)
		blades.set_instance_transform(total, pose)
		var tone := clampf(0.51 + n * 0.64 + rng.randf_range(-0.095,0.095), 0, 1)
		var pixel := Vector2i(floori(p.x),floori(p.z)) + Vector2i.ONE * Valley.EXTENT
		var shade := land.shade.get_pixelv(pixel.clamp(Vector2i.ZERO,land.shade.get_size()-Vector2i.ONE)).r
		var tint := Color("53ac61").lerp(Color("bcdf56"),tone).srgb_to_linear()
		blades.set_instance_color(total,tint.lerp(Color("185d51").srgb_to_linear(),0.68*(1.0-shade)))
		total += 1
		if n > 0.26 and i % 6 == 0 and flowers < petals.instance_count:
			petals.set_instance_transform(flowers, pose)
			petals.set_instance_color(flowers, FLOWERS[absi(floori(p.x / 6) + floori(p.z / 8)) % 3].srgb_to_linear())
			flowers += 1
	blades.visible_instance_count = total
	petals.visible_instance_count = flowers
