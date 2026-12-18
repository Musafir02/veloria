extends "res://ui/journal.gd"

const Terrain := preload("res://world/archipelago/terrain.gd")

func build(world: Node3D) -> void:
	save_path = "user://archipelago_atlas.cfg"
	map.configure(Vector2.ZERO, 4000.0, 25.0, true)
	super.build(world)
	_update_heading()
	camera.far = 3700.0
	var quality := OptionButton.new()
	for label in ["Low", "Medium", "High"]:
		quality.add_item(label)
	quality.selected = world.graphics
	quality.tooltip_text = "Graphics quality"
	quality.focus_mode = Control.FOCUS_NONE
	quality.item_selected.connect(world.select_graphics)
	button.get_parent().add_child(quality)
	button.get_parent().move_child(quality, 0)

func _create_places() -> void:
	for item: Dictionary in scene.land.landmarks:
		places[item.name] = Vector2(item.x_m, item.z_m)

func _process(delta: float) -> void:
	if get_tree().paused:
		return
	elapsed += delta
	notice -= delta
	save_delay -= delta
	message.visible = notice > 0
	if elapsed < 0.25:
		return
	elapsed = 0
	var p := Vector2(hero.position.x, hero.position.z)
	dirty = map.reveal(p) or dirty
	for id: String in places:
		var point: Vector2 = places[id]
		if map.visited.has(id) or p.distance_squared_to(point) > 23.0 * 23.0:
			continue
		map.visited[id] = point
		_update_heading()
		_say("Atlas complete — all %d landmarks charted" % places.size() if map.visited.size() == places.size() else id)
		dirty = true
	if save_delay <= 0:
		_save()

func _update_heading() -> void:
	heading.text = "Atlas complete" if map.visited.size() == places.size() else "%d / %d landmarks charted" % [map.visited.size(), places.size()]

func _is_travel_point(point: Vector2) -> bool:
	# Keep fast travel on land. The temple remains a swimming destination.
	return scene.land.height_at(point.x, point.y) > scene.water.surface_at(point) + 0.6

func _travel(point: Vector2) -> void:
	if point not in map.visited.values() or not _is_travel_point(point):
		return
	scene.travel_to(point)
	_toggle()
