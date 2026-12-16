extends Node3D

const Valley := preload("res://world/valley.gd")
const TILE := 16
const RADIUS := 2
const COUNT := 1390
const FLOWERS := [Color("fffbcf"), Color("ffb224"), Color("b599ff")]

var land: Valley
var hero: Node3D
var active := {}
var pending: Array[Vector2i] = []
var center := Vector2i.MAX
var tuft: Mesh
var bloom: Mesh
var rng := RandomNumberGenerator.new()
var grass_material := ShaderMaterial.new()

func build(terrain: Valley, target: Node3D) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	land = terrain
	hero = target
	grass_material.shader = preload("res://world/grass.gdshader")
	tuft = _clump(false)
	bloom = _clump(true)
	_refresh()
	for i in 9:
		_fill(pending.pop_front())

func _process(_delta: float) -> void:
	grass_material.set_shader_parameter("explorer", hero.global_position)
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
	var count := 5 if flower else 7
	for i in count:
		var angle := TAU * i / count
		var side := Vector3(cos(angle), 0, sin(angle))
		var across := side.cross(Vector3.UP)
		var root := side * (0.105 + 0.072 * sin(i * 2.9))
		var tip := side * (0.21 + 0.08 * cos(i * 7.0)) + Vector3.UP * (0.44 + 0.18 * sin(i * 4.0))
		var half := 0.034
		if flower:
			var hub := Vector3.UP * 0.45
			var edge := hub + side * 0.078 + Vector3.UP * 0.036
			for petal: Vector3 in [hub, edge - across * 0.034, edge + across * 0.034]:
				st.set_uv(Vector2(1, 1))
				st.add_vertex(petal)
			continue
		var waist := root.lerp(tip,0.52) - side * 0.052
		var idx := i * 5
		for t in [0.0,0.52]:
			var center := root if t == 0.0 else waist
			for edge: int in [-1,1]:
				st.set_uv(Vector2(0,t))
				st.add_vertex(center + across * half * edge * (1-t*0.72))
		st.set_uv(Vector2(0,1))
		st.add_vertex(tip)
		for index in [0,1,2,2,1,3,2,3,4]:
			st.add_index(idx + index)
	if flower:
		for stem: Vector3 in [Vector3(-0.012,0,0), Vector3(0.012,0,0), Vector3.UP * 0.45]:
			st.set_uv(Vector2(-1, stem.y / 0.45))
			st.add_vertex(stem)
	st.set_material(grass_material)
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
	if patch.position.z < -240 or patch.position.z > 235:
		return
	var count := 960 if OS.has_feature("mobile") else COUNT
	var blades := _batch(patch, tuft, count)
	var petals := _batch(patch, bloom, 320)
	var total := 0
	var flowers := 0
	rng.seed = hash(cell)
	for i in count:
		var offset := Vector3(rng.randf() * TILE, 0, rng.randf() * TILE)
		var p := patch.position + offset
		var y := land.height_at(p.x, p.z)
		if p.z < -221 or p.z > 235 or y < 1.0 or land.path_distance(p.x, p.z) < rng.randf_range(1.45, 2.45):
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
		var s := rng.randf_range(0.64, 1.3) + n * 0.39
		offset.y = y - 0.04
		var pose := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), offset)
		blades.set_instance_transform(total, pose)
		var tone := clampf(0.44 + n * 0.78 + rng.randf_range(-0.16, 0.16), 0, 1)
		blades.set_instance_color(total, Color("297957").lerp(Color("b1cd59"), tone).srgb_to_linear())
		total += 1
		if n > 0.22 and flowers < petals.instance_count:
			petals.set_instance_transform(flowers, pose)
			petals.set_instance_color(flowers, FLOWERS[absi(floori(p.x / 6) + floori(p.z / 8)) % 3].srgb_to_linear())
			flowers += 1
	blades.visible_instance_count = total
	petals.visible_instance_count = flowers
