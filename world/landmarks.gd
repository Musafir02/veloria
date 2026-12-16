extends Node3D

const Pieces := preload("res://world/pieces.gd")
const Valley := preload("res://world/valley.gd")
const STONE := Color("b1a795")
const EDGE := Color("645864")
const OAK := Color("724333")
const TILE := Color("804552")
const CLOTH := Color("057f8b")

var rotors: Array[Pieces] = []

func build(land: Valley) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var site := Pieces.new()
	add_child(site)
	site.weathered()
	_ridge_wall(site)
	_bridge(site, land.BRIDGE_Z)
	_dock(site, land.DOCK)
	_fort(site, Vector3(land.FORT.x, 31, land.FORT.y))
	_mill(site, Vector3(land.MILL.x, 9, land.MILL.y))
	_mill(site, Vector3(58, land.height_at(58,85),85))
	for point in [Vector2(0, 38), Vector2(-165, 68), Vector2(60, -202), Vector2(168, -47)]:
		_gate(site, Vector3(point.x, land.height_at(point.x, point.y), point.y))
	for side in [-1, 1]:
		for i in 5:
			var x: float = side * 3.5
			var z := float(3 - i * 3)
			var post := Vector3(x, land.height_at(x, z), z)
			site.box(post + Vector3.UP * 0.46, Vector3(0.18, 1.3, 0.18), OAK, true)
			site.box(post + Vector3.UP * 1.06, Vector3(0.22, 0.13, 0.22), Color("ecae55"))
			if i == 4:
				continue
			var next := Vector3(x, land.height_at(x, z - 3), z - 3)
			site.barrier((post + next) / 2 + Vector3.UP * 0.52, Vector3(0.11, 0.94, post.distance_to(next)), Basis.looking_at(next - post))
			for y in [0.37, 0.86]:
				site.put(site.cube, (post + next) / 2 + Vector3.UP * y, Vector3(0.11, 0.14, post.distance_to(next)), OAK, Basis.looking_at(next - post))
	site.finish()

func _process(delta: float) -> void:
	for sails in rotors:
		sails.rotate_z(-0.39 * delta)

func _ridge_wall(site: Pieces) -> void:
	# A clear run along the west face leads to a launch above the lake trail.
	site.barrier(Vector3(17, 21, -5), Vector3(3.8, 14, 17))
	for row in 7:
		for col in 6:
			var point := Vector3(17, 15 + row * 2, 2.08 - col * 2.83)
			site.box(point, Vector3(3.8, 1.97, 2.81), STONE.lerp(EDGE, 0.16 + 0.09 * sin(row * 8 + col)))
	site.box(Vector3(17, 27.8, -5), Vector3(3.86, 0.4, 17.04), EDGE)
	for z in [1.8, -5, -11.8]:
		site.box(Vector3(15.075, 26.5, z), Vector3(0.05, 2.8, 1.16), CLOTH)
		site.put(site.cube, Vector3(15.04, 26, z), Vector3(0.04, 0.58, 0.58), Color("ffcf62"), Basis(Vector3.RIGHT, PI / 4))
	for side: int in [-1, 1]:
		var post := Vector3(17 + side * 1.7, 28, -12.8)
		site.pillar(post + Vector3.UP, 0.095, 2.2, OAK)
		site.box(post + Vector3(0, 1.6, -0.58), Vector3(0.05, 0.82, 1.14), CLOTH)
		site.put(site.blob, post + Vector3.UP * 2.16, Vector3.ONE * 0.28, Color("ffcf62"))
	var hurdle := Vector3(9, 22.44, 0.75)
	site.box(hurdle, Vector3(0.7, 1.4, 2.9), STONE, true)
	site.box(hurdle + Vector3.UP * 0.79, Vector3(0.76, 0.18, 3.0), EDGE, true)

func _dock(site: Pieces, shore: Vector2) -> void:
	var center := Vector3(shore.x, 0.82, shore.y - 6)
	site.barrier(center, Vector3(3.6, 0.26, 12))
	for i in 24:
		site.box(center + Vector3(0, 0, i * 0.5 - 5.75), Vector3(3.6, 0.26, 0.48), OAK.lerp(Color("efa858"), 0.39 + 0.1 * sin(i * 4.0)))
	for side in [-1, 1]:
		for z in [-5.7, -2.0, 1.7, 5.4]:
			var top := center + Vector3(side * 1.65, 0.52, z)
			site.pillar(top - Vector3.UP * 4, 0.15, 8, OAK)
			site.put(site.tube, top, Vector3(0.36, 0.16, 0.36), Color("f5cd83"))

func _bridge(site: Pieces, z: float) -> void:
	var center := Vector3(0, 1.0, z)
	site.box(center, Vector3(5.6, 0.44, 28), OAK, true)
	for i in 40:
		site.box(center + Vector3(0, 0.22, i * 0.7 - 13.65), Vector3(5.64, 0.06, 0.665), Color("b97743"))
	for side in [-1, 1]:
		var edge := center + Vector3(side * 2.64, 0, 0)
		site.box(edge + Vector3.UP * 1.25, Vector3(0.23, 0.18, 28), OAK)
		site.box(edge + Vector3.UP * 0.75, Vector3(0.16, 0.14, 28), OAK)
		site.barrier(edge + Vector3.UP * 0.75, Vector3(0.16, 1.1, 28))
		for i in range(-10, 11, 4):
			site.pillar(edge + Vector3(0, -0.4, i), 0.24, 4.1, OAK)
			site.put(site.tube, edge + Vector3(0, 1.59, i), Vector3(0.52, 0.14, 0.52), Color("f6bd5c"))

func _mill(site: Pieces, base: Vector3) -> void:
	site.pillar(base + Vector3.UP * 5, 3.4, 11, Color("ffedbf"))
	for y in [0.5, 6.5, 10.3]:
		site.put(site.tube, base + Vector3.UP * y, Vector3(7.2, 0.46, 7.2), OAK)
	for tier in 6:
		var width := 9.35 - 1.37*tier
		site.put(site.roof,base+Vector3.UP*(12.9+tier*0.49),Vector3(width,5.0-tier*0.77,width),TILE.lightened(0.023*tier))
	for i in 16:
		var axes := Basis(Vector3.UP,TAU*i/16)
		site.put(site.cube,base+axes*Vector3(0,8.43,3.39),Vector3(0.14,3.8,0.15),OAK,axes)
		site.put(site.cube,base+axes*Vector3(0,7.34,4.02),Vector3(0.11,1.4,0.1),OAK,axes)
		site.put(site.cube,base+axes*Vector3(0,8.02,4.02),Vector3(1.61,0.1,0.13),OAK,axes)
	site.put(site.tube,base+Vector3.UP*6.62,Vector3(8.45,0.27,8.45),OAK)
	site.box(base + Vector3(0, 1.5, 3.37), Vector3(1.65, 3, 0.2), OAK)
	for i in 8:
		var axes := Basis(Vector3.UP, TAU * i / 8)
		site.put(site.cube, base + axes * Vector3(0, 4.7, 3.34), Vector3(0.8, 1.45, 0.22), CLOTH, axes)
	var sails := Pieces.new()
	rotors.append(sails)
	add_child(sails)
	sails.position = base + Vector3(0, 9.7, 4.6)
	sails.put(sails.blob, Vector3.ZERO, Vector3.ONE * 1.4, OAK)
	for i in 4:
		var axis := Basis(Vector3.BACK, i * PI / 2)
		sails.put(sails.cube, axis * Vector3(0, 4, 0), Vector3(0.28, 8.4, 0.28), OAK, axis)
		sails.put(sails.cube, axis * Vector3(0.83, 5.5, 0), Vector3(1.44, 5.1, 0.12), Color("fff6cf"), axis)
		for x in [0.18,1.49]:
			sails.put(sails.cube,axis*Vector3(x,5.5,0.1),Vector3(0.09,5.19,0.07),OAK,axis)
		for y in [3.0, 3.84, 4.68, 5.5, 6.32, 7.16, 8.0]:
			sails.put(sails.cube, axis * Vector3(0.8, y, 0.08), Vector3(1.64, 0.1, 0.1), OAK, axis)
	sails.finish()

func _fort(site: Pieces, center: Vector3) -> void:
	for side in [-1, 1]:
		for z in [-9, 9]:
			var tower := center + Vector3(11 * side, 0, z)
			var height := 13 if z > 0 else (27 if side < 0 else 20)
			site.pillar(tower + Vector3.UP * (height * 0.5 - 1), 3.2, height + 2, STONE)
			site.put(site.tube, tower + Vector3.UP * height, Vector3(7.2, 1.4, 7.2), EDGE)
			for y in range(1,height,5):
				site.put(site.tube,tower+Vector3.UP*y,Vector3(6.64,0.32,6.64),EDGE)
			for i in 14:
				if height == 27 and i in [0,7]:
					continue
				var radial := Basis(Vector3.UP,TAU*i/14)
				var rim := tower + radial.z*3.1 + Vector3.UP*(height+1.1)
				site.put(site.cube,rim,Vector3(0.84,1.15,0.76),STONE,radial)
				site.put(site.cube,rim+Vector3.UP*0.61,Vector3(0.99,0.17,0.94),EDGE,radial)
			site.pillar(tower+Vector3.UP*(height+0.36),3.19,0.72,EDGE)
			if height < 27:
				for tier in 3:
					var diameter := 6.4-tier*1.41
					site.put(site.roof,tower+Vector3.UP*(height+3.3+tier*1.87),Vector3(diameter,5.6,diameter),TILE.lightened(tier*0.04))
				site.beam(tower+Vector3.UP*(height+8),tower+Vector3.UP*(height+11),0.15,OAK)
				site.box(tower+Vector3(1.15,height+10,0),Vector3(2.3,1.15,0.08),CLOTH)
			else:
				site.box(tower+Vector3(0,height+0.58,4.2),Vector3(2.8,0.32,4.2),OAK,true)
			for i in 8:
				var axis := Basis(Vector3.UP, i * PI / 4)
				site.put(site.cube, tower + axis * Vector3(0, height - 3, 3.12), Vector3(0.48, 1.8, 0.25), OAK, axis)
		site.box(center + Vector3(11 * side, 3, 0), Vector3(1, 8, 16), STONE, true)
		site.box(center + Vector3(7 * side, 3, 9), Vector3(7, 8, 1), STONE, true)
		for i in range(-6, 7, 2):
			site.box(center + Vector3(11 * side, 7.5, i), Vector3(1.2, 1, 1), EDGE)
	for side: int in [-1,1]:
		site.box(center+Vector3(side*7,3,-9),Vector3(7,8,1),STONE,true)
		for i in 6:
			var foot := center+Vector3(side*(3.6+i*1.27),7.2,9)
			site.box(foot,Vector3(0.76,1.3,1.22),EDGE)
		var door := center+Vector3(side*2.22,1.66,9.63)
		for i in 4:
			site.box(door+Vector3(0,i*0.75-1.42,0),Vector3(0.65,0.7,0.24),OAK,false,side*0.44)
	_gate(site, center + Vector3(0, 0, 9))
	_gate(site, center + Vector3(0, 0, -9))

func _gate(site: Pieces, center: Vector3) -> void:
	for side in [-1, 1]:
		var base := center + Vector3(side * 3.1, 0, 0)
		site.box(base + Vector3.UP * 2, Vector3(1.4, 8, 1.5), STONE, true)
		for y in [0.45, 5.65]:
			site.box(base + Vector3.UP * y, Vector3(1.9, 0.8, 1.9), EDGE, true)
		site.box(base + Vector3(0, 3.7, 0.78), Vector3(0.92, 3.15, 0.1), CLOTH)
		site.put(site.cube, base + Vector3(0, 3.2, 0.85), Vector3(0.46, 0.46, 0.05), Color("ffd679"), Basis(Vector3.BACK, PI / 4))
	site.box(center + Vector3.UP * 6.55, Vector3(9.3, 1, 1.9), STONE, true)
	site.box(center + Vector3.UP * 7.2, Vector3(10.2, 0.4, 2.15), EDGE, true)
