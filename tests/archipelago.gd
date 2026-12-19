extends SceneTree

const Scene := preload("res://world/archipelago/archipelago.tscn")
const Terrain := preload("res://world/archipelago/terrain.gd")

var world := Scene.instantiate()
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, detail: String) -> void:
	if ok:
		print("PASS ", detail)
	else:
		failures += 1
		printerr("FAIL ", detail)

func _frames(count: int) -> void:
	for i in count:
		await physics_frame

func _run() -> void:
	root.add_child(world)
	await _frames(35)
	var terrain: Terrain = world.land
	var hero = world.hero
	_check(world.ready_to_play and hero.is_on_floor(), "archipelago scene and spawn collision")
	_check(terrain.landmarks.size() == 24 and world.sites.sites.size() == 24, "all 24 manifest landmarks instantiated")
	for part in [["G", "CarvedMonarch"], ["D", "CrystalPortal"]]:
		var site: Node3D = world.sites.sites[part[0]]
		var carving := site.get_node(part[1]) as MeshInstance3D
		_check(carving.mesh.get_surface_count() == 1 and carving.mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_COLOR != 0,
			"%s imports as a single surface with baked pigment" % part[1])
		var rooted := false
		for child in site.get_children():
			if child is MultiMeshInstance3D and child.multimesh.mesh == world.sites.sanctuaries.roots:
				rooted = child.multimesh.instance_count > 1
		_check(rooted, "%s batches the mature trees' roots" % part[1])
	_check_visibility(terrain)
	for cove: Vector2 in [Vector2(2186, 2518), Vector2(3598, 3204)]:
		_check(terrain.surface_height_at(cove.x, cove.y) < -2.0 and terrain.biome_at(cove.x, cove.y) == 0
			and world.water.surface_at(cove) == 0.0, "tidal inlet has swimmable depth at %s" % cove)
	var exact := true
	for entry in terrain.landmarks:
		var site: Node3D = world.sites.sites[entry.id]
		exact = exact and absf(terrain.height_at(entry.x_m, entry.z_m) - entry.terrain_y_m) < 0.06
		exact = exact and site.position.is_equal_approx(Vector3(entry.x_m, entry.terrain_y_m, entry.z_m))
	_check(exact, "north-up terrain orientation and manifest locations")
	_check(terrain.heights.size() == 8396802 and terrain.biomes.size() == 4198401, "full precision pack sample counts")
	_check(terrain.height_at(0, 0) < 0.0 and terrain.height_at(4000, 4000) < 0.0, "ocean at world corners")
	_check(terrain.biome_at(1160.16, 539.06) == 8 and terrain.biome_at(859.38, 1904.3) == 1, "categorical snow and freshwater biome IDs")
	_check(world.water.surface_at(Vector2(800, 1880)) == 27.0 and world.water.surface_at(Vector2(2000, 3500)) == 0.0, "separate lake and ocean elevations")
	_check(world.water.surface_at(Vector2(852, 2180)) > world.water.surface_at(Vector2(712, 2648)), "downhill river surface")
	var tile := Vector2i(10, 7)
	var near := terrain._chunk(tile, Terrain.TERRAIN_STEP)
	var far := terrain._chunk(tile + Vector2i.RIGHT, Terrain.HORIZON_STEP)
	var near_vertices: PackedVector3Array = near.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var far_vertices: PackedVector3Array = far.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var near_side := Terrain.QUADS / Terrain.TERRAIN_STEP + 1
	var far_side := Terrain.QUADS / Terrain.HORIZON_STEP + 1
	var seamless := true
	for i in (far_side - 1) * 4 + 1:
		var row := i / 4
		var a := far_vertices[row * far_side].y
		var b := far_vertices[mini(row + 1, far_side - 1) * far_side].y
		var y := near_vertices[i * near_side + near_side - 1].y
		seamless = seamless and absf(y - lerpf(a, b, (i % 4) * 0.25)) < 0.0001
	_check(seamless, "mixed LOD edge includes all common samples with no height gaps")
	var verge := Vector2(1037.0, 1403.0) / Terrain.SPACING
	var corner := verge.floor() * Terrain.SPACING
	var mean := 0.0
	for offset: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.ONE]:
		var point := corner + offset * Terrain.SPACING
		mean += terrain.trail_at(point.x, point.y) * 0.25
	var mid := corner + Vector2.ONE * Terrain.SPACING * 0.5
	_check(mean > 0.0 and mean < 1.0 and is_equal_approx(terrain.trail_at(mid.x, mid.y), mean),
		"terrain and planting use linear trail coverage between samples")
	var landed := false
	var fell := false
	var glided := false
	Input.action_press("leap")
	hero.queue_jump()
	await _frames(7)
	_check(hero.visual.state == "jump", "grounded to jump")
	for i in 70:
		await physics_frame
		fell = fell or hero.visual.state == "fall"
		landed = landed or hero.visual.state == "land"
		glided = glided or hero.visual.glider.visible
	Input.action_release("leap")
	_check(fell and landed and hero.is_on_floor() and not glided, "held normal jump falls and lands with the glider folded")
	Input.action_press("lower")
	await _frames(5)
	_check(hero.crouching and hero.visual.state == "crouch", "grounded crouch reduces capsule and changes pose")
	Input.action_press("north")
	await _frames(12)
	_check(hero.visual.state == "crouch_walk" and hero.velocity.length() < 1.8, "crouch walk uses a reduced stride")
	Input.action_release("lower")
	Input.action_release("north")
	await _frames(8)
	_check(not hero.crouching, "crouch releases with clearance")
	world.travel_to(world.START)
	hero.pivot.rotation.y = 0.0
	await _frames(8)
	Input.action_press("north")
	await _frames(105)
	Input.action_release("north")
	_check(hero.is_on_floor() and hero.position.z < world.START.y - 6.0,
		"first stretch of the Buried Blade trail stays open from spawn")
	hero.position = Vector3(859.38, 26.7, 1904.3)
	hero.velocity = Vector3.ZERO
	await _frames(45)
	_check(hero.swimming and absf(hero.position.y - 25.66) < 0.24 and hero.visual.state == "tread", "lake surface swim uses local water elevation")
	_check(terrain.detailed.size() <= 9 and terrain.center == Vector2i(3, 7), "collision neighborhood follows fast relocation")
	hero.position = Vector3(2000, -0.15, 3500)
	hero.velocity = Vector3.ZERO
	await _frames(75)
	_check(hero.swimming and absf(hero.position.y + 1.34) < 0.24, "ocean surface swimming after leaving the lake")
	_check(terrain.detailed.size() <= 9 and terrain.center == Vector2i(8, 14), "collision area remains bounded across islands")
	world.travel_to(Vector2(1039, 1405))
	hero.pivot.rotation.y = PI
	_check_planting()
	await _frames(8)
	Input.action_press("north")
	await _frames(155)
	Input.action_release("north")
	_check(hero.position.z > 1416.0 and hero.is_on_floor(), "Fallen Monarch approach remains grounded and traversable")
	world.travel_to(Vector2(579.5, 1094))
	hero.pivot.rotation.y = 0.0
	await _frames(8)
	Input.action_press("north")
	await _frames(280)
	Input.action_release("north")
	_check(hero.position.z < 1075.0 and hero.is_on_floor(), "walk from Crystal Hollow entrance into the chamber")
	var space: PhysicsDirectSpaceState3D = hero.get_world_3d().direct_space_state
	var probe := PhysicsRayQueryParameters3D.create(hero.position + Vector3.UP * 1.8,
		hero.position + Vector3.UP * 8.0, hero.collision_mask, [hero.get_rid()])
	var ceiling := space.intersect_ray(probe)
	_check(not ceiling.is_empty() and ceiling.collider == world.sites.sites["D"].solids,
		"Crystal Hollow interior has an overhead collider")
	var journal = world.journal
	journal.map.visited = journal.places.duplicate()
	journal.map.visited.erase("Crystal Hollow")
	await _frames(30)
	_check(journal.map.visited.size() == terrain.landmarks.size() and journal.heading.text == "Atlas complete",
		"final discovery completes the atlas")
	world.travel_to(Vector2(2119.14, 2485.0))
	hero.pivot.rotation.y = 0.0
	await _frames(8)
	Input.action_press("north")
	await _frames(155)
	Input.action_release("north")
	_check(hero.position.z < 2476.0 and hero.is_on_floor(), "Tidegate's stone approach stays walkable through the gate")
	world.travel_to(Vector2(2771.48, 1812.5))
	await _frames(20)
	_check(hero.is_on_floor() and hero.position.z > 1818.0 and terrain.trail_at(hero.position.x, hero.position.z) > 0.5,
		"travel to the Buried Blade clears the embedded sword and lands on the trail")
	world.travel_to(Vector2(988.16, 529.3))
	hero.pivot.rotation.y = -1.195
	await _frames(20)
	Input.action_press("north")
	await _frames(190)
	Input.action_release("north")
	_check(hero.is_on_floor() and hero.position.x > 999.0, "walk through the Skyfall pass under the carved arch")
	# Drop through the center of each opening in the canopy onto its actual terrain collider.
	var summit := Vector3(1160.16, 651.08, 539.06)
	for offset: Vector3 in [Vector3.ZERO, Vector3(-54, -16, -65), Vector3(81, -38, -79),
			Vector3(21, -38, 87), Vector3(-82, -77, -6)]:
		var landing := summit + offset
		hero.position = landing + Vector3.UP * 3.0
		hero.velocity = Vector3.ZERO
		hero.reset_physics_interpolation()
		await _frames(55)
		_check(hero.is_on_floor() and hero.position.distance_to(landing) < 0.1,
			"Skyfall terrace at %s supports a landing" % landing)
	quit(1 if failures else 0)

func _check_planting() -> void:
	var foliage = world.foliage
	var previous := 0
	for level in 3:
		foliage.set_quality(level)
		foliage.populate()
		var patch = foliage.grass_cells[foliage.grass_center]
		var far_count := 0
		var close_count := 0
		for node in patch.get_children():
			if node is MultiMeshInstance3D:
				if node.multimesh.mesh == foliage.grass_mesh:
					far_count = node.multimesh.instance_count
				if node.multimesh.mesh == foliage.close_grass:
					close_count = node.multimesh.instance_count
		_check(far_count > previous and close_count == (0 if level == 0 else far_count),
			"grass density and matching near/far placements at preset %d" % level)
		previous = far_count
		var cell = foliage.tree_cells[foliage.tree_center]
		var detailed := 0
		var distant := 0
		var near_end := 0.0
		var far_begin := 0.0
		for node in cell.get_children():
			if node is MultiMeshInstance3D:
				if node.multimesh.mesh == foliage.far_tree:
					distant = node.multimesh.instance_count
					far_begin = node.visibility_range_begin
				elif node.multimesh.mesh in foliage.trees:
					detailed += node.multimesh.instance_count
					near_end = node.visibility_range_end
		_check(detailed > 0 and detailed == distant and near_end == far_begin and near_end > 0.0,
			"one distant crown per broadleaf and contiguous LOD ranges at preset %d" % level)
	foliage.set_quality(world.graphics)
	_check(foliage.grass_jobs.is_empty() and foliage.tree_jobs.is_empty() and foliage.grass_cells.is_empty()
		and foliage.tree_cells.is_empty(), "quality change drains worker jobs before replacing vegetation")

func _check_visibility(terrain: Terrain) -> void:
	var camera := Camera3D.new()
	world.add_child(camera)
	camera.position = world.hero.position + Vector3.UP * 2.0
	var plants = world.foliage
	for width: float in [plants.GRASS_TILE, plants.TREE_TILE]:
		var cell := Vector2i((Vector2(camera.position.x, camera.position.z) / width).floor())
		var front := cell + Vector2i(0, -3)
		var back := cell + Vector2i(0, 3)
		var queue: Array[Vector2i] = [back, front]
		camera.rotation.y = 0.0
		var first: Vector2i = plants._next_visible(queue, cell, width, camera.get_frustum())
		var hidden: Vector2i = plants._next_visible(queue, cell, width, camera.get_frustum())
		camera.rotation.y = PI
		var turned: Vector2i = plants._next_visible(queue, cell, width, camera.get_frustum())
		_check(first == front and hidden == Vector2i.MAX and turned == back,
			"camera reversal streams the previously hidden %d m cell" % width)
	camera.free()
	var occlusion := root.use_occlusion_culling
	for tile: MeshInstance3D in terrain.detailed.values():
		var proxy := tile.find_children("*", "OccluderInstance3D", false, false)
		occlusion = occlusion and proxy.size() == 1 and proxy[0].occluder.get_vertices().size() == tile.mesh.surface_get_array_len(0)
	_check(occlusion, "nearby terrain carries an occlusion surface independent of collision")
