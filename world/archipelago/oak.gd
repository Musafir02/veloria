extends RefCounted

class Detail:
	signal changed(bias: float)

	var bias := 1.0

	func attach(node: MultiMeshInstance3D) -> void:
		node.lod_bias = bias
		changed.connect(node.set_lod_bias)

	func adapt(level: int, pressure: float) -> void:
		var target: float = [0.52, 0.76, 1.0][level] * lerpf(1.0, 0.54, clampf(pressure, 0.0, 1.0))
		if not is_equal_approx(bias, target):
			bias = target
			changed.emit(bias)

var lobes: Array[Vector4] = []
var wood_count := 0
var mid_wood := PackedInt32Array()
var far_wood := PackedInt32Array()
var leaf_count := 0
var crown_phase := 0.0
var mature := false
var wood := SurfaceTool.new()
var leaves := SurfaceTool.new()
var rng := RandomNumberGenerator.new()

func build(species: int) -> ArrayMesh:
	crown_phase = species * 1.71
	mature = species == 3
	rng.seed = 31703 + species * 4729
	var bark := ShaderMaterial.new()
	bark.shader = preload("res://world/archipelago/oak_bark.gdshader")
	bark.set_shader_parameter("brush", preload("res://assets/nature/brush.png"))
	var crown := ShaderMaterial.new()
	crown.shader = preload("res://world/archipelago/oak_leaf.gdshader")
	crown.set_shader_parameter("atlas", preload("res://assets/archipelago/oak_foliage.svg"))
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	wood.set_material(bark)
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	leaves.set_material(crown)
	if species == 3:
		_veteran()
	else:
		_broadleaf(species)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, wood.commit_to_arrays(), [], {0.0041: mid_wood, 0.0082: far_wood})
	mesh.surface_set_material(0, bark)
	var arrays := leaves.commit_to_arrays()
	_bake_shade(arrays)
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var medium := PackedInt32Array()
	var distant := PackedInt32Array()
	for i in range(0, indices.size(), 6):
		if i % 18 != 12:
			medium.append_array(indices.slice(i, i + 6))
		if i % 18 == 0:
			distant.append_array(indices.slice(i, i + 6))
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {0.0041: medium, 0.0072: distant})
	mesh.surface_set_material(1, crown)
	return mesh

func _broadleaf(species: int) -> void:
	var up := Vector3.UP
	var twist := Vector3(0.03, 0, 0.018).rotated(up, species * 2.1)
	var girth := 1.06 if species == 2 else 0.94
	var fork := up * (0.29 + 0.032 * species) + twist
	var shoulder := fork + up * 0.17 - twist * 1.27
	var top := shoulder + up * 0.255 + twist * 1.4
	_limb([up * -0.057, up * 0.055 - twist * 0.38, up * 0.139 - twist * 0.25, fork * 0.69 - twist * 0.33, fork, shoulder, top],
		[0.095, 0.057, 0.041, 0.035, 0.036, 0.027, 0.007], 14, girth)
	for i in 7:
		var ray := Vector3.RIGHT.rotated(up, i * 0.898 + 0.35)
		var end := ray * rng.randf_range(0.126, 0.182)
		_limb([up * rng.randf_range(0.13, 0.19) + ray * 0.011, ray * 0.054 + up * 0.052 - twist * 0.3,
			end * 0.74 + up * 0.018, end - up * 0.045], [0.012, 0.031, 0.021, 0.006], 6, girth)
	for j in 10:
		var ray := Vector3.RIGHT.rotated(up, 2.4 * j + 0.31 * species)
		var side := ray.cross(up)
		var t := j / 9.0
		var origin := fork.lerp(shoulder, t * 1.5) if t <= 0.67 else shoulder.lerp(top, (t - 0.67) * 1.82)
		var length := rng.randf_range(0.213, 0.256) * (1.0 - t * 0.31) * (1.0 + 0.16 * cos(j * 2.4 + crown_phase))
		var knee := origin + side * (0.023 * cos(j * 3.71)) + ray * (length * 0.33) + up * rng.randf_range(0.079, 0.129)
		var elbow := origin + ray * (length * 0.72) + side * (0.033 + 0.036 * sin(j + crown_phase)) + up * 0.145
		var tip := origin + ray * length + up * rng.randf_range(0.202, 0.253)
		var weight := (1.0 - t * 0.44) * girth
		_limb([origin, knee, elbow, tip], [0.024, 0.016, 0.009, 0.003], 7, weight)
		var split := knee - side * 0.067 + up * 0.047
		var twig := split - side * 0.028 + ray * 0.047 + up * 0.068
		_limb([knee, split, twig], [0.012, 0.008, 0.002], 5, weight)
		var spur := elbow + side * 0.067 + up * 0.042
		_limb([elbow, spur, spur + ray * 0.041 + up * 0.025], [0.009, 0.005, 0.001], 4, weight)
		_limb([tip.lerp(elbow, 0.24), tip + ray * 0.042, tip + ray * 0.091 + up * 0.033],
			[0.005, 0.003, 0.0009], 3, 1.0)
		_cluster(tip, 0.159, 31)
		_cluster(twig, 0.122, 21)
		_cluster(spur + up * 0.021, 0.097, 12)
	_cluster(top + up * 0.047, 0.19, 48)

func _veteran() -> void:
	var trunk := [Vector3(0, -0.055, 0), Vector3(0.008, 0.04, 0), Vector3(0.012, 0.115, 0.005),
		Vector3(0.032, 0.21, -0.007), Vector3(0.047, 0.308, -0.010), Vector3(0.04, 0.415, 0.004),
		Vector3(0.065, 0.56, 0.023), Vector3(0.043, 0.74, 0.02), Vector3(0.081, 0.875, 0.026)]
	_limb(trunk, [0.098, 0.059, 0.043, 0.036, 0.038, 0.029, 0.024, 0.016, 0.002], 18, 1.0)
	for i in 9:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 9.0)
		var turn := ray.cross(Vector3.UP) * sin(i * 3.7) * 0.035
		var toe := ray * rng.randf_range(0.119, 0.196)
		var knot := ray * 0.061 + Vector3(0.01, 0.054, 0)
		_limb([trunk[3] + ray * 0.021, trunk[2] + ray * 0.03, knot, toe * 0.78 + turn + Vector3.UP * 0.023,
			toe + turn * 0.5 - Vector3.UP * 0.049], [0.004, 0.017, 0.025, 0.014, 0.004], 6, 1.0)
	_limb([trunk[3], Vector3(0.084, 0.289, 0.004), Vector3(0.126, 0.346, 0.027),
		Vector3(0.194, 0.393, 0.017), Vector3(0.242, 0.458, 0.025), Vector3(0.339, 0.511, 0.014)],
		[0.019, 0.027, 0.018, 0.012, 0.008, 0.001], 9, 1.0)
	_limb([Vector3(0.122, 0.343, 0.026), Vector3(0.146, 0.407, 0.06), Vector3(0.17, 0.483, 0.09)],
		[0.013, 0.008, 0.002], 7, 1.0)
	_limb([Vector3(0.189, 0.39, 0.018), Vector3(0.244, 0.401, -0.028), Vector3(0.312, 0.454, -0.06)],
		[0.009, 0.006, 0.001], 5, 1.0)
	_cluster(Vector3(0.332, 0.509, 0.01), 0.131, 56)
	_cluster(Vector3(0.293, 0.456, -0.062), 0.111, 41)
	_cluster(Vector3(0.159, 0.481, 0.068), 0.131, 50)
	for i in 9:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, i * 2.39996 + 2.68)
		var side := ray.cross(Vector3.UP)
		var origin: Vector3 = trunk[4 + i / 3]
		var knee := origin + ray * 0.067 + Vector3.UP * rng.randf_range(0.057, 0.145)
		var elbow := knee + ray * 0.081 + side * (0.031 + 0.045 * sin(i * 3.7)) + Vector3.UP * 0.047
		var tip := elbow + ray * 0.073 + Vector3.UP * rng.randf_range(0.05, 0.136)
		var fork := knee - side * 0.078 + Vector3.UP * 0.08
		var bud := fork + ray * 0.05 + Vector3.UP * 0.068
		_limb([origin, knee, elbow, tip], [0.021, 0.014, 0.009, 0.001], 7, 1.0)
		_limb([knee, fork, bud], [0.01, 0.006, 0.001], 5, 1.0)
		var crotch := elbow.lerp(tip, 0.35)
		var twig := crotch - side * 0.062 + Vector3.UP * 0.038
		_limb([crotch, twig, twig + ray * 0.044 + Vector3.UP * 0.035], [0.005, 0.003, 0.0008], 3, 1.0)
		_cluster(tip, 0.153, 35)
		_cluster(bud, 0.117, 22)
	_cluster(trunk.back(), 0.179, 54)
	_cluster(Vector3(0.141, 0.623, -0.078), 0.137, 24)
	_cluster(Vector3(-0.038, 0.584, 0.117), 0.128, 21)

func _limb(points: Array, radii: Array, sides: int, weight: float) -> void:
	if sides >= 7:
		var smooth: Array = []
		var taper: Array = []
		for k in points.size() - 1:
			var p: Vector3 = points[k]
			var q: Vector3 = points[k + 1]
			var prev: Vector3 = points[k - 1] if k > 0 else p + (p - q)
			var after: Vector3 = points[k + 2] if k + 2 < points.size() else q + (q - p)
			smooth.append(p)
			smooth.append(p.cubic_interpolate(q, prev, after, 0.5))
			taper.append(radii[k])
			taper.append(lerpf(radii[k], radii[k + 1], 0.5))
		smooth.append(points.back())
		taper.append(radii.back())
		points = smooth
		radii = taper
	var first := wood_count
	var tangent := Vector3.RIGHT
	var distance := 0.0
	for i in points.size():
		var p: Vector3 = points[i]
		var axis: Vector3 = points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]
		axis = axis.normalized()
		tangent = tangent.slide(axis).normalized()
		if tangent.length_squared() < 0.1:
			tangent = Vector3.FORWARD.slide(axis).normalized()
		if i > 0:
			distance += p.distance_to(points[i - 1])
		for k in sides + 1:
			var angle := TAU * k / sides
			var normal := tangent.rotated(axis, angle)
			var ridge := sin(5.0 * angle + 7.0 * distance) + 0.71 * cos(3.0 * angle - distance * 9.0)
			var radius := float(radii[i]) * weight * (1.0 + 0.109 * ridge)
			wood.set_normal((normal + axis * 0.11).normalized())
			wood.set_uv(Vector2(float(k) / sides, distance))
			wood.set_color(Color.WHITE * (0.81 + 0.18 * ridge))
			wood.add_vertex(p + normal * radius)
			wood_count += 1
			if i > 0 and k > 0:
				var a := first + (i - 1) * (sides + 1) + k - 1
				var b := a + sides + 1
				for index in [a, b, a + 1, a + 1, b, b + 1]:
					wood.add_index(index)

	if sides >= 5:
		_simplify(mid_wood, first, points.size(), sides, 2, 8 if sides > 7 else 4)
	if sides >= 7:
		_simplify(far_wood, first, points.size(), sides, 2, 6 if sides > 7 else 3)

func _simplify(indices: PackedInt32Array, first: int, rings: int, sides: int, step: int, edges: int) -> void:
	for i in range(0, rings - 1, step):
		var low := first + i * (sides + 1)
		var high := first + mini(i + step, rings - 1) * (sides + 1)
		for k in edges:
			var a := roundi(float(k * sides) / edges)
			var b := roundi(float((k + 1) * sides) / edges)
			indices.append_array(PackedInt32Array([low + a, high + a, low + b, low + b, high + a, high + b]))

func _bake_shade(arrays: Array) -> void:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	for first in range(0, points.size(), 4):
		var p := (points[first] + points[first + 1] + points[first + 2] + points[first + 3]) * 0.25
		var cover := 0.0
		for lobe in lobes:
			var dy := lobe.y - p.y
			if dy < -lobe.w * 0.6:
				continue
			var dx := lobe.x - p.x
			var dz := lobe.z - p.z
			var radius := lobe.w + maxf(0.0, dy) * 0.24
			var overlap := 1.0 - (dx * dx + dz * dz) / (radius * radius)
			if overlap > 0.0:
				cover += overlap * smoothstep(-lobe.w * 0.6, lobe.w * 0.4, dy)
		var sky := 1.0 / (1.0 + cover * 0.69)
		var tint := Color(0.55,0.68,0.86,0.32).lerp(Color.WHITE, sky)
		for k in 4:
			colors[first + k] *= tint
	arrays[Mesh.ARRAY_COLOR] = colors

func _cluster(center: Vector3, radius: float, count: int) -> void:
	lobes.append(Vector4(center.x,center.y,center.z,radius))
	var phase := center.dot(Vector3(29, 37, 19)) + crown_phase
	var reach := 1.0 + 0.12 * sin(phase)
	for i in count:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, i * 2.39996 + phase)
		var span := sqrt(rng.randf())
		var spread := ray * span * (1.0 + 0.11 * sin(i * 0.87 + phase))
		spread.x *= reach
		var rise := rng.randf_range(-0.26, 0.29) + 0.53 * sqrt(1.0 - span * span) - 0.19 * span
		var p := center + (spread + Vector3.UP * rise) * radius
		var shell := smoothstep(0.58, 1.0, span)
		var tilt := rng.randf_range(-0.86, 1.16)
		var right := ray.cross(Vector3.UP).rotated(ray, tilt)
		var along := ray.rotated(right, rng.randf_range(-0.92, 0.64) - 0.19 * span)
		var shade := clampf(0.39 + rise * 0.8 + rng.randf_range(-0.19, 0.17), 0.05, 1.0)
		var layer := leaf_count / 4 % 3
		var size: float = radius * rng.randf_range(0.32, 0.51) * [1.25, 0.98, 0.8][layer]
		var paint := 0.5 + 0.5 * sin(phase + i * 1.37)
		var normal := (Vector3.UP * (1.04 + rise) + spread * 1.16).normalized()
		var trim := 0.32 if mature else 0.21
		size *= 1.0 - shell * trim - (0.14 if layer == 2 else 0.0)
		var tile := 1.0 if (i + count) % 5 < 2 or (mature and shell > 0.5) else 0.0
		var bend := right.cross(along) * size * (0.145 + 0.14 * paint)
		var width := size * (0.88 + 0.18 * paint)
		var first := leaf_count
		leaf_count += 4
		var light := 0.102 + 0.21 * p.x if mature else 0.0
		var exposure := light + 0.39 * (shade - 0.51) + 0.13 * normal.x
		var shade_color := Color(0.014,0.052,0.043).lerp(Color(0.048,0.136,0.043),paint)
		var opening := smoothstep(0.14, 0.86, shade + 0.125)
		var intensity := 0.13 + 0.93 * (0.64 + 0.36 * opening) + 0.15 * paint
		for uv: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]:
			var across := 2.0 * uv.x - 1.0
			var tip := 1.0 - uv.y
			var vertex := p + right * across * width + along * (2.0 * tip - 1.0) * size
			vertex += bend * across * (2.0 * tip - 1.0)
			var sun := smoothstep(0.37, 1.07, vertex.y + exposure)
			var green := shade_color.lerp(Color(0.19,0.375,0.044),sun)
			var pigment := green.lerp(Color(0.55,0.56,0.067),smoothstep(0.64,1.0,sun)) * intensity
			pigment.a = 1.0
			leaves.set_normal((normal + right * across * 0.21 + along * tip * 0.18).normalized())
			leaves.set_color(pigment)
			var u := 1.0 - uv.x if i % 2 else uv.x
			leaves.set_uv(Vector2(0.5 * (tile + u), uv.y))
			leaves.set_uv2(Vector2(vertex.dot(Vector3(23.0,16.0,8.0)), (span * 0.65 + 0.35) * (0.44 + tip * 0.56)))
			leaves.add_vertex(vertex)
		for index in [0, 1, 2, 0, 2, 3]:
			leaves.add_index(first + index)
