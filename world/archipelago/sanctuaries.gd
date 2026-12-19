extends RefCounted

const Oak := preload("res://world/archipelago/oak.gd")
const Terrain := preload("res://world/archipelago/terrain.gd")
const Pieces := preload("res://world/pieces.gd")
const Botanical := preload("res://world/botanical.gd")
const SHALE := Color("646964")
const CAVE := Color("434e4d")
const LEAF := Color("c2cb81")

var land: Terrain
var stone := ShaderMaterial.new()
var fern: Mesh
var shrub: Mesh
var oak: Mesh
var veteran: Mesh
var roots: Mesh
var outcrop: Mesh

func prepare(terrain: Terrain, botanist: Botanical) -> void:
	land = terrain
	stone.shader = preload("res://world/archipelago/landmark_stone.gdshader")
	stone.set_shader_parameter("relief", preload("res://assets/archipelago/ground_detail.png"))
	stone.set_shader_parameter("brush", preload("res://assets/nature/brush.png"))
	oak = Oak.new().build(1)
	veteran = Oak.new().build(3)
	roots = carving(preload("res://assets/archipelago/forest_roots.glb"))
	outcrop = carving(preload("res://assets/archipelago/weathered_rock.glb"))
	var rubble := stone.duplicate() as ShaderMaterial
	rubble.set_shader_parameter("loose_stone", true)
	outcrop.surface_set_material(0, rubble)
	fern = botanist._models(preload("res://assets/meadow/Fern_1.gltf"), "herb", true)[0]
	var leaf_material := ShaderMaterial.new()
	leaf_material.shader = preload("res://world/archipelago/grass.gdshader")
	leaf_material.set_shader_parameter("sight", 39.0)
	shrub = preload("res://world/archipelago/plant_meshes.gd").shrub(leaf_material)

# Each Sculta assembly is baked to a single indexed surface with vertex tints.
func carving(scene: PackedScene) -> Mesh:
	var root := scene.instantiate()
	var source := root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var mesh := source.mesh
	root.free()
	mesh.surface_set_material(0, stone)
	return mesh

func _place(site: Pieces, scene: PackedScene, label: String, yaw := 0.0) -> void:
	var art := MeshInstance3D.new()
	art.name = label
	art.rotation.y = yaw
	art.mesh = carving(scene)
	site.add_child(art)

func monarch(site: Pieces, tree: Mesh) -> void:
	_place(site, preload("res://assets/archipelago/fallen_monarch.glb"), "CarvedMonarch", PI)
	# Low-cost fitted proxies follow the torso, neck, bracer, palm and fingers.
	for bounds in [
		[Vector3(-6.2, 1.8, -2.5), Vector3(21.8, 8.6, 9.3)],
		[Vector3(3.3, 3.5, -2.4), Vector3(7.2, 8.2, 6.5)],
		[Vector3(-6.2, 2.6, 4.4), Vector3(7.4, 6.7, 7.0)],
		[Vector3(-3.9, 1.36, 9.1), Vector3(5.7, 5.0, 5.3)],
		[Vector3(-1.55, 0.76, 13.5), Vector3(7.4, 3.2, 5.1)],
		[Vector3(-0.6, 0.32, 17.6), Vector3(7.2, 2.8, 4.4)],
		[Vector3(9.5, 9.1, -1.7), Vector3(8.3, 9.1, 7.9)]
	]:
		site.barrier(Basis(Vector3.UP, PI) * bounds[0], bounds[1])
	for p: Vector2 in [Vector2(7, -26), Vector2(-7, -23), Vector2(14, -18), Vector2(-14, -9), Vector2(9, 10), Vector2(-13, 8)]:
		var base := Vector3(p.x, _ground(site, p.x, p.y) - 0.08, p.y)
		var slope := Basis(Vector3.FORWARD, sin(p.y) * 0.33)
		site.put(outcrop, base, Vector3(2.46, 1.18, 1.63), Color("d3d3c6"), slope * Basis(Vector3.UP, p.x))
		site.put(outcrop, base + Vector3(1.1, -0.18, -0.99), Vector3(1.37, 0.91, 0.78),
			Color("d2d7cc"), slope * Basis(Vector3.UP, p.y))
	# Debris caught between the knuckles marks where the hand broke the path.
	for p: Vector2 in [Vector2(4.41, -19.73), Vector2(2.85, -19.94), Vector2(0.65, -19.87), Vector2(-2.71, -19.29)]:
		var base := Vector3(p.x, _ground(site, p.x, p.y), p.y)
		var angle := Basis(Vector3.UP, p.x * 2.43)
		var scale := 0.35 + 0.19 * sin(p.x * 2.16)
		site.put(outcrop, base, Vector3(1.51, 0.71, 1.0) * scale, Color("b9b79c"), angle)
		site.put(fern, base + Vector3.FORWARD * 0.3, Vector3.ONE * (scale + 0.23) / fern.get_aabb().end.y, LEAF, angle)
	_garden(site, tree, [
		Vector3(6.9, -33.9, 14.8), Vector3(-8.1, -34.7, 12.4),
		Vector3(17.2, -29, 12.1), Vector3(-14, -26, 10.8), Vector3(12.6, -21, 10.5), Vector3(-17, -20, 10.8),
		Vector3(15.5, -9, 11.0), Vector3(-19, -1, 13.0), Vector3(18, 11, 11.0),
		Vector3(-13, 18, 12.8), Vector3(-18, 10, 11.4), Vector3(16, 18, 14.1),
		Vector3(21, 11, 15.2), Vector3(23, -22, 13.2), Vector3(-24, 3, 10.8)
	], [Vector2(1, -34.3), Vector2(9.1, -34.7), Vector2(-8, -28), Vector2(6, -27), Vector2(11, -19), Vector2(-12, -14),
		Vector2(-9, -6), Vector2(13, -4), Vector2(-15, 8), Vector2(9, 14)])
	var bounce := _add_light(site, Vector3(1, 12.2, -14.5), Color("ffdfa4"), 4.2, 35.0)
	bounce.omni_attenuation = 0.62

func hollow(site: Pieces, tree: Mesh, crystal: Mesh) -> void:
	var shell := _begin()
	shell.set_smooth_group(0)
	var slices := [
		Vector4(0, 10, 5.5, 5.5), Vector4(-0.8, 6, 5.3, 5.2), Vector4(-1.0, 2, 5.0, 5.5),
		Vector4(-0.5, -2, 5.55, 5.9), Vector4(0.0, -6.5, 5.25, 5.65),
		Vector4(0.4, -11.5, 4.75, 4.95), Vector4(0.55, -16.5, 3.3, 3.65),
		Vector4(0.3, -20.7, 1.5, 1.8), Vector4(0.25, -22.2, 0.33, 0.35)
	]
	const SEGMENTS := 12
	var ribs: Array[PackedVector3Array] = []
	for i in slices.size():
		var s: Vector4 = slices[i]
		var rib := PackedVector3Array()
		for j in SEGMENTS + 1:
			var angle := PI * j / SEGMENTS
			var variation := 1.0 + 0.11 * sin(i * 2.23 + j * 1.93)
			var x := s.x + cos(angle) * s.z * variation
			var z := s.y + 0.36 * sin(j * 1.47 + i)
			var base := _ground(site, x, z)
			rib.append(Vector3(x, base - 0.42 + pow(sin(angle), 0.72) * s.w * variation, z))
		ribs.append(rib)
	for i in range(ribs.size() - 1):
		for j in SEGMENTS:
			var color := CAVE.lerp(SHALE, maxf(0.0, 0.55 - i * 0.082) + 0.10 * sin(i * 3.1 + j))
			_quad(shell, ribs[i][j + 1], ribs[i][j], ribs[i + 1][j + 1], ribs[i + 1][j], color, 0.28)
	var last := ribs[-1]
	var plug := Vector3(0.25, _ground(site, 0.25, -22.5) - 0.55, -22.5)
	for j in SEGMENTS:
		_triangle(shell, last[j + 1], last[j], plug, CAVE.darkened(0.3), 0.0)
	var tunnel := _install(site, "CrystalHollowShell", shell, stone)
	var collision := tunnel.mesh.create_trimesh_shape()
	collision.backface_collision = true
	site._collide(Vector3.ZERO, collision, Basis.IDENTITY)

	_place(site, preload("res://assets/archipelago/crystal_portal.glb"), "CrystalPortal")
	# The original shell remains the collidable ceiling and follows the hillside.
	for side: float in [-1.0, 1.0]:
		var z := 12.44 + 0.41 * side
		site.barrier(Vector3(5.78 * side, -2.74, z), Vector3(1.85, 5.2, 1.66), Basis(Vector3.UP, -side * 0.122))
		site.barrier(Vector3(8.67 * side, -2.29, 11.5), Vector3(4.18, 6.3, 5.0))
		site.barrier(Vector3(7.86 * side, -4.55, 14.6), Vector3(3.19, 2.3, 2.4))
		for row in 6:
			var x := (6.24 + row * 0.40) * side
			var depth := 9.3 - row * 4.68
			var y := _ground(site, x, depth)
			site.barrier(Vector3(x, y + 2.7, depth), Vector3(3.74, 6.3, 4.92))
	var bounce := _add_light(site, Vector3(-1.6, 0.93, 18.6), Color("ffdea4"), 3.5, 15.6)
	bounce.omni_attenuation = 0.75
	_stream(site)
	# These ferns grow from two fissures above the banks of the entrance.
	for p: Vector3 in [Vector3(-6.49, -4.61, 15.71), Vector3(-5.36, -4.52, 14.54),
			Vector3(6.15, -4.43, 15.63), Vector3(7.31, -4.31, 16.31)]:
		site.put(fern, p, Vector3.ONE * 1.13 / fern.get_aabb().end.y, Color("ebefa8"), Basis(Vector3.UP, p.x))
	for cluster: Vector3 in [
		Vector3(4.18, 13.43, 2.18), Vector3(-3.42, 10.8, 1.26), Vector3(4.12, 8.0, 1.27), Vector3(-2.19, 4.24, 1.16), Vector3(3.35, 2.6, 1.38),
		Vector3(-3.15, -1.5, 1.46), Vector3(2.6, -8.05, 1.65), Vector3(-2.42, -13.4, 1.05)
	]:
		var p := Vector3(cluster.x, _ground(site, cluster.x, cluster.y) - 0.12, cluster.y)
		for i in 5:
			var angle := 2.399 * i
			var scale := cluster.z * (1.0 if i == 0 else 0.40 + 0.095 * (i % 3))
			var offset := Vector3(cos(angle), 0, sin(angle)) * 0.22 * i
			var rake := Basis(Vector3.UP, angle) * Basis(Vector3.FORWARD, 0.075 + 0.16 * i)
			site.put(crystal, p + offset, Vector3(0.224 * scale, scale, 0.237 * scale), Color("63fbe1").lerp(Color("45bdb5"), 0.10 * i), rake)
		if cluster.y > 10 or (cluster.x > 0 and cluster.y < 5):
			_add_light(site, p + Vector3(-0.5, 1.25, 0.22), Color("4deddc"), 2.35, 6.9)
	_garden(site, tree, [Vector3(-8.4, 26, 12.4), Vector3(10.3, 22.7, 14.1), Vector3(-16, 26, 10.4), Vector3(12.6, 12.9, 10.2), Vector3(-15, 8, 11.2),
		Vector3(16, -8, 11.6), Vector3(-13.2, -11.5, 10.5)], [Vector2(5.2, 25.3), Vector2(-6.5, 24.9), Vector2(-7.4, 20), Vector2(7.9, 17),
		Vector2(-5.7, 14.7), Vector2(-8.3, 12.5), Vector2(8.0, 11.0), Vector2(6.9, 5.5), Vector2(-6.8, 6.2)])

func _stream(site: Pieces) -> void:
	var water := _begin()
	for i in 37:
		var a := _bank_point(site, i)
		var b := _bank_point(site, i + 1)
		var width_a := _rill_width(i)
		var width_b := _rill_width(i + 1)
		var vertices := [a - Vector3.RIGHT * width_a, a + Vector3.RIGHT * width_a,
			b - Vector3.RIGHT * width_b, b + Vector3.RIGHT * width_b]
		var uv := [Vector2(0, i * 0.77), Vector2(1, i * 0.77), Vector2(0, (i + 1) * 0.77), Vector2(1, (i + 1) * 0.77)]
		for j in [0, 1, 2, 1, 3, 2]:
			water.set_uv(uv[j])
			water.add_vertex(vertices[j])
		for side: float in [-1.0, 1.0]:
			var p := a + Vector3.RIGHT * (width_a + 0.12) * side
			# Trace the bank itself, including the downhill end of the stone.
			var bed := _ground(site, p.x, p.z)
			var grade := _ground(site, p.x, p.z - 0.5) - _ground(site, p.x, p.z + 0.5)
			var worn := 0.29 + 0.18 * sin(i * 1.67 + 2.7 * side)
			var depth := 0.27 + 0.13 * sin(i * 1.15 - side) + absf(a.y - bed) * 0.66
			var axes := Basis(Vector3.RIGHT, atan(grade)) * Basis(Vector3.UP, sin(i * 1.7 + side) * 0.42)
			p.y = minf(bed, a.y) - 0.07
			site.put(outcrop, p, Vector3(worn, depth, 0.75), Color("acb5b5"), axes)
	var material := ShaderMaterial.new()
	material.shader = preload("res://world/archipelago/hollow_stream.gdshader")
	_install(site, "ShallowRill", water, material).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _rill_width(row: int) -> float:
	var pools := 0.18 * cos(row * 0.48) + 0.15 * sin(row * 0.87)
	return lerpf(1.31, 0.52, smoothstep(0.0, 35.0, row)) * smoothstep(-0.5, 3.0, row) + pools

func _bank_point(site: Pieces, row: int) -> Vector3:
	var z := 21.5 - row * 1.01
	var x := 2.8 + 0.74 * cos(row * 0.17) - row * 0.030 + 0.53 * sin(row * 0.45)
	var width := _rill_width(row)
	var y := _ground(site, x, z) + 0.06
	# Keep the surface just above the bed at both edges.
	y = maxf(y, _ground(site, x - width, z) + 0.022)
	y = maxf(y, _ground(site, x + width, z) + 0.022)
	return Vector3(x, y, z)

func _garden(site: Pieces, tree: Mesh, canopy: Array, understory: Array) -> void:
	for i in canopy.size():
		var item: Vector3 = canopy[i]
		var framing := i == 0 and item.y < 0.0
		var trunk := veteran if framing else (oak if i % 3 == 2 else tree)
		var base := Vector3(item.x, _ground(site, item.x, item.y) - 0.14, item.y)
		var scale := item.z / trunk.get_aabb().end.y
		var normal := land.normal_at(site.position.x + item.x, site.position.z + item.y)
		# Turn the lowest bough away from the center of the approach.
		var yaw := Basis(Vector3.UP, PI - 0.54 if framing else item.x * 0.49 + item.y * 0.21)
		var angle := Basis(Vector3.FORWARD, 0.082 * sin(item.y)) * yaw
		var spread := 1.45 if framing else 1.46 + 0.22 * cos(item.x)
		var tint := Color("c4d7a1").lerp(Color("ffedb8"), 0.5 + 0.5 * sin(item.x * 1.18))
		site.put(trunk, base, Vector3(spread, 1.31 if framing else 1.0, 1.31) * scale, tint, angle)
		var root_scale := item.z * (0.73 if trunk == oak else 0.90)
		site.put(roots, base + Vector3.UP * 0.12, Vector3.ONE * root_scale, Color("c9bfb2"),
			Basis(Quaternion(Vector3.UP, normal)) * yaw)
		site.barrier(base + Vector3.UP * item.z * 0.14, Vector3(0.086, 0.29, 0.086) * item.z)
		for j in 4:
			var p := Vector2(item.x, item.y) + Vector2.from_angle(i + j * 1.7) * (1.1 + 0.21 * j)
			if land.trail_at(site.position.x + p.x, site.position.z + p.y) < 0.14:
				site.put(fern, Vector3(p.x, _ground(site, p.x, p.y) - 0.08, p.y),
					Vector3.ONE * (0.56 + 0.29 * sin(i + j)) / fern.get_aabb().end.y, LEAF, yaw)
	for center: Vector2 in understory:
		var cover := fern if int(absf(center.x + center.y)) % 3 != 0 else shrub
		var plants := site
		if cover == shrub:
			plants = Pieces.new()
			site.add_child(plants)
		for i in 6:
			var p := center + Vector2.from_angle(i * 2.4) * (0.32 + i * 0.34)
			if land.trail_at(site.position.x + p.x, site.position.z + p.y) > 0.20:
				continue
			var height := 0.38 + (0.5 + 0.5 * sin(i * 2.9 + center.x)) * 0.77
			plants.put(cover, Vector3(p.x, _ground(site, p.x, p.y) - 0.05, p.y),
				Vector3.ONE * height / cover.get_aabb().end.y, LEAF.lightened(float(i % 3) * 0.15), Basis(Vector3.UP, i * 2.17))
		if cover == shrub:
			plants.finish(43.0, false)

func _ground(site: Pieces, x: float, z: float) -> float:
	return land.surface_height_at(site.position.x + x, site.position.z + z) - site.position.y

func _add_light(site: Pieces, at: Vector3, tint: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = tint
	light.light_energy = energy
	light.omni_range = reach
	light.omni_attenuation = 1.38
	light.distance_fade_enabled = true
	light.distance_fade_begin = 42.0
	light.distance_fade_length = 25.0
	site.add_child(light)
	return light

func _begin() -> SurfaceTool:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(-1)
	return mesh

func _install(parent: Node3D, label: String, builder: SurfaceTool, material: Material) -> MeshInstance3D:
	builder.generate_normals()
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = builder.commit()
	node.material_override = material
	parent.add_child(node)
	return node

func _quad(mesh: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color, moss: float) -> void:
	_triangle(mesh, a, b, c, tint, moss)
	_triangle(mesh, b, d, c, tint, moss)

func _triangle(mesh: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color, moss: float) -> void:
	var color := tint.srgb_to_linear()
	color.a = moss
	mesh.set_color(color)
	mesh.add_vertex(a)
	mesh.add_vertex(b)
	mesh.add_vertex(c)
