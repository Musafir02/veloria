extends Node3D

const Valley := preload("res://world/valley.gd")
const Pieces := preload("res://world/pieces.gd")
const BRUSH := preload("res://assets/nature/brush.png")
const IMPACT := Vector3(0, 0, 6)

var surface := ShaderMaterial.new()
var hero: CharacterBody3D
var spray: CPUParticles3D
var wake := 0.0

func build(land: Valley, explorer: CharacterBody3D) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	hero = explorer
	var plane := PlaneMesh.new()
	plane.size = Vector2(1800, 1800)
	plane.subdivide_width = 48
	plane.subdivide_depth = 240
	surface.shader = preload("res://world/water.gdshader")
	surface.set_shader_parameter("brush", BRUSH)
	surface.set_shader_parameter("basin", _water_map(land))
	surface.set_shader_parameter("map_size", Valley.EXTENT * 2 + Valley.STEP)
	var origin := Vector3(Valley.FALLS.x, 0, Valley.FALLS.y)
	surface.set_shader_parameter("impact", Valley.FALLS + Vector2(0, IMPACT.z))
	_add_mesh(plane, surface, Vector3.ZERO)
	_cascade(origin)
	for p: Vector2 in land.Atlas.FALLS.slice(1):
		var bottom := Vector3(p.x,land.height_at(p.x,p.y),p.y)
		var source := bottom + Vector3(0,0,-2.0)
		_cascade(source,0.42)
		var shelf := Pieces.new()
		add_child(shelf)
		for side: int in [-1,1]:
			for j in 3:
				var rock := bottom + Vector3(side*(4.0+j*1.1),3.1-j,-2.9)
				shelf.put(shelf.blob,rock,Vector3(3.7,12-j*1.8,4),Color("647771"))
				shelf.put(shelf.blob,rock+Vector3.UP*(5.2-j),Vector3(3.9,1.9,4.5),Color("438252"))
		shelf.finish(200)
		var pool := CylinderMesh.new()
		pool.height = 0.12
		pool.top_radius = 4.0
		pool.bottom_radius = 3.8
		var pool_mat := StandardMaterial3D.new()
		pool_mat.albedo_color = Color("2d9eaa")
		pool_mat.roughness = 0.21
		_add_mesh(pool,pool_mat,bottom + Vector3(0,0.04,1.25))
		var veil := _spray(21,1.16,2.1,0.49)
		veil.position = bottom
		veil.visibility_range_end = 90
		veil.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		veil.emission_box_extents = Vector3(2.5,0.12,0.36)
	_rocks(origin)
	_lilies(land)
	var mist := _spray(64, 1.55, 3.6, 0.78)
	mist.position = origin + IMPACT
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	mist.emission_box_extents = Vector3(7.2, 0.2, 0.8)
	mist.preprocess = 1.5
	spray = _spray(17, 0.56, 2.3, 0.075)
	spray.gravity = Vector3.DOWN * 9.8
	spray.emitting = false

# The red channel stores bed elevation. Green and blue carry river flow.
# Sampling this grid avoids a screen-depth copy on mobile.
func _water_map(land: Valley) -> ImageTexture:
	var grid := Image.create(Valley.WIDTH, Valley.WIDTH, false, Image.FORMAT_RGB8)
	for col in Valley.WIDTH:
		var x := col * Valley.STEP - Valley.EXTENT
		var tangent := Vector2(2, land.river(x + 1) - land.river(x - 1)).normalized()
		for row in Valley.WIDTH:
			var z := row * Valley.STEP - Valley.EXTENT
			var height := land.heights[row * Valley.WIDTH + col]
			var flow := tangent * (1.0 - smoothstep(7, 14, absf(z - land.river(x))))
			flow *= smoothstep(22, 39, Vector2(x, z).distance_to(Valley.LAKE))
			grid.set_pixel(col, row, Color(clampf((height + 7) / 10, 0, 1), 0.5 + flow.x * 0.5, 0.5 + flow.y * 0.5))
	return ImageTexture.create_from_image(grid)

func _add_mesh(mesh: Mesh, material: Material, point: Vector3) -> void:
	var model := MeshInstance3D.new()
	model.mesh = mesh
	model.position = point
	model.material_override = material
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(model)

func _cascade(origin: Vector3, factor := 1.0) -> void:
	var curtain := SurfaceTool.new()
	curtain.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 25:
		var t := row / 24.0
		for col in 41:
			var u := col / 40.0
			var x := (u - 0.5) * (15 + t * 2)
			var lip := 0.34 * sin(2.2 * x) + 0.32 * cos(0.94 * x)
			var z := lerpf(-7, 0, t * 8) if t < 0.125 else sqrt((t - 0.125) / 0.875) * IMPACT.z
			curtain.set_uv(Vector2(u, t))
			curtain.add_vertex(Vector3(x, 22.12 - maxf(0, t - 0.125) * 26, z + lip + 0.75) * factor)
			if row < 24 and col < 40:
				var a := row * 41 + col
				for index in [a, a + 1, a + 41, a + 1, a + 42, a + 41]:
					curtain.add_index(index)
	var sheet := ShaderMaterial.new()
	sheet.shader = preload("res://world/cascade.gdshader")
	sheet.set_shader_parameter("brush", BRUSH)
	_add_mesh(curtain.commit(), sheet, origin)

func _rocks(origin: Vector3) -> void:
	var stone := Pieces.new()
	add_child(stone)
	var rng := RandomNumberGenerator.new()
	rng.seed = 532
	var slab := _outcrop(rng)
	for side: int in [-1, 1]:
		for i in 7:
			var x := side * (10.6 + i * 2.25)
			var top := rng.randf_range(22.5, 26) - i * 2.6
			var width := rng.randf_range(6.6, 8.9)
			for layer in 4:
				var ledge := origin + Vector3(x, top, 0.3 + layer * 1.7 + rng.randf_range(-1, 1))
				var height := rng.randf_range(5.0, 8.5)
				var axis := Basis(Vector3.UP, rng.randf_range(-0.4, 0.4))
				var size := Vector3(width, height, width * 0.94)
				var center := ledge - Vector3.UP * height * 0.5
				var tint := Color("425164").lerp(Color("988b7c"), rng.randf())
				stone.put(slab, center, size, tint, axis)
				stone.barrier(center, size * Vector3(0.78, 0.97, 0.78), axis)
				if layer == 0 or rng.randf() < 0.65:
					var moss := Color("38835d").lerp(Color("9dbb48"), rng.randf())
					stone.put(stone.blob, ledge, Vector3(width, 1.6, width * 0.95), moss)
					for j in 5:
						var offset := Vector3(rng.randf_range(-2, 2), 0.25, rng.randf_range(1, 3))
						stone.put(stone.blob, ledge + offset, Vector3(2.6, rng.randf_range(1.2, 3.8), 2.4), moss.darkened(j * 0.07))
				top -= height - 0.6
				if top < -1:
					break
	stone.blob.material = slab.surface_get_material(0)
	stone.finish()

func _outcrop(rng: RandomNumberGenerator) -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(0)
	for ring in 4:
		for i in 8:
			var angle := TAU * i / 8 + ring * 0.16
			var radius := rng.randf_range(0.44, 0.61)
			if ring == 0 or ring == 3:
				radius *= 0.8
			var y: float = [-0.58, -0.27, 0.26, 0.5][ring]
			mesh.add_vertex(Vector3(cos(angle) * radius, y + rng.randf_range(-0.075, 0.075), sin(angle) * radius))
			var a := ring * 8 + i
			var b := ring * 8 + (i + 1) % 8
			if ring < 3:
				for index in [a, b, a + 8, b, b + 8, a + 8]:
					mesh.add_index(index)
			elif i > 0 and i < 7:
				for index in [24, a, b]:
					mesh.add_index(index)
	mesh.generate_normals()
	var material := ShaderMaterial.new()
	material.shader = preload("res://world/cliff.gdshader")
	material.set_shader_parameter("brush",BRUSH)
	material.set_shader_parameter("terrain",preload("res://assets/nature/terrain.png"))
	mesh.set_material(material)
	return mesh.commit()

func _lilies(land: Valley) -> void:
	var pads := Pieces.new()
	add_child(pads)
	pads.tube.radial_segments = 9
	pads.blob.radial_segments = 5
	pads.blob.rings = 2
	var rng := RandomNumberGenerator.new()
	rng.seed = 34
	for patch in [Vector2(-50,-62), Vector2(-41,-65), Vector2(-62,-59), Vector2(-68,-80), Vector2(-73,-72), Vector2(-68,80), Vector2(84,90), Vector2(112,111)]:
		for i in 24:
			var p: Vector2 = patch + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.5, 3.4)
			if land.height_at(p.x, p.y) > -0.2 or absf(p.x - land.DOCK.x) < 2.0:
				continue
			var center := Vector3(p.x, 0.032 + i * 0.001, p.y)
			var size := rng.randf_range(0.29, 0.77)
			pads.put(pads.tube, center, Vector3(size, 0.034, size * 0.85), Color("288468").lerp(Color("9abc42"), rng.randf()))
			if i % 4 == 0:
				for j in 7:
					var axis := Basis(Vector3.UP, TAU * j / 7)
					var petal := center + axis * Vector3(0, 0.13, 0.094)
					pads.put(pads.blob, petal, Vector3(0.12, 0.25, 0.09), Color("ff94b0"), axis.rotated(axis.x, 0.82))
				pads.put(pads.blob, center + Vector3.UP * 0.14, Vector3.ONE * 0.145, Color("ffcc41"))
	pads.finish(85, false)

func _spray(count: int, lifetime: float, speed: float, radius: float) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.amount = count
	particles.lifetime = lifetime
	particles.direction = Vector3.UP
	particles.spread = 58
	particles.initial_velocity_min = speed * 0.65
	particles.initial_velocity_max = speed
	particles.gravity = Vector3.DOWN * 3.1
	particles.scale_amount_min = radius
	particles.scale_amount_max = radius * 1.8
	var puff := QuadMesh.new()
	var material := ShaderMaterial.new()
	material.shader = preload("res://world/spray.gdshader")
	material.set_shader_parameter("mist", radius > 0.2)
	puff.material = material
	particles.mesh = puff
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(particles)
	return particles

func _process(delta: float) -> void:
	var p := hero.position
	var touching := p.y < -0.04 and p.y > -2.0
	var speed := hero.velocity.length() if touching else 0.0
	wake = move_toward(wake, minf(1, speed * 0.54), delta * 2.5)
	surface.set_shader_parameter("wake", Vector3(p.x, p.z, wake))
	spray.position = Vector3(p.x, 0.04, p.z)
	spray.emitting = speed > 1.0
