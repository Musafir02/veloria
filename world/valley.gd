extends RefCounted

const Atlas := preload("res://world/atlas.gd")
const EXTENT := 400
const STEP := 2
const WIDTH := 2 * EXTENT / STEP + 1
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

var tiles := {}
var bodies := {}
var center := Vector2i.MAX
var ground := ShaderMaterial.new()
var heights := PackedFloat32Array()
var shade := Image.create(800, 800, false, Image.FORMAT_L8)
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
	_shape_sites()

func river(x: float) -> float:
	return BRIDGE_Z + smoothstep(8, 60, absf(x)) * (18 * sin(x * 0.034) + 8 * sin(x * 0.071))

func trail(z: float) -> float:
	if z < -96:
		return 60.0 * smoothstep(0, 44, -z - 96)
	return 7.0 * sin(z * 0.083) * smoothstep(-63, -32, z) * smoothstep(4, 26, absf(z))

func snow_trail(z: float) -> float:
	return 26 + 17 * sin((z + 318) * 0.072)

func path_distance(x: float, z: float) -> float:
	var main := absf(x - trail(z))
	var loop := ring_distance(x, z)
	var fork := absf(z + 40 - x * 0.36) + maxf(0, maxf(x - 3, -x - 27))
	var point := Vector2(x, z)
	var approach := point.distance_to(Vector2(clampf(x, DOCK.x, -10), -43))
	var pier := point.distance_to(Vector2(DOCK.x, clampf(z, DOCK.y, -43)))
	var road := minf(minf(main, loop), minf(fork, minf(approach, pier)))
	if x > 190:
		road = minf(road, absf(x - 241 - 12 * sin(z * 0.057)) + 0.65)
	if z < -215:
		road = minf(road, absf(x - snow_trail(z)) + 0.5)
	return road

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
	if z < -9 and z > -64 and absf(x) < 48:
		var verge := smoothstep(4.0, 10.0, path_distance(x,z)) * smoothstep(3,8,absf(x))
		var rise := smoothstep(9, 23, -z) * (1.0 - smoothstep(44, 64, -z))
		var folds := 1.35 + 1.4 * sin(0.18*x + z*0.23) + 2.0 * n
		height += verge * rise * folds * (1.0 - smoothstep(27,48,absf(x)))
	var bank := absf(z - river(x))
	var ford := minf(absf(x - WEST_FORD), absf(x - EAST_FORD))
	var channel := lerpf(-2.2, 0.32, 1.0 - smoothstep(7, 12, ford))
	height = lerpf(lerpf(channel, 1.2, smoothstep(4, 11, bank)), height, smoothstep(14, 57, bank))
	if x > 4 and x < 51 and bank < 23:
		var coast := smoothstep(4,14,x) * (1.0-smoothstep(35,51,x))
		var shelf := lerpf(-2.25, -0.48, smoothstep(2.2,6.6,bank))
		shelf = lerpf(shelf,1.32,smoothstep(6.2,16.0,bank + n*2.6))
		height = lerpf(height,shelf,coast * (1.0-smoothstep(15,23,bank)))
		var spit := ((p - Vector2(26,-65)) * Vector2(0.81,1.0)).length()
		height = lerpf(1.48 + n*0.32,height,smoothstep(1.4,7.7,spit))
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
	# The playable northern ridge replaces the skyline mesh.
	var ridge := smoothstep(198, 295, -z)
	var crest := 55 + 31 * sin(x * 0.041) + 20 * cos(x * 0.075 + z * 0.049)
	var crags := absf(noise.get_noise_2d(x * 2.4, z * 2.4))
	height += ridge * (crest * 0.77 + 18 * n - 15 * crags)
	height = lerpf(height, 122 - 0.97 * p.distance_to(Atlas.SUMMIT) + n * 9,
		1 - smoothstep(20, 85, p.distance_to(Atlas.SUMMIT)))
	if z < -208:
		var spine_noise := absf(noise.get_noise_2d(x * 4.3 + z * 1.25, z * 1.8))
		var fluting := (0.32 - spine_noise) * 23.0
		var cap := 110.0 - 0.37 * absf(x - 26) - absf(z + 318) * 0.43
		var alpine := height + fluting - maxf(0, height - 91) * 0.66
		height = lerpf(height, maxf(alpine, cap + fluting), smoothstep(208, 282, -z))
	var east := smoothstep(183, 254, x)
	height += east * (36 + 22 * sin(z * 0.039) + 29 * n)
	var ravine := absf(x - 278 - 8 * sin((z - 20) * 0.065))
	height = lerpf(height, 4 + n * 6, (1 - smoothstep(6, 16, ravine)) * (1 - smoothstep(45, 94, absf(z - 20))))
	height = maxf(height, 3.0) if z < -205 else height
	height = minf(113.0,height) if x > 182 else height
	if z < -197 and z >= -318:
		var spine := snow_trail(z)
		var grade := lerpf(31.0,123.0,clampf((-z-197)/111.0,0,1))
		var weight := smoothstep(197,214,-z) * (1.0-smoothstep(6,19,absf(x-spine)))
		height = lerpf(height,grade,weight)
	var shore := z + sin(x * 0.039) * 6 + n * 9
	height = lerpf(height, 1.4, smoothstep(184, 231, shore))
	height = lerpf(height, -9, smoothstep(243, 288, shore))
	for island: Vector2 in Atlas.ISLANDS:
		height = lerpf(6 + 4 * n, height, smoothstep(5, 33, p.distance_to(island)))
	return lerpf(height, -10, smoothstep(348, 396, maxf(absf(x), absf(z))))

func _shape_sites() -> void:
	for p: Vector2 in Atlas.VIEWS:
		if p != Vector2.ZERO:
			_level(p,height_at(p.x,p.y),5,9)
	for p: Vector2 in Atlas.HOUSES:
		_level(p, maxf(height_at(p.x, p.y), 2), 6, 11)
	for p: Vector2 in Atlas.TEMPLES:
		_level(p, maxf(height_at(p.x, p.y), 3), 9, 16)
	_level(Atlas.TREE, 13, 7, 18)
	_level(Vector2(58,85),height_at(58,85),6,12)
	_level(Vector2(-72,82),-2.2,7,24)
	_level(Atlas.LIGHTHOUSE, 5, 7, 16)
	_level(Atlas.FROZEN, 64, 18, 32)
	_level(Atlas.SUMMIT, 123, 5, 12)
	for x in [261, 297]:
		_level(Vector2(x, 20), 64, 5, 10)
	for p: Vector2 in Atlas.FALLS.slice(1):
		var level := maxf(height_at(p.x, p.y+4), 2)
		_level(p, level, 7, 15)
		_level(p + Vector2(0, -7), level + 9, 4, 6)
	_level(Vector2(-139,-282),65,7,13)
	_level(Vector2(-139,-289),81,4,7)
	for i in Atlas.CAVES.size():
		var mouth: Vector2 = Atlas.CAVES[i]
		var entrance := maxf(1.0, height_at(mouth.x, mouth.y))
		if i == 3:
			entrance = -1.6
		var depth := 17 if i < 8 else 9
		for step in range(depth, -1, -1):
			var center := mouth - Vector2(0, step)
			var floor_y := lerpf(entrance, maxf(1, entrance - 6), smoothstep(0, 13, step))
			_level(center, floor_y, 4, 6 if i == 3 else 9)
		if i != 3:
			_level(mouth + Vector2(0, 3), entrance, 4, 9)

	var vault_level := height_at(Atlas.VAULT.x,122)
	for x in range(-254,-228,4):
		for z in range(105,121,4):
			_level(Vector2(x,z),vault_level,5,9)
	_level(Vector2(62,-197),height_at(62,-195),5,11)

func _level(p: Vector2, level: float, radius: int, reach: int) -> void:
	var col := roundi((p.x + EXTENT) / STEP)
	var row := roundi((p.y + EXTENT) / STEP)
	var span := ceili(float(reach) / STEP)
	for j in range(row - span, row + span + 1):
		for i in range(col - span, col + span + 1):
			var distance := p.distance_to(Vector2(i * STEP - EXTENT, j * STEP - EXTENT))
			var index := j * WIDTH + i
			heights[index] = lerpf(level, heights[index], smoothstep(radius, reach, distance))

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
	var origin := (Vector2(center.x, center.z) / 800.0 + Vector2.ONE * 0.5) * 800
	var width := ceili(radius)
	for y in range(int(origin.y) - width, int(origin.y) + width + 1):
		for x in range(int(origin.x) - width, int(origin.x) + width + 1):
			if x < 0 or x >= 800 or y < 0 or y >= 800:
				continue
			var value := smoothstep(0.0, radius, origin.distance_to(Vector2(x + 0.5, y + 0.5)))
			if value < shade.get_pixel(x, y).r:
				shade.set_pixel(x, y, Color(value, value, value))

func build(parent: Node3D) -> void:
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
			var hollow := height_at(x-6,z) + height_at(x+6,z) + height_at(x,z-6) + height_at(x,z+6) - 4*y
			mesh.set_color(Color(clampf(0.84 - hollow * 0.046,0.18,1.0),1,1))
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
	tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tiles[Vector2i(col / TILE, row / TILE)] = tile

# Keep the distant silhouette, stream only the walkable collision neighbourhood.
func stream(at: Vector3) -> void:
	var key := Vector2i(floori((at.x + EXTENT) / (STEP*TILE)),floori((at.z + EXTENT) / (STEP*TILE)))
	var approach := absf(at.x) < 32 and at.z > -96 and at.z < 12
	if approach:
		key = Vector2i(EXTENT / (STEP*TILE),EXTENT / (STEP*TILE) - 1)
	if key == center:
		return
	center = key
	for cell: Vector2i in bodies.keys():
		var offset := (cell-key).abs()
		if maxi(offset.x,offset.y)>2:
			bodies[cell].queue_free()
			bodies.erase(cell)
	var near_ridge := key == Vector2i(EXTENT / (STEP*TILE),EXTENT / (STEP*TILE) - 1)
	for j in range(-2 if near_ridge else -1,3 if near_ridge else 2):
		for i in range(-1,2):
			var cell := key+Vector2i(i,j)
			if not tiles.has(cell) or bodies.has(cell):
				continue
			var tile: MeshInstance3D = tiles[cell]
			var body := StaticBody3D.new()
			var collision := CollisionShape3D.new()
			collision.shape = tile.mesh.create_trimesh_shape()
			body.add_child(collision)
			tile.add_child(body)
			bodies[cell] = body
