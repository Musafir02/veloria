extends RefCounted

const Valley := preload("res://world/valley.gd")
const LEDGES := [
	Vector3(-9, 1.7, -12), Vector3(5, 2.6, -19), Vector3(-14, 2.2, -25),
	Vector3(13, 3.1, -35), Vector3(-29, 1.8, -38), Vector3(-15, 1.2, -55),
	Vector3(8, 1.6, -59), Vector3(-7, 1.1, -65), Vector3(12, 2.0, -69),
	Vector3(32, 5.8, -105), Vector3(56, 7.4, -107), Vector3(67, 5.1, -112),
	Vector3(-28, 5.4, -121), Vector3(-34, 8.2, -125),
	Vector3(-16, 1.35, -70), Vector3(7.5, 0.94, -68),
	Vector3(27.5, 0.96, -65.8), Vector3(29.3, 0.53, -65),
	Vector3(-5, 0.85, -94), Vector3(19, 1.8, -91),
	Vector3(-5.3, 0.72, -5), Vector3(5.5, 0.84, -11),
	Vector3(84, 8.4, -113), Vector3(98, 6.9, -110),
	Vector3(-90, 11.0, -149), Vector3(-106, 9.4, -153)
]

var rng := RandomNumberGenerator.new()
var surface := SurfaceTool.new()
var land: Valley

func build(parent: Node3D, valley: Valley) -> void:
	land = valley
	rng.seed = 809
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for ledge: Vector3 in LEDGES:
		for i in 5:
			var h := ledge.y * (1.0 - i * 0.17)
			var x := ledge.x + cos(i * 2.4) * ledge.y * sqrt(i) * 0.76
			var z := ledge.z + sin(i * 2.4) * ledge.y * sqrt(i) * 0.49
			if land.path_distance(x,z) < 2.8 + h * 1.6:
				continue
			var base := Vector3(x,land.height_at(x,z),z)
			land.shade_ground(base, h * 1.7)
			_stone(base, Vector3(h * 1.17,h,h * 0.77), false)
	for start: Vector3 in [Vector3(37,9,-112),Vector3(-126,11,-161),Vector3(80,7,-121),Vector3(-46,7,-138)]:
		for j in 9:
			var x := start.x + j * 3.3
			var z := start.z + sin(j*0.76)*2.1
			if land.path_distance(x,z) < 8 or Vector2(x,z).distance_to(land.FALLS) < 25:
				continue
			var h := start.y * (0.83 + 0.15*sin(j*0.81))
			var base := Vector3(x,land.height_at(x,z),z)
			land.shade_ground(base,5.3)
			_stone(base,Vector3(rng.randf_range(3.2,4.4),h,3.65),false)
	var crags := _finish(parent, 300.0)
	var stone := ShaderMaterial.new()
	stone.shader = preload("res://world/cliff.gdshader")
	stone.set_shader_parameter("brush", preload("res://assets/nature/brush.png"))
	stone.set_shader_parameter("terrain", preload("res://assets/nature/terrain.png"))
	crags.material_override = stone
	crags.create_trimesh_collision()
	surface.clear()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for i in 206:
		var z := rng.randf_range(-65.9, 6.0)
		var size := rng.randf_range(0.042,0.14)
		var offset := rng.randf_range(0.82,1.68) * (1 if i % 2 else -1)
		if i < 46:
			z = [-64.0,-42.0,-15.0,-2.0][i%4] + rng.randf_range(-1.8,1.8)
			size = rng.randf_range(0.095,0.29)
			offset = rng.randf_range(-1.24,1.24)
		_stone(Vector3(land.trail(z) + offset,0,z), Vector3(size,0.008 + size*0.07,size*0.58),true)
	var path := _finish(parent, 82.0)
	path.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _finish(parent: Node3D, distance: float) -> MeshInstance3D:
	surface.generate_normals()
	var node := MeshInstance3D.new()
	node.mesh = surface.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	node.material_override = mat
	node.visibility_range_end = distance
	parent.add_child(node)
	return node

func _stone(base: Vector3, size: Vector3, paving: bool) -> void:
	var hue := rng.randf()
	var color := Color("958071").lerp(Color("efd19d"),hue) if paving else Color("657285").lerp(Color("b0b5a1"),hue)
	var turn := rng.randf_range(-0.5,0.5)
	var lower := PackedVector3Array()
	var upper := PackedVector3Array()
	var shoulder := PackedVector3Array()
	var crown := base + Vector3.UP * size.y
	if paving:
		crown.y += land.height_at(base.x,base.z)
	for i in 7:
		var a := TAU * i / 7 + turn
		var v := Vector3(cos(a),0,sin(a)) * size * rng.randf_range(0.78,1.17)
		var bottom := base + v
		var top := base + v * (0.85 if paving else (0.79 if size.y > 4.0 else 0.59))
		if paving:
			bottom.y = land.height_at(bottom.x,bottom.z) - 0.012
			top.y = land.height_at(top.x,top.z) + size.y
		else:
			bottom.y -= size.y * 1.25
			top.x += size.x * 0.18
			top.y += size.y * (0.89 + 0.055 * sin(i*2.17 + turn)) + v.x * turn * 0.53 + v.z * 0.16
			var lip := base + v * (0.94 + 0.10 * cos(i*1.3))
			lip.y += size.y * (0.59 + 0.18 * sin(i*1.58 + hue))
			shoulder.append(lip)
		lower.append(bottom)
		upper.append(top)
	for i in 7:
		var j := (i+1)%7
		var tint := color.darkened(rng.randf_range(0.06,0.22))
		var ring := lower if paving else shoulder
		if not paving:
			_face(lower[i],lower[j],ring[i],tint)
			_face(ring[i],lower[j],ring[j],tint)
		_face(ring[i],ring[j],upper[i],color)
		_face(upper[i],ring[j],upper[j],color)
		_face(crown,upper[i],upper[j],color if paving else color.lerp(Color("9fb644"),0.68))

func _face(a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	surface.set_color(tint.srgb_to_linear())
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)
