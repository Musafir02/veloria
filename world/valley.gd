extends RefCounted

const EXTENT := 250
const STEP := 2
const WIDTH := 251
const TILE := 25
const BRIDGE_Z := -80.0
const WEST_FORD := -162.0
const EAST_FORD := 135.0
const MILL := Vector2(-24, -49)
const FORT := Vector2(60, -154)
const LAKE := Vector2(-58, -84)
const FALLS := Vector2(-58, -116)
const ISLET := Vector2(-78, -82)
const DOCK := Vector2(-46, -52)
const POND := Vector2(102, 98)

var heights := PackedFloat32Array()
var shade := Image.create(512, 512, false, Image.FORMAT_L8)
var noise := FastNoiseLite.new()

func _init() -> void:
	shade.fill(Color.WHITE)
	noise.seed = 1415
	noise.frequency = 0.012
	noise.fractal_octaves = 3
	heights.resize(WIDTH * WIDTH)
	for row in WIDTH:
		var z := row * STEP - EXTENT
		for col in WIDTH:
			var x := col * STEP - EXTENT
			heights[row * WIDTH + col] = _elevation(x, z)

func river(x: float) -> float:
	return BRIDGE_Z + smoothstep(8, 60, absf(x)) * (18 * sin(x * 0.034) + 8 * sin(x * 0.071))

func trail(z: float) -> float:
	if z < -96:
		return 60.0 * smoothstep(0, 44, -z - 96)
	return 7.0 * sin(z * 0.083) * smoothstep(-63, -32, z) * smoothstep(4, 26, absf(z))

func path_distance(x: float, z: float) -> float:
	var main := absf(x - trail(z))
	var loop := ring_distance(x, z)
	var fork := absf(z + 40 - x * 0.36) + maxf(0, maxf(x - 3, -x - 27))
	var point := Vector2(x, z)
	var approach := point.distance_to(Vector2(clampf(x, DOCK.x, -10), -43))
	var pier := point.distance_to(Vector2(DOCK.x, clampf(z, DOCK.y, -43)))
	return minf(minf(main, loop), minf(fork, minf(approach, pier)))

func ring_distance(x: float, z: float) -> float:
	return absf(Vector2(x * 0.93, z - 8 - ring_offset(x, z)).length() - 165.0)

func ring_offset(x: float, z: float) -> float:
	if z > -110:
		return 0.0
	return 19.0 * (1.0 - smoothstep(10, 54, absf(x - FORT.x)))

func _elevation(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var n := noise.get_noise_2d(x, z)
	var highlands := smoothstep(105, 227, p.length())
	var height := 10 + 10 * n + highlands * (24 + 21 * n)
	height += 10 * sin(x * 0.035) * sin(z * 0.041) * highlands
	height += 15 * (1.0 - smoothstep(0, 60, p.distance_to(FORT)))
	height = lerpf(height, 31.0, 1.0 - smoothstep(16, 63, p.distance_to(FORT)))
	height = lerpf(height, 22 + minf(3, z) * 0.34, 1.0 - smoothstep(12, 57, p.length()))
	var ring := ring_distance(x, z)
	var ring_height := 13 + 5 * sin(x * 0.03) + 12 * (1 - smoothstep(20, 80, p.distance_to(FORT)))
	height = lerpf(height, ring_height, 1.0 - smoothstep(4, 34, ring))
	var bank := absf(z - river(x))
	var ford := minf(absf(x - WEST_FORD), absf(x - EAST_FORD))
	var channel := lerpf(-2.2, 0.32, 1.0 - smoothstep(7, 12, ford))
	height = lerpf(lerpf(channel, 1.2, smoothstep(4, 11, bank)), height, smoothstep(14, 57, bank))
	if z <= -94:
		var progress := clampf((x * 60 - (z + 96) * 44) / 5536.0, 0, 1)
		var grade := lerpf(1.2, 31.0, progress)
		var corridor := absf(x - trail(z)) * 0.6
		height = lerpf(height, grade, 1.0 - smoothstep(4, 26, corridor))
		height = lerpf(height, 31, 1.0 - smoothstep(16, 34, p.distance_to(FORT)))
	var ramp := smoothstep(51, 76, x) * (1 - smoothstep(86, 109, x))
	height = lerpf(height, ring_height, ramp * (1 - smoothstep(4, 16, ring)))
	height = lerpf(height, 9.0, 1.0 - smoothstep(6, 20, p.distance_to(MILL)))
	height = lerpf(-2.5, height, smoothstep(19, 52, p.distance_to(POND)))
	if p.distance_to(LAKE) < 62:
		height = _lake_basin(p, height, n)
	return lerpf(height, -5, smoothstep(219, EXTENT, maxf(absf(x), absf(z))))

func _lake_basin(p: Vector2, height: float, variation: float) -> float:
	var distance := ((p - LAKE) * Vector2(0.84, 1)).length() + variation * 3
	var basin := lerpf(-6.5, 1.1, smoothstep(15, 32, distance))
	# Retain both river connections through the rim.
	height = lerpf(minf(height, basin), height, smoothstep(32, 42, distance))
	height = lerpf(1.9, height, smoothstep(3, 12, p.distance_to(ISLET)))
	# A gentle descent from the south side of the mill to the pier.
	var walk := Vector2(clampf(p.x, DOCK.x, MILL.x), -43)
	var grade := lerpf(4.0, 9.0, inverse_lerp(DOCK.x, MILL.x, walk.x))
	height = lerpf(height, grade, 1.0 - smoothstep(2.5, 7, p.distance_to(walk)))
	var landing := 0.95 + (p.y - DOCK.y) * 0.34
	height = lerpf(height, landing, 1.0 - smoothstep(2, 7, p.distance_to(Vector2(DOCK.x, clampf(p.y, DOCK.y, -43)))))
	var local := p - FALLS
	var shelf := 1.0 - smoothstep(10, 30, absf(local.x))
	shelf *= smoothstep(-29, -10, local.y)
	var cliff := lerpf(22.0, -4.0, smoothstep(0, 4, local.y))
	return lerpf(height, cliff, shelf * (1.0 - smoothstep(4, 12, local.y)))

func height_at(x: float, z: float) -> float:
	var u := clampf((x + EXTENT) / STEP, 0, WIDTH - 1)
	var v := clampf((z + EXTENT) / STEP, 0, WIDTH - 1)
	var col := mini(int(u), WIDTH - 2)
	var row := mini(int(v), WIDTH - 2)
	var a := row * WIDTH + col
	u -= col
	v -= row
	if u + v <= 1:
		return heights[a] * (1 - u - v) + heights[a + 1] * u + heights[a + WIDTH] * v
	return heights[a + WIDTH + 1] * (u + v - 1) + heights[a + 1] * (1 - v) + heights[a + WIDTH] * (1 - u)

func shade_ground(center: Vector3, radius: float) -> void:
	var origin := (Vector2(center.x, center.z) / 500.0 + Vector2.ONE * 0.5) * 512
	var width := ceili(radius)
	for y in range(int(origin.y) - width, int(origin.y) + width + 1):
		for x in range(int(origin.x) - width, int(origin.x) + width + 1):
			if x < 0 or x >= 512 or y < 0 or y >= 512:
				continue
			var value := smoothstep(0.0, radius, origin.distance_to(Vector2(x + 0.5, y + 0.5)))
			if value < shade.get_pixel(x, y).r:
				shade.set_pixel(x, y, Color(value, value, value))

func build(parent: Node3D) -> void:
	var ground := ShaderMaterial.new()
	ground.shader = preload("res://world/ground.gdshader")
	ground.set_shader_parameter("brush", preload("res://assets/nature/brush.png"))
	ground.set_shader_parameter("terrain", preload("res://assets/nature/terrain.png"))
	ground.set_shader_parameter("shade", ImageTexture.create_from_image(shade))
	for z in range(0, WIDTH - 1, TILE):
		for x in range(0, WIDTH - 1, TILE):
			_tile(parent, ground, x, z)

func _tile(parent: Node3D, material: Material, col: int, row: int) -> void:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in TILE + 1:
		for i in TILE + 1:
			var x := (col + i) * STEP - EXTENT
			var z := (row + j) * STEP - EXTENT
			var y := heights[(row + j) * WIDTH + col + i]
			var dx := height_at(x - STEP, z) - height_at(x + STEP, z)
			var dz := height_at(x, z - STEP) - height_at(x, z + STEP)
			mesh.set_normal(Vector3(dx, STEP * 2, dz).normalized())
			mesh.set_uv(Vector2(path_distance(x, z), noise.get_noise_2d(x * 3, z * 3)))
			mesh.add_vertex(Vector3(x, y, z))
			if i < TILE and j < TILE:
				var a := j * (TILE + 1) + i
				for index in [a, a + 1, a + TILE + 1, a + 1, a + TILE + 2, a + TILE + 1]:
					mesh.add_index(index)
	var tile := MeshInstance3D.new()
	tile.mesh = mesh.commit()
	tile.material_override = material
	parent.add_child(tile)
	tile.create_trimesh_collision()
