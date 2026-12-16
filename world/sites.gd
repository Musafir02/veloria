extends Node3D

const Atlas := preload("res://world/atlas.gd")
const Valley := preload("res://world/valley.gd")
const Pieces := preload("res://world/pieces.gd")
const ROCK := Color("697280")
const LIGHT := Color("c9bd9b")
const DARK := Color("42455a")
const WOOD := Color("764732")
const MOSS := Color("528054")
const TILE := Color("99483b")
const GOLD := Color("ecae48")
const SEA := Color("167d7a")
var land: Valley
var benches: Array[Vector3] = []
var interiors: Array[Vector3] = []
var lantern := SphereMesh.new()


func build(terrain: Valley) -> void:
	land = terrain
	var glow := StandardMaterial3D.new()
	glow.emission_enabled = true
	glow.emission = Color("5cffff")
	glow.emission_energy_multiplier = 2.2
	lantern.material = glow
	lantern.radial_segments = 6
	lantern.rings = 3
	for i in Atlas.CAVES.size():
		_cavern(Atlas.CAVES[i], i)
	for i in Atlas.HOUSES.size():
		_cottage(Atlas.HOUSES[i], i)
	for p: Vector2 in Atlas.TEMPLES:
		_temple(p)
	for p: Vector2 in Atlas.VIEWS:
		_bench(p)
	_kingdom()
	_highlands()
	_coast()
	_lake()
	_forest()
	_frozen_cascade()


func _site() -> Pieces:
	var group := Pieces.new()
	group.weathered()
	add_child(group)
	return group


func floor_at(p: Vector2) -> Vector3:
	return Vector3(p.x, land.height_at(p.x, p.y), p.y)


func _bench(p: Vector2) -> void:
	var s := _site()
	var seat := floor_at(p + (Vector2(-2.6, -3.2) if p == Vector2.ZERO else Vector2(-2.7, 2.0)))
	benches.append(seat)
	s.box(seat + Vector3.UP * 0.46, Vector3(1.9, 0.14, 0.58), WOOD, true)
	for sign_x: int in [-1, 1]:
		var leg := seat + Vector3(sign_x * 0.73, 0, 0)
		s.box(leg, Vector3(0.19, 0.96, 0.41), DARK)
		s.box(leg + Vector3(0, 0.76, 0.28), Vector3(0.1, 0.82, 0.1), WOOD)
	for y in [0.82, 1.08]:
		s.box(seat + Vector3(0, y, 0.29), Vector3(1.95, 0.18, 0.1), WOOD)
	s.finish(92)


func _arch(s: Pieces, at: Vector3, radius: float, thickness: float, color: Color) -> void:
	for i in 13:
		var angle := PI * (i + 0.5) / 13.0
		var axis := Basis(Vector3.BACK, angle)
		var size := Vector3(0.66, radius * 0.26, thickness)
		s.put(s.cube, at + axis.x * radius, size, color.darkened(0.12 * sin(i * 4.0)), axis)


func _cavern(p: Vector2, index: int) -> void:
	var s := _site()
	var deep := index < 8
	var depth := 17 if deep else 9
	var ice := Atlas.snow(p)
	var rock := Color("83bbd6") if ice else ROCK
	var mouth := floor_at(p)
	var vault := maxf(mouth.y + 4.9, 5)
	interiors.append(floor_at(p - Vector2(0, depth - 2)))
	# Hollow rock corridors follow the carved floor, with a walkable cap.
	for z in range(0, depth + 1, 2):
		var base := floor_at(p - Vector2(0, z))
		var height := vault - base.y
		for side: int in [-1, 1]:
			var wall := base + Vector3(side * 4.3, height * 0.5 - 0.8, 0)
			s.box(wall, Vector3(2.35, height + 2, 2.2), rock, true)
			s.put(s.blob, wall, Vector3(3.8, height + 2.8, 4.0), rock.darkened(0.13 * sin(z)))
			if z % 4 == 0:
				var gem := base + Vector3(side * 2.49, 1.56, 0)
				s.beam(gem - Vector3.UP, gem, 0.11, WOOD)
				s.put(lantern, gem, Vector3(0.19, 0.43, 0.19), Color.WHITE)
		if index == 3 and z < 4:
			continue
		var ceiling := Vector3(base.x, vault, base.z)
		s.box(ceiling, Vector3(9.6, 1.4, 2.1), rock, true)
		s.put(s.blob, ceiling, Vector3(12, 3.1, 4.6), rock)
		var crown := ceiling + Vector3.UP * 1.16
		if index == 3 and z >= 6:
			s.box(ceiling + Vector3.UP * 8, Vector3(10, 17, 2.14), rock, true)
			crown.y = 21.9
		s.put(s.blob, crown, Vector3(11, 1.4, 4), Color("dcecf1") if ice else MOSS)
		if deep and z % 6 == 0:
			_arch(s, base + Vector3.UP * 1.6, 2.82, 0.63, LIGHT)
	var back := floor_at(p - Vector2(0, depth))
	if index not in [1, 4]:
		s.box(back + Vector3.UP * 4, Vector3(9, 12, 1.1), rock, true)
	if index == 4:
		for side: int in [-1, 1]:
			for i in 5:
				var shelf := back + Vector3(side * 2.23, 0.6 + i * 0.56, 2.0)
				s.box(shelf, Vector3(0.65, 0.13, 3.8), WOOD)
				for book in 15:
					var color := [TILE, SEA, GOLD, DARK][(book + i) % 4] as Color
					s.box(shelf + Vector3(0, 0.25, book * 0.24 - 1.7), Vector3(0.41, 0.39, 0.19), color)
	if deep:
		var light := OmniLight3D.new()
		light.light_color = Color("8ffff2") if ice else Color("ffbe73")
		light.omni_range = 8
		light.light_energy = 1.7
		light.position = back + Vector3(0, 2.7, 4)
		light.distance_fade_enabled = true
		light.distance_fade_begin = 30
		s.add_child(light)
		if index not in [1, 4]:
			_statue(s, back + Vector3.BACK * 1.6, 0.53)
	s.finish(260)


func _cottage(p: Vector2, index: int) -> void:
	var s := _site()
	var at := floor_at(p)
	var high := Atlas.region(p) == 2
	var winter := Atlas.snow(p)
	if high:
		s.pillar(at + Vector3.UP * 2, 0.95, 6, WOOD)
		at.y += 4.7
		s.box(at, Vector3(9, 0.33, 8), WOOD, true)
	var wall := LIGHT.lerp(ROCK, 0.25 * (index % 3))
	s.box(at + Vector3(0, 1.4, -2.5), Vector3(6, 3.4, 0.36), wall, true)
	for side: int in [-1, 1]:
		s.box(at + Vector3(side * 2.87, 1.45, 0), Vector3(0.31, 3.3, 5.3), wall, true)
		s.box(at + Vector3(side * 1.83, 1.35, 2.49), Vector3(2.24, 3.0, 0.35), wall, true)
		for z in [-2.6, 2.6]:
			s.box(at + Vector3(side * 2.89, 1.46, z), Vector3(0.39, 3.4, 0.42), WOOD)
		var pane := at + Vector3(side * 1.79, 1.64, 2.68)
		s.box(pane, Vector3(0.94, 1.06, 0.1), DARK)
		for x in [-0.48, 0, 0.48]:
			s.box(pane + Vector3(x, 0, 0.09), Vector3(0.09, 1.18, 0.1), WOOD)
		for y in [-0.56, 0, 0.56]:
			s.box(pane + Vector3(0, y, 0.09), Vector3(1.13, 0.1, 0.12), WOOD)
		var axis := Basis(Vector3.BACK, -side * 0.56)
		var roof := at + Vector3(side * 1.72, 4, 0)
		var color := Color("d0e5ed") if winter else (MOSS if high else TILE)
		if side < 0 or index % 4 != 0:
			s.put(s.cube, roof, Vector3(4.16, 0.29, 6.54), color, axis)
			s.barrier(roof, Vector3(4.16, 0.29, 6.54), axis)
			for j in 7:
				s.put(
					s.cube,
					roof + axis.x * (j * 0.58 - 1.74) + axis.y * 0.17,
					Vector3(0.11, 0.09, 6.61),
					color.darkened(0.21),
					axis
				)
		s.beam(at + Vector3(0, 5.12, 3.2), at + Vector3(side * 3.5, 2.93, 3.2), 0.25, WOOD)
		for j in 8:
			s.box(
				at + Vector3(side * (1.3 - j * 0.16), 3.0 + j * 0.251, 2.55),
				Vector3(2.65 - j * 0.32, 0.26, 0.2),
				WOOD
			)
	s.box(at + Vector3(0, 2.91, 2.69), Vector3(6.8, 0.32, 0.37), WOOD, true)
	s.box(at + Vector3(-1.8, 4.39, -1.38), Vector3(0.7, 2.5, 0.68), ROCK)
	if index % 3 == 0:
		for j in 6:
			s.put(
				s.blob, at + Vector3(-2.7 + j * 0.1, 3.1 - j * 0.36, 2.86), Vector3(1.35 - j * 0.16, 0.84, 0.58), MOSS
			)
	s.finish(218)


func _statue(s: Pieces, at: Vector3, scale_factor: float) -> void:
	s.pillar(at + Vector3.UP * scale_factor, 1.34 * scale_factor, 2 * scale_factor, DARK)
	s.put(s.roof, at + Vector3.UP * 4.5 * scale_factor, Vector3(2.6, 5, 2.6) * scale_factor, LIGHT)
	s.put(s.blob, at + Vector3.UP * 5.48 * scale_factor, Vector3(1.6, 2.25, 1.25) * scale_factor, LIGHT)
	s.put(s.blob, at + Vector3.UP * 6.91 * scale_factor, Vector3(1.01, 1.31, 1.13) * scale_factor, ROCK)
	for side: int in [-1, 1]:
		var hand := at + Vector3(side * 1.65, 5.9, 0.38) * scale_factor
		s.beam(at + Vector3(side * 0.48, 5.8, 0) * scale_factor, hand, 0.48 * scale_factor, LIGHT)
		s.put(lantern, hand + Vector3.UP * 0.32 * scale_factor, Vector3.ONE * 0.37 * scale_factor, GOLD)


func _temple(p: Vector2) -> void:
	var at := floor_at(p)
	var s := _site()
	for i in 3:
		s.box(at + Vector3.UP * i * 0.22, Vector3(13 - i, 0.32, 13 - i), ROCK, true)
	for side: int in [-1, 1]:
		for i in 4:
			var column := at + Vector3(side * 4.75, 0, i * 3.1 - 4.65)
			var height := 3.4 if i == 2 and side == 1 else 7.0
			s.pillar(column + Vector3.UP * height * 0.5, 0.61, height, LIGHT)
			for y in [0.87, height - 0.46, height]:
				s.put(s.tube, column + Vector3.UP * y, Vector3(1.61, 0.28, 1.61), DARK)
			s.put(
				s.cube, column + Vector3(0, 1.71, 0.62), Vector3(0.52, 0.52, 0.09), GOLD, Basis(Vector3.BACK, PI / 4)
			)
		s.box(at + Vector3(side * 4.7, 7.22, 0), Vector3(1.8, 1.1, 11.83), ROCK, true)
		s.put(
			s.cube,
			at + Vector3(side * 2.96, 8.74, 4.85),
			Vector3(6.63, 0.62, 2.1),
			LIGHT,
			Basis(Vector3.BACK, -side * 0.35)
		)
	s.box(at + Vector3(0, 7.3, 4.65), Vector3(12.6, 1.24, 1.72), LIGHT, true)
	_statue(s, at + Vector3(0, 0.5, -2.6), 0.88)
	s.finish(345)


func _buried_streets() -> void:
	var s := _site()
	var center := floor_at(Atlas.VAULT)
	s.box(center + Vector3.UP * 10, Vector3(30, 1.3, 21), ROCK, true)
	s.put(s.blob, center + Vector3.UP * 10.49, Vector3(33, 4, 23), MOSS)
	s.box(center + Vector3(0, 4, -10), Vector3(29, 12, 1), DARK, true)
	for side: int in [-1, 1]:
		s.box(center + Vector3(14 * side, 4, 0), Vector3(1, 12, 21), ROCK, true)
		s.box(center + Vector3(8 * side, 4, 10), Vector3(12, 12, 1), ROCK, true)
		for row in 3:
			var base := center + Vector3(10 * side, 0, row * 6 - 6)
			var height := 4.5 + row
			s.box(base + Vector3.UP * height * 0.5, Vector3(5, height, 5.2), LIGHT, true)
			s.put(s.roof, base + Vector3.UP * (height + 1), Vector3(7, 2.5, 7), TILE)
			s.box(base + Vector3(-side * 2.52, 1.35, 0), Vector3(0.11, 2.7, 1.56), DARK)
			for j in [-1, 1]:
				s.put(lantern, base + Vector3(-side * 2.57, 3.39, 1.43 * j), Vector3(0.18, 0.69, 0.47), GOLD)
			var pillar := base - Vector3.RIGHT * side * 4.8
			s.pillar(pillar + Vector3.UP * 4.8, 0.6, 10, ROCK)
			s.put(s.tube, pillar + Vector3.UP * 8.91, Vector3(2, 0.85, 2), LIGHT)
		var light := OmniLight3D.new()
		light.position = center + Vector3(4 * side, 5, 0)
		light.light_color = Color("ffca8a")
		light.light_energy = 2.6
		light.omni_range = 13
		light.distance_fade_enabled = true
		light.distance_fade_begin = 32
		s.add_child(light)
	s.finish(240)


func _kingdom() -> void:
	_buried_streets()
	var s := _site()
	_statue(s, floor_at(Vector2(-246, 115)), 2.0)
	for i in 9:
		var x := -239 + i * 7
		var base := floor_at(Vector2(x, 128))
		var h := maxf(4, 38 - base.y)
		if i in [2, 6]:
			h *= 0.37
		s.pillar(base + Vector3.UP * (h * 0.5 - 1), 1.29, h + 3, LIGHT)
		if i in [0, 3, 4, 7]:
			_arch(s, Vector3(x + 3.5, 34.2, 128), 3.51, 2.2, ROCK)
			s.box(Vector3(x + 3.5, 38.5, 128), Vector3(7.4, 1.45, 2.34), LIGHT, true)
			s.put(s.blob, Vector3(x + 2, 39.25, 128), Vector3(5, 1, 3), MOSS)
	_statue(s, Vector3(53, 31, -153), 0.94)
	_statue(s, Vector3(67, 31, -153), 0.94)
	s.finish(390)


func _highlands() -> void:
	var s := _site()
	for i in 49:
		var t := i / 48.0
		var at := Vector3(261 + 36 * t, 64 - 3 * sin(t * PI), 20)
		s.box(at, Vector3(0.72, 0.26, 2.75), WOOD, true)
		for side: int in [-1, 1]:
			var top := at + Vector3(0, 1.2, side * 1.28)
			if i % 4 == 0:
				s.beam(top, top - Vector3.UP * 1.34, 0.13, WOOD)
			if i < 48:
				s.beam(top, top + Vector3(0.75, -0.196 * cos(t * PI), 0), 0.09, LIGHT)
	for i in 6:
		var center := Vector3(281 + sin(i * 1.91) * 12, 73 + i * 4, -8 - i * 11)
		var size := 3.5 + 1.4 * sin(i * 7.1)
		s.put(s.roof, center - Vector3.UP * size, Vector3.ONE * size * 2, ROCK, Basis(Vector3.RIGHT, PI))
		s.pillar(center, size, 0.64, MOSS)
	var arch := floor_at(Vector2(249, -127))
	for side: int in [-1, 1]:
		s.pillar(arch + Vector3(side * 7, 4, 0), 2.6, 14, ROCK)
	for i in 15:
		var a := PI * i / 14
		var center := arch + Vector3(7 * cos(a), 10 + 8 * sin(a), 0)
		s.put(s.blob, center, Vector3(5, 4.8, 5.8), ROCK)
		s.barrier(center, Vector3(3.6, 3.7, 4))
	for tier in 4:
		var at := floor_at(Vector2(314, -40)) + Vector3.UP * (8.3 + tier * 3.6)
		s.pillar(at, 3.7 - 0.54 * tier, 3.9, TILE)
		s.put(s.roof, at + Vector3.UP * 2.87, Vector3(14 - 2 * tier, 3.9, 14 - 2 * tier), SEA)
	s.finish(425)


func _coast() -> void:
	var s := _site()
	var at := floor_at(Atlas.LIGHTHOUSE)
	s.pillar(at + Vector3.UP * 10.5, 3.2, 23, LIGHT)
	for i in 3:
		s.put(s.tube, at + Vector3.UP * (4 + i * 7), Vector3(6.5, 2.4, 6.5), TILE)
	s.pillar(at + Vector3.UP * 22, 4, 0.84, DARK)
	s.put(lantern, at + Vector3.UP * 24, Vector3.ONE * 3.73, GOLD)
	s.put(s.roof, at + Vector3.UP * 27, Vector3(7, 4, 7), DARK)
	var wreck := Vector3(-42, 0, 283)
	for i in 12:
		var rib := wreck + Vector3(0, -2, i * 1.2)
		for side: int in [-1, 1]:
			s.beam(rib, rib + Vector3(side * 3, 3.2 + sin(i * 2), 0), 0.34, WOOD)
	s.beam(wreck, wreck + Vector3(-4, 13, 1), 0.53, WOOD)
	for i in 50:
		var coral := floor_at(Vector2(-66 + sin(i * 4.7) * 15, 279 + cos(i * 6.7) * 10))
		for j in 4:
			var branch := Vector3(sin(i + j), 1.1 + 0.4 * sin(i), cos(i - j))
			s.beam(coral, coral + branch, 0.16, TILE if i % 2 else SEA)
	_temple(Vector2(50, 288))
	s.finish(440)


func _lake() -> void:
	var s := _site()
	for i in 6:
		var base := floor_at(Vector2(-65 + i * 2.6, -95))
		s.pillar(base + Vector3.UP, 0.46, 2.4 + sin(i), LIGHT)
		s.put(s.tube, base + Vector3.UP * (2.2 + sin(i) * 0.5), Vector3(1.28, 0.29, 1.28), ROCK)
	for p: Vector2 in [Vector2(-50, -63), Vector2(-70, -70), Vector2(138, 260)]:
		var boat := Vector3(p.x, 0.11, p.y)
		s.put(s.blob, boat, Vector3(1.69, 0.83, 4.16), WOOD)
		s.put(s.blob, boat + Vector3.UP * 0.21, Vector3(1.49, 0.53, 3.7), DARK)
		for z in [-0.76, 0.76]:
			s.box(boat + Vector3(0, 0.51, z), Vector3(1.49, 0.11, 0.33), WOOD)
	s.finish(120)


func _forest() -> void:
	var s := _site()
	for i in 98:
		var p := Vector2(-259, -10) + Vector2.from_angle(i * 2.41) * (2 + i * 0.23)
		var base := floor_at(p)
		s.beam(base, base + Vector3.UP * 0.47, 0.12, LIGHT)
		s.put(lantern, base + Vector3.UP * 0.46, Vector3(0.62, 0.28, 0.62), SEA)
	s.finish(110, false)


func _frozen_cascade() -> void:
	var wall := _site()
	var ice := Color("9bdbef")
	for i in 22:
		var root := Vector3(-144 + i * 0.48, 65, -284 + sin(i * 2.3) * 0.46)
		var h := 16.6 + cos(i * 3.1) * 0.61
		wall.pillar(root + Vector3.UP * h * 0.5, 0.6, h, ice.lightened(sin(i) * 0.12))
		var axis := Basis(Vector3.RIGHT, PI)
		wall.put(wall.roof, root + Vector3(0, 13.8, 0.63), Vector3(0.83, 5.3 + i % 4, 0.85), Color("d0f4ff"), axis)
		wall.put(wall.blob, root + Vector3.UP * h, Vector3(2.9, 1.59, 3.6), Color("f5ffff"))
	wall.finish(245)
