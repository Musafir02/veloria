extends RefCounted

const Pieces := preload("res://world/pieces.gd")
const Valley := preload("res://world/valley.gd")
const Flowers := preload("res://world/wildflowers.gd")
const TREES := [
	Vector4(-9,-3,9.2,0), Vector4(11,-5,9.5,1),
	Vector4(-18,-14,7.1,1), Vector4(9,-24,7.8,0),
	Vector4(14,-28,6.2,1), Vector4(-26,-31,6.8,0),
	Vector4(26,-65,10.6,2), Vector4(-31,-47,9.1,1), Vector4(17,-48,8.7,1),
	Vector4(-12,-60,6.3,1), Vector4(12,-59,8.5,0),
	Vector4(-18,-64,8.8,0),
	Vector4(-20,-101,22.5,0), Vector4(13,-99,8.4,1)
]

var rng := RandomNumberGenerator.new()
var grove := Pieces.new()
var shrubs := Node3D.new()
var herbs := Node3D.new()
var blooms: Array[Mesh] = []
var petals := ShaderMaterial.new()
var fern: Mesh
var grass: Mesh
var bush: Mesh
var herb: Mesh
var land: Valley

func _models(scene: PackedScene, kind: String, archipelago := false) -> Array[Mesh]:
	var root := scene.instantiate()
	var models: Array[Mesh] = []
	var nodes := root.find_children("*","MeshInstance3D",true,false)
	if root is MeshInstance3D:
		nodes.append(root)
	for node: MeshInstance3D in nodes:
		var mesh: Mesh = node.mesh.duplicate()
		for i in mesh.get_surface_count():
			var source := mesh.surface_get_material(i) as StandardMaterial3D
			var mat := ShaderMaterial.new()
			mat.shader = preload("res://world/botanical.gdshader")
			mat.set_shader_parameter("atlas",source.albedo_texture)
			mat.set_shader_parameter("archipelago", archipelago)
			mat.set_shader_parameter("broadleaf", archipelago and kind == "tree")
			mat.set_shader_parameter("noise",preload("res://assets/nature/brush.png"))
			mat.set_shader_parameter("height",mesh.get_aabb().end.y)
			var bark := "Bark" in source.albedo_texture.resource_path
			mat.set_shader_parameter("wood",bark)
			mat.set_shader_parameter("crown",not bark and (kind == "tree" or kind == "gold" or (kind == "bush" and "Leaves" in source.albedo_texture.resource_path)))
			mat.set_shader_parameter("golden",kind == "gold")
			mat.set_shader_parameter("meadow",kind == "grass")
			mesh.surface_set_material(i,mat)
		models.append(mesh)
	root.free()
	return models

func build(parent: Node3D, terrain: Valley) -> void:
	land = terrain
	rng.seed = 766
	var trees := [
		_models(preload("res://assets/meadow/CommonTree_1.gltf"),"tree")[0],
		_models(preload("res://assets/meadow/CommonTree_5.gltf"),"tree")[0],
		_models(preload("res://assets/meadow/TwistedTree_3.gltf"),"gold")[0]
	]
	bush = _models(preload("res://assets/meadow/Bush_Common_Flowers.gltf"),"bush")[0]
	fern = _models(preload("res://assets/meadow/Fern_1.gltf"),"herb")[0]
	herb = _models(preload("res://assets/meadow/Plant_7.gltf"),"herb")[0]
	grass = _models(preload("res://assets/meadow/Grass_Common_Tall.gltf"),"grass")[0]
	petals.shader = preload("res://world/grass.gdshader")
	petals.set_shader_parameter("sight",30.0)
	for i in 3:
		blooms.append(Flowers.blossom(petals,5+i,0.117+i*0.011,0.041-i*0.009,0.22+i*0.18))
	for group in [grove, shrubs, herbs]:
		parent.add_child(group)
	for tree: Vector4 in TREES:
		var base := Vector3(tree.x,land.height_at(tree.x,tree.y),tree.y)
		var mesh: Mesh = trees[int(tree.w)]
		var scale := tree.z / mesh.get_aabb().end.y
		var width := 2.48 if tree.z > 16 else rng.randf_range(1.49,1.87)
		var tint := Color("c4ebed").lerp(Color("fffaba"),rng.randf()) if tree.w != 2 else Color.WHITE
		grove.put(mesh,base - Vector3.UP*0.18,Vector3(width,1,width*0.93)*scale,tint,Basis(Vector3.UP,rng.randf()*TAU))
		grove.barrier(base + Vector3.UP * 1.6,Vector3(0.72,3.6,0.72))
		land.shade_ground(base,tree.z * 0.58)
		for i in 5:
			var p := Vector2(tree.x,tree.y) + Vector2.from_angle(i*2.4)*rng.randf_range(0.95,2.9)
			_plant(shrubs,bush if i < 2 else fern,p,rng.randf_range(0.52,1.05))
	for i in 66:
		var z := rng.randf_range(-68,4)
		var side := -1 if i % 2 else 1
		var p := Vector2(land.trail(z)+side*rng.randf_range(2.45,5.8),z)
		if i < 12:
			p = Vector2(-11-i*1.4,-43+side*3.4)
		if i >= 58:
			var k := i-58
			var row := -3.5 - floorf(k/2.0)*19.3
			p = Vector2(land.trail(row)+side*(2.35+0.24*sin(k)),row)
		if i % 4 == 0:
			_plant(shrubs,bush,p,rng.randf_range(0.52,1.03))
		_plant(herbs,grass,p,rng.randf_range(0.44,0.82))
		for j in 5:
			_plant(herbs,herb,p + _offset(1.6),rng.randf_range(0.13,0.28))
		var flower := blooms[i % blooms.size()]
		var hue: Color = Flowers.PALETTE[i % Flowers.PALETTE.size()]
		var axis := Vector2.from_angle(rng.randf()*TAU)
		for j in 16:
			var spread := axis * rng.randf_range(-1.55,1.55) + _offset(0.72)
			var tint := hue if j % 5 else Color("fffdf0")
			_plant(herbs,flower,p + spread,rng.randf_range(0.48,0.77),tint)
	grove.finish(190)
	for tile: Pieces in shrubs.get_children():
		tile.finish(59,false)
	for tile: Pieces in herbs.get_children():
		tile.finish(39,false)

func _offset(radius: float) -> Vector2:
	return Vector2.from_angle(rng.randf()*TAU)*sqrt(rng.randf())*radius

func _plant(batch: Node3D, mesh: Mesh, p: Vector2, height: float, color := Color.WHITE) -> void:
	var y := land.height_at(p.x,p.y)
	if y < 0.95 or land.path_distance(p.x,p.y) < 1.82 or (absf(p.x)<3.4 and p.y < -63):
		return
	var base := Vector3(p.x,y-0.045,p.y)
	var size := height / mesh.get_aabb().end.y
	var tint := color.lerp(Color("f5ffe2"),rng.randf()*0.09)
	var key := str(floori(-p.y / 20.0))
	var tile := batch.get_node_or_null(key) as Pieces
	if not tile:
		tile = Pieces.new()
		tile.name = key
		batch.add_child(tile)
	tile.put(mesh,base,Vector3.ONE*size,tint,Basis(Vector3.UP,rng.randf()*TAU))
	if mesh == bush:
		land.shade_ground(base,height*1.7)
