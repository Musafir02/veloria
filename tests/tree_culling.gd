extends SceneTree

const Terrain := preload("res://world/archipelago/terrain.gd")
const Vegetation := preload("res://world/archipelago/vegetation.gd")

var failed := false
var plants := Vegetation.new()
var land := Terrain.new()
var camera := Camera3D.new()

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL ", label)
	else:
		print("PASS ", label)

func _draws() -> int:
	for frame in 12:
		await process_frame
	return root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)

func _run() -> void:
	root.use_occlusion_culling = true
	root.add_child(camera)
	root.add_child(land)
	root.add_child(plants)
	if not land.load_pack():
		quit(1)
		return
	plants.mobile = true
	plants.build(land, camera)
	var key := Vector2i(47, 32)
	var foot := Vector3(key.x * Vegetation.TREE_TILE + 30.0, 0, key.y * Vegetation.TREE_TILE + 30.0)
	var aim := foot + Vector3.UP * 5.0
	for level in 3:
		plants.set_quality(level)
		var patch := Vegetation.Patch.new(key)
		var tree := plants.trees[level]
		var size := Vector3(13, 10, 13)
		patch.put(tree, Vector3(30, 0, 30), size / tree.get_aabb().end.y, Color.WHITE, Basis.IDENTITY)
		patch.put(plants.far_tree, Vector3(30, 0, 30), size, Color.WHITE, Basis.IDENTITY)
		patch.measure_trees(plants.tree_mesh_bounds)
		plants._show_trees(patch)
		var label := " preset %d" % level
		var pair: Array = plants.tree_cells[key].find_children("*", "MultiMeshInstance3D", false, false)
		_check(pair.size() == 2 and pair[0].custom_aabb == pair[1].custom_aabb
			and pair[0].visibility_range_end == pair[1].visibility_range_begin, "continuous near and far tree bounds" + label)
		var initial: float = pair[0].lod_bias
		var distance_limit: float = pair[0].visibility_range_end
		plants.tree_detail.adapt(level, 1.0)
		var reduced: float = pair[0].lod_bias
		var fresh := MultiMeshInstance3D.new()
		plants.tree_detail.attach(fresh)
		_check(reduced < initial and is_equal_approx(fresh.lod_bias, reduced)
			and is_equal_approx(pair[1].lod_bias, reduced) and pair[0].visibility_range_end == distance_limit,
			"mobile pressure reduces detail on streamed and existing trees without reducing reach" + label)
		fresh.free()
		plants.tree_detail.adapt(level, 0.0)
		_check(is_equal_approx(pair[0].lod_bias, initial), "mobile detail recovers" + label)
		camera.position = aim + Vector3.BACK * 48.0
		camera.look_at(aim)
		if DisplayServer.get_name() == "headless":
			continue
		var near_draws := await _draws()
		var near_faces := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
		camera.rotate_y(PI)
		var behind := await _draws()
		camera.look_at(aim)
		var blocker := OccluderInstance3D.new()
		var wall := QuadOccluder3D.new()
		wall.size = Vector2(60, 60)
		blocker.occluder = wall
		root.add_child(blocker)
		blocker.position = aim + Vector3.BACK * 36.0
		var occluded := await _draws()
		blocker.queue_free()
		var restored := await _draws()
		camera.position = aim + Vector3.BACK * 120.0
		var far_draws := await _draws()
		_check(near_draws > 0 and behind == 0 and restored == near_draws, "front, behind, restored %d/%d/%d" % [near_draws, behind, restored] + label)
		_check(occluded == 0, "occluded draws %d" % occluded + label)
		var far_faces := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
		_check(far_faces > 0 and far_faces < near_faces, "triangles %d to %d" % [near_faces, far_faces] + label)
		_check(far_draws == 1, "distant tree draws %d" % far_draws + label)
	for level in 3:
		plants.set_quality(level)
		camera.position = Vector3(1035, land.surface_height_at(1035,1397) + 3, 1397)
		camera.rotation = Vector3.ZERO
		var center := Vector2i((Vector2(camera.position.x, camera.position.z) / Vegetation.TREE_TILE).floor())
		var front := center + Vector2i(0, -2)
		var rear := center + Vector2i(0, 2)
		var peak := 0
		for phase in 2:
			camera.rotation.y = phase * PI
			var target := front if phase == 0 else rear
			for frame in 160:
				var before := plants.tree_cells.size()
				plants.populate()
				peak = maxi(peak, plants.tree_cells.size() - before)
				await process_frame
				if plants.tree_cells.has(target) and plants.waiting:
					break
			_check(plants.tree_cells.has(target), "streamed facing cell after turn %d at preset %d" % [phase, level])
			if phase == 0:
				_check(not plants.tree_cells.has(rear), "rejected rear cell before turn at preset %d" % level)
		_check(peak == 1, "at most one new mobile tree cell per frame at preset %d" % level)
		var checked := 0
		var fits := true
		for cell: Node3D in plants.tree_cells.values():
			for node in cell.get_children():
				if node is not MultiMeshInstance3D:
					continue
				var model: MultiMesh = node.multimesh
				for i in model.instance_count:
					var actual := model.get_instance_transform(i) * model.mesh.get_aabb()
					fits = fits and model.custom_aabb.grow(0.001).encloses(actual)
					checked += 1
		_check(checked > 0 and fits, "bounds include all %d streamed trees and proxies at preset %d" % [checked, level])
	plants.set_quality(0)
	_check(plants.tree_cells.is_empty() and plants.tree_centers.is_empty() and plants.tree_jobs.is_empty(), "quality switch releases cached tree bounds and jobs")
	await _check_veteran()
	await _check_stone()
	quit(1 if failed else 0)

func _check_veteran() -> void:
	var sites := preload("res://world/archipelago/landmarks.gd").new()
	root.add_child(sites)
	sites.sanctuaries.veteran = preload("res://world/archipelago/oak.gd").new().build(3)
	sites.far_veteran = preload("res://world/archipelago/plant_meshes.gd").distant_tree(true)
	sites.tree_detail = plants.tree_detail
	var grove := preload("res://world/pieces.gd").new()
	sites.add_child(grove)
	grove.put(sites.sanctuaries.veteran, Vector3.ZERO, Vector3(19,18,20), Color.WHITE, Basis(Vector3.UP, 0.53))
	sites._tree_groups(grove)
	var pair := grove.find_children("*", "MultiMeshInstance3D", true, false)
	_check(pair.size() == 2, "mature oak has one distant replacement")
	if pair.size() != 2:
		return
	var model := pair[0] as MultiMeshInstance3D
	var proxy := pair[1] as MultiMeshInstance3D
	if model.multimesh.mesh == sites.far_veteran:
		model = pair[1]
		proxy = pair[0]
	var split := model.visibility_range_end
	_check(proxy.multimesh.mesh == sites.far_veteran and model.custom_aabb == proxy.custom_aabb and split == proxy.visibility_range_begin and split > 0.0, "mature oak shares culling bounds and switch distance")
	if DisplayServer.get_name() == "headless":
		return
	var focus := model.custom_aabb.get_center()
	camera.position = focus + Vector3.BACK * (split - 2.0)
	camera.look_at(focus)
	var near_draws := await _draws()
	var faces := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
	camera.position = focus + Vector3.BACK * split
	var boundary_draws := await _draws()
	var boundary := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
	camera.position = focus + Vector3.BACK * (split + 2.0)
	var far_draws := await _draws()
	var distant := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
	_check(boundary_draws > 0 and boundary in [faces, distant, faces + distant], "no gap at the mature oak switch distance, %d triangles" % boundary)
	_check(near_draws > 0 and far_draws == 1 and faces > distant and distant > 0, "mature oak draws %d to %d, triangles %d to %d" % [near_draws, far_draws, faces, distant])

	for offset in [0.01, -0.01, 0.01]:
		camera.position = focus + Vector3.BACK * (split + offset)
		await _draws()
		var visible := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
		_check(visible == (faces if offset < 0.0 else distant), "single tree at offset %.2f, %d triangles" % [offset, visible])
	sites.queue_free()

func _check_stone() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var stone := MeshInstance3D.new()
	stone.mesh = preload("res://world/archipelago/plant_meshes.gd").boulder()
	root.add_child(stone)
	var samples := []
	for distance: float in [3.0, 9.0, 97.0]:
		camera.position = Vector3.BACK * distance
		camera.look_at(Vector3.ZERO)
		await _draws()
		samples.append(root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
	_check(samples[0] > samples[1] and samples[1] > samples[2] and samples[2] > 0, "rock triangles at 3, 9 and 97 metres %s" % str(samples))
	stone.queue_free()
