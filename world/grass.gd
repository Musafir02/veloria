extends Node3D

const Valley := preload("res://world/valley.gd")
const TILE := 20
const RADIUS := 2
const COUNT := 730
const FLOWERS := [Color("fffbcf"), Color("ffb224"), Color("b599ff")]

var land: Valley
var hero: Node3D
var active := {}
var pending: Array[Vector2i] = []
var center := Vector2i.MAX
var tuft: Mesh
var bloom: Mesh
var rng := RandomNumberGenerator.new()

func build(terrain: Valley, target: Node3D) -> void:
	land = terrain
	hero = target
	tuft = _clump(false)
	bloom = _clump(true)
	_refresh()
	for i in 9:
		_fill(pending.pop_front())

func _process(_delta: float) -> void:
	_refresh()
	if not pending.is_empty():
		_fill(pending.pop_front())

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

func _clump(flower: bool) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 5:
		var angle := TAU * i / 5
		var side := Vector3(cos(angle), 0, sin(angle))
		var across := side.cross(Vector3.UP)
		var root := side * 0.17
		var tip := side * 0.36 + Vector3.UP * (0.32 + 0.09 * sin(i * 7.0))
		var half := 0.064
		if flower:
			root = Vector3.UP * 0.32
			tip = root + side * 0.12 + Vector3.UP * 0.075
			half = 0.05
		for point: Vector3 in [root - across * half, root + across * half, tip]:
			st.set_uv(Vector2(0, 1 if point == tip or flower else 0))
			st.add_vertex(point)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://world/grass.gdshader")
	st.set_material(mat)
	return st.commit()

func _batch(parent: Node3D, mesh: Mesh, count: int) -> MultiMesh:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = mesh
	batch.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.multimesh = batch
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return batch

func _fill(cell: Vector2i) -> void:
	var patch := Node3D.new()
	add_child(patch)
	active[cell] = patch
	patch.position = Vector3(cell.x * TILE, 0, cell.y * TILE)
	var blades := _batch(patch, tuft, COUNT)
	var petals := _batch(patch, bloom, 180)
	var total := 0
	var flowers := 0
	rng.seed = hash(cell)
	for i in COUNT:
		var offset := Vector3(rng.randf() * TILE, 0, rng.randf() * TILE)
		var p := patch.position + offset
		var y := land.height_at(p.x, p.z)
		if y < 1.0 or land.path_distance(p.x, p.z) < rng.randf_range(1.45, 2.45):
			continue
		if absf(land.height_at(p.x + 1, p.z) - y) > 0.62 or absf(land.height_at(p.x, p.z + 1) - y) > 0.62:
			continue
		if absf(p.x) < 2.95 and absf(p.z - land.BRIDGE_Z) < 14.4:
			continue
		if Vector2(p.x, p.z).distance_to(land.FORT) < 14:
			continue
		var n := land.noise.get_noise_2d(p.x * 9, p.z * 9)
		var s := rng.randf_range(0.56, 1.35) + n * 0.35
		offset.y = y - 0.04
		var pose := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), offset)
		blades.set_instance_transform(total, pose)
		blades.set_instance_color(total, Color("589529").lerp(Color("c8dc49"), clampf(0.45 + n * 0.6 + rng.randf_range(-0.18, 0.18), 0, 1)).srgb_to_linear())
		total += 1
		if n > 0.31 and flowers < petals.instance_count:
			petals.set_instance_transform(flowers, pose)
			petals.set_instance_color(flowers, FLOWERS[absi(floori(p.x / 6) + floori(p.z / 8)) % 3].srgb_to_linear())
			flowers += 1
	blades.visible_instance_count = total
	petals.visible_instance_count = flowers
