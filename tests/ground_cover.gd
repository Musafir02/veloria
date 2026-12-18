extends SceneTree

const Terrain := preload("res://world/archipelago/terrain.gd")
const Vegetation := preload("res://world/archipelago/vegetation.gd")

var camera := Camera3D.new()
var land := Terrain.new()
var plants := Vegetation.new()
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if ok:
		print("PASS ", label)
	else:
		printerr("FAIL ", label)
		failures += 1

func _draws() -> int:
	for frame in 4:
		await process_frame
	return root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)

func _run() -> void:
	root.add_child(camera)
	root.add_child(land)
	root.add_child(plants)
	if not land.load_pack():
		quit(1)
		return
	plants.build(land, camera)
	var key := Vector2i(306, 208)
	var mid := (Vector2(key) + Vector2.ONE * 0.5) * Vegetation.GRASS_TILE
	var ground := Vector3(mid.x, land.surface_height_at(mid.x, mid.y), mid.y)
	camera.position = ground + Vector3(0, 3, 11)
	camera.look_at(ground)
	var front := camera.basis
	var bounds := plants._patch_bounds(key)
	var rendered := DisplayServer.get_name() != "headless"
	for level in 3:
		plants.set_quality(level)
		var patch := Vegetation.Patch.new(key)
		plants._grass(patch)
		var fits := true
		for mesh: Mesh in patch.groups:
			for item in patch.groups[mesh]:
				var box: AABB = item[0] * mesh.get_aabb()
				box.position += Vector3(key.x, 0, key.y) * Vegetation.GRASS_TILE
				fits = fits and bounds.encloses(box)
		_check(fits and patch.groups.has(plants.grass_mesh) and patch.groups.has(plants.flower_mesh)
			and patch.groups.has(plants.bush), "grass, flowers and bushes fit the patch bounds on preset %d" % level)
		plants._show_grass(patch)
		camera.basis = front
		var forward := plants._in_view(key, Vegetation.GRASS_TILE, plants._ground_frustum(camera))
		var visible := await _draws() if rendered else 0
		camera.basis = front.rotated(Vector3.UP, PI)
		_check(forward and not plants._in_view(key, Vegetation.GRASS_TILE, plants._ground_frustum(camera)),
			"camera reversal excludes the patch on preset %d" % level)
		if rendered:
			var away := await _draws()
			camera.basis = front
			var restored := await _draws()
			_check(visible > 0 and away == 0 and restored == visible,
				"preset %d visible / hidden / restored draws %d / %d / %d" % [level, visible, away, restored])
	for level in 3:
		plants.set_quality(level)
		var start: float = plants.grass_color.get_shader_parameter("sight")
		for layer in plants.layers:
			var tile := Vector2i((mid / layer.width).floor())
			var patch := Vegetation.Patch.new(tile)
			layer.prepare(patch)
			var duplicate := Vegetation.Patch.new(tile)
			layer.prepare(duplicate)
			var kinds := {}
			var valid := true
			for i in range(0, patch.cards.size(), 16):
				var p := Vector2(tile) * layer.width + Vector2(patch.cards[i + 3], patch.cards[i + 11])
				valid = valid and land.trail_at(p.x, p.y) < 0.24
				valid = valid and absf(land.surface_height_at(p.x, p.y) - patch.cards[i + 7]) < 0.065
				kinds[roundi(patch.cards[i + 15] * 3.0)] = true
			var id := "preset %d, layer %d m" % [level, layer.reach]
			_check(valid and kinds.size() == 4 and patch.cards == duplicate.cards, "stable grass, daisies, spires and shrubs off trails at " + id)
			_check(is_equal_approx(layer.mesh.material.get_shader_parameter("start"), start)
				and layer.reach > start and layer.radius * layer.width >= layer.reach, "overlapping distance ranges at " + id)
			layer.display(patch)
			var node: MultiMeshInstance3D = layer.cells[tile]
			var target := node.to_global(node.get_aabb().get_center())
			camera.position = target + Vector3(0, 5, layer.reach * 0.82)
			camera.look_at(target)
			if rendered:
				var shown := await _draws()
				camera.rotate_y(PI)
				var hidden := await _draws()
				_check(shown == 1 and hidden == 0, "one draw facing patch and zero behind at " + id)
			var budget := node.multimesh.instance_count
			layer.set_density(0.6)
			var reduced := node.multimesh.visible_instance_count
			layer.set_density(1.0)
			_check(reduced == ceili(budget * 0.6) and node.multimesh.visible_instance_count == budget, "mobile density reduces and restores at " + id)
			start = layer.reach
			layer.clear()
	camera.position = ground + Vector3(0, 3, 11)
	camera.look_at(ground)
	plants.populate()
	plants.set_quality(0)
	for layer in plants.layers:
		_check(layer.jobs.is_empty() and layer.cells.is_empty() and layer.queue.is_empty(), "quality switch drains distant layer")
	quit(1 if failures else 0)
