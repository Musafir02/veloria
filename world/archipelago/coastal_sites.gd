extends RefCounted

const Terrain := preload("res://world/archipelago/terrain.gd")
const Pieces := preload("res://world/pieces.gd")
const TIMBER := Color("88644a")
const WET_WOOD := Color("554338")
const IRON := Color("655c4a")
const STONE := Color("a49f8e")
const TRIM := Color("c4b8a0")
const SHADOW := Color("4a514f")
const MOSS := Color("797e53")

var land: Terrain
var fabric := ShaderMaterial.new()
var timber := ShaderMaterial.new()

func setup(terrain: Terrain) -> void:
	land = terrain
	fabric.shader = preload("res://world/archipelago/weathered_canvas.gdshader")
	fabric.set_shader_parameter("grain", preload("res://assets/nature/brush.png"))
	timber.shader = preload("res://world/archipelago/yard_timber.gdshader")
	timber.set_shader_parameter("grain", preload("res://assets/nature/brush.png"))

func wreck(site: Pieces) -> void:
	var heading := Basis(Vector3.UP, -0.59)
	var along := Vector2(heading.z.x, heading.z.z)
	var bow := _surface(site, along * 12.0).y
	var stern := _surface(site, -along * 14.0).y
	var pitch := atan2(stern - bow, 26.0)
	var heel := heading * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.FORWARD, 0.26)
	var bed := Vector3.UP * ((bow + stern) * 0.5 - 0.52)
	var hull := SurfaceTool.new()
	hull.begin(Mesh.PRIMITIVE_TRIANGLES)
	hull.set_smooth_group(-1)
	for i in 18:
		for side: float in [-1.0, 1.0]:
			for plank in 6:
				if i > 11 and plank > 2 + (i * 3 + int(side)) % 3:
					continue
				if i > 14 and plank > 0 and (plank + i) % 3 == 1:
					continue
				var z0 := -14.0 + i * 1.49
				var z1 := z0 + 1.515
				var u0 := plank / 6.0 + 0.006
				var u1 := (plank + 1) / 6.0 - 0.006
				var shade := TIMBER.lerp(WET_WOOD, (1.0 - u1) * 0.53 + 0.28 * absf(sin(i * 4.82 + plank)))
				var a := bed + heel * _hull_point(z0, u0, side)
				var b := bed + heel * _hull_point(z1, u0, side)
				var c := bed + heel * _hull_point(z0, u1, side)
				var d := bed + heel * _hull_point(z1, u1, side)
				_plank(hull, [a, b, c, d], shade)
	_install(site, "ClinkerHull", hull, timber)
	for frame in 13:
		var z := -12.7 + frame * 1.99
		for side: float in [-1.0, 1.0]:
			var low := bed + heel * _hull_point(z, 0.14, side)
			var middle := bed + heel * _hull_point(z, 0.59, side)
			var high := bed + heel * _hull_point(z + (0.36 if frame > 7 else 0), 1.0, side)
			site.beam(low, middle, 0.32, WET_WOOD)
			site.beam(middle, high, 0.28, TIMBER)
	site.beam(bed + heel * Vector3(0, -0.2, -14.0), bed + heel * Vector3(0, 0.08, 12.0), 0.83, WET_WOOD)
	site.beam(bed + heel * Vector3(0, 0.42, -3.5), bed + heel * Vector3(1.2, 13.6, -4.5), 0.56, TIMBER)
	# The broken yard has swung off the line of the hull in the crosswind.
	var yard := heel * Basis(Vector3.UP, 0.93) * Basis(Vector3.BACK, 0.18)
	var mast := bed + heel * Vector3(0.96, 10.7, -4.4)
	var tip := mast - yard.x * 5.4
	site.beam(tip, mast + yard.x * 5.4, 0.22, WET_WOOD)
	site.beam(tip, bed + heel * Vector3(1.18, 13.32, -4.5), 0.058, IRON)
	for sign_x: float in [-1.0, 1.0]:
		site.beam(bed + heel * Vector3(sign_x * 3.82, 3.0, 0.1), bed + heel * Vector3(1.14, 13.18, -4.5), 0.049, IRON)
	add_canvas(site, tip + yard.x * 0.21, yard, Vector2(10.1, 6.8), Color("d9c49e"), false)
	var deck_axes := heel
	for j in 12:
		var z := -10.6 + 0.93 * j
		var wide := 2.0 + 1.45 * sin(PI * float(j) / 16.0)
		var center := bed + deck_axes * Vector3(0, 1.17 + 0.05 * sin(j * 2.1), z)
		site.put(site.cube, center, Vector3(wide * 1.83, 0.18, 0.88), TIMBER.darkened(0.15 * absf(sin(j * 4.0))), deck_axes)
	site.barrier(bed + deck_axes * Vector3(0, 1.08, -5.70), Vector3(4.2, 0.23, 10.85), deck_axes)
	for debris: Vector2 in [Vector2(7, 5), Vector2(-8, 0), Vector2(6, 10), Vector2(-8, 12), Vector2(5, -10), Vector2(8, -5)]:
		var p := _surface(site, debris)
		var axis := Vector3(cos(debris.y), 0.09, sin(debris.y))
		site.beam(p + axis, p - axis * 1.35, 0.14, TIMBER)
		site.put(site.tube, p + Vector3.UP * 0.39, Vector3(0.65, 0.85, 0.65),
			TIMBER, Basis(Vector3.FORWARD, debris.y * 0.36))

func _hull_point(z: float, height: float, side: float) -> Vector3:
	var t := clampf((z + 14.0) / 26.85, 0.0, 1.0)
	var width := 0.24 + 4.14 * pow(maxf(0.0, sin(PI * pow(t, 0.82))), 0.68)
	var flare := 0.10 + 0.90 * pow(height, 0.72)
	var shear := 0.52 + 1.55 * pow(absf(t * 2.0 - 1.0), 2.0)
	return Vector3(side * width * flare, height * (2.8 + shear) - 0.58, z)

func _stranded_cutter(site: Pieces) -> void:
	var keel := Vector3(37.1, -site.position.y - 0.84, 42.2)
	var axes := Basis(Vector3.UP, -0.29) * Basis(Vector3.BACK, -0.29) * Basis(Vector3.RIGHT, 0.094)
	var hull := SurfaceTool.new()
	hull.begin(Mesh.PRIMITIVE_TRIANGLES)
	hull.set_smooth_group(-1)
	for i in 14:
		var z0 := -11.0 + i * 1.64
		var z1 := z0 + 1.655
		for side: float in [-1.0, 1.0]:
			var rib := keel + axes * _hull_point(z0, 0.06, side)
			var gunwale := keel + axes * _hull_point(z0, 1.07, side)
			site.beam(rib, gunwale, 0.26, WET_WOOD)
			for plank in 6:
				if i < 3 and plank > i + 2:
					continue
				var lo := plank / 6.0
				var hi := lo + 0.158
				var shade := WET_WOOD.lerp(TIMBER, 0.53 + 0.36 * cos(i * 3.8 + plank))
				var corners := []
				for h: float in [lo, hi]:
					for z: float in [z0, z1]:
						corners.append(keel + axes * _hull_point(z, h, side))
				_plank(hull, corners, shade)
	_install(site, "StrandedCutter", hull, timber)
	var mast := keel + axes * Vector3(0, 12.8, -1.6)
	var yard := axes * Basis(Vector3.UP, -0.46)
	var center := mast - axes.y * 2.7
	site.beam(keel, mast, 0.53, TIMBER)
	site.beam(center - yard.x * 4.7, center + yard.x * 4.7, 0.27, WET_WOOD)
	for side: float in [-1, 1]:
		site.beam(center + yard.x * 4.6 * side, mast, 0.076, IRON)
		site.beam(keel + axes * Vector3(side * 3.6, 2.5, 5.1), mast, 0.071, IRON)
	add_canvas(site, center - yard.x * 4.3, yard, Vector2(8.6, 5.1), Color("ccb484"), false)
	for i in 8:
		var step := keel + axes * Vector3(0, 1.27, i * 1.28 - 5.0)
		site.put(site.cube, step, Vector3(5.7, 0.21, 1.23), TIMBER, axes)
	site.barrier(keel + axes.y * 1.1, Vector3(5.7, 0.5, 10.4), axes)

func fortress_details(site: Pieces) -> void:
	_stranded_cutter(site)
	for x: float in [-13.0, 13.0]:
		for z: float in [-13.0, 13.0]:
			var base := _surface(site, Vector2(x, z))
			for angle in [0.56, 1.57, 2.59, 4.72]:
				var front := Vector3(cos(angle), 0, sin(angle))
				var orientation := Basis(Vector3.UP, atan2(front.x, front.z))
				var level := 6.6 if z > 0 else 9.8
				var p := base + front * 4.24 + Vector3.UP * level
				site.put(site.cube, p, Vector3(0.42, 2.13, 0.18), SHADOW, orientation)
				site.put(site.cube, p + Vector3.UP * 1.18, Vector3(0.79, 0.21, 0.25), TRIM, orientation)
				site.put(site.cube, p - Vector3.UP * 1.12, Vector3(0.79, 0.26, 0.29), STONE, orientation)
	for i in 13:
		var x := (i - 6) * 2.24
		if absf(x) < 5.15:
			continue
		var p := _surface(site, Vector2(x, 13.0))
		site.box(p + Vector3.UP * (7.11 + 0.35 * sin(i)), Vector3(1.26, 1.53, 1.86), TRIM)
		var support := Vector3(x, p.y + 1.35, p.z + 1.01)
		site.box(support, Vector3(0.93, 3.25, 1.24), STONE, true)
	for x: float in [-4.55, 4.55]:
		var p := _surface(site, Vector2(x, 14.31))
		site.box(p + Vector3.UP * 0.37, Vector3(2.50, 0.73, 2.2), STONE, true)
		site.box(p + Vector3.UP * 1.14, Vector3(2.15, 0.65, 2.0), TRIM, true)
		var banner := p + Vector3(0, 5.25, 0.98)
		site.beam(banner - Vector3.RIGHT * 0.84, banner + Vector3.RIGHT * 0.84, 0.086, IRON)
		add_canvas(site, banner - Vector3.RIGHT * 0.73, Basis.IDENTITY, Vector2(1.46, 3.2), Color("8d5341"), false)
	for i in 12:
		var angle := i * TAU / 12.0
		var toward := Vector3(sin(angle), 0, cos(angle))
		var axis := Basis(Vector3.UP, angle)
		var base := _surface(site, Vector2(0, -4)) + toward * 5.59
		for level: float in [14.5, 18.2]:
			var opening := base + Vector3.UP * level
			site.put(site.cube, opening, Vector3(0.82, 2.13, 0.23), Color("25232c"), axis)
			site.put(site.cube, opening + Vector3.UP * 1.14, Vector3(1.16, 0.26, 0.51), TRIM, axis)
			site.put(site.cube, opening - Vector3.UP * 1.14, Vector3(1.28, 0.22, 0.54), TRIM, axis)
	var entry := _surface(site, Vector2(0, 20))
	for i in 7:
		var p := _surface(site, Vector2(-0.65 * sin(i), 18.8 - 1.01 * i))
		site.box(p - Vector3.UP * 0.07, Vector3(3.7 - 0.10 * i, 0.28, 0.98), STONE.lerp(MOSS, 0.19), true)
	for p: Vector2 in [Vector2(-10, 20.2), Vector2(10, 19.3), Vector2(3.3, 23.5), Vector2(11.5, 26.6)]:
		var floor := _surface(site, p)
		site.put(site.cube, floor + Vector3.UP * 0.25, Vector3(1.19, 1.1, 1.6), TRIM, Basis(Vector3.UP, p.x))
	site.put(site.cube, entry + Vector3(-2.36, 0.54, -0.28), Vector3(1.12, 0.82, 1.25), MOSS, Basis(Vector3.UP, 0.62))

func add_canvas(parent: Node3D, origin: Vector3, axes: Basis, size: Vector2, tint: Color, streamer: bool) -> void:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 12 if streamer else 16
	for i in steps:
		var t0 := float(i) / steps
		var t1 := float(i + 1) / steps
		for corner: Vector2 in [Vector2(t0, 0), Vector2(t1, 0), Vector2(t0, 1),
			Vector2(t1, 0), Vector2(t1, 1), Vector2(t0, 1)]:
			var u := corner.x
			var p := Vector3(u * size.x, 0, 0)
			if streamer:
				var fork := maxf(0.0, (u - 0.75) * 4.0)
				p.y = -size.y * corner.y * (0.62 + sin(u * PI)) - 0.76 * sin(u * TAU)
				p.z = 0.81 * sin(u * 9.3) + 0.57 * corner.y
				p.x += fork * (0.68 - 1.52 * corner.y)
			else:
				var rip := maxf(0.0, 0.64 - absf(u - 0.36) * 12.0) + maxf(0.0, 0.49 - absf(u - 0.74) * 14.0)
				var dip := (0.44 + 0.41 * sin(u * 2.8) + 0.13 * sin(u * 26.0) - rip) * corner.y
				p.y = -size.y * dip + 0.15 * u
				p.z = sin(u * PI) * (0.18 + 0.8 * corner.y)
			mesh.set_uv(corner)
			mesh.add_vertex(p)
	var material := fabric.duplicate() as ShaderMaterial
	material.set_shader_parameter("cloth_tint", tint)
	material.set_shader_parameter("movement", 0.45 if streamer else 0.20)
	var canvas := _install(parent, "WeatheredCanvas", mesh, material)
	canvas.transform = Transform3D(axes, origin)
	canvas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _surface(site: Pieces, offset: Vector2) -> Vector3:
	var y := land.surface_height_at(site.position.x + offset.x, site.position.z + offset.y) - site.position.y
	return Vector3(offset.x, y, offset.y)

func _install(parent: Node3D, label: String, brush: SurfaceTool, material: Material) -> MeshInstance3D:
	brush.generate_normals()
	var model := MeshInstance3D.new()
	model.name = label
	model.mesh = brush.commit()
	model.material_override = material
	parent.add_child(model)
	return model

func _plank(mesh: SurfaceTool, corners: Array, tint: Color) -> void:
	for i in [0, 1, 2, 1, 3, 2]:
		var uv := Vector2(float(i % 2), float(i / 2))
		mesh.set_uv(uv)
		mesh.set_color(tint.srgb_to_linear())
		mesh.add_vertex(corners[i])
