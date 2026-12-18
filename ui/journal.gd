extends Control

const Atlas := preload("res://world/atlas.gd")
const SAVE := "user://atlas.cfg"
const INK := Color("102432ec")
const PAPER := Color("fff1d0")
var scene: Node3D
var hero: CharacterBody3D
var map := preload("res://ui/atlas_map.gd").new()
var panel := PanelContainer.new()
var entries := VBoxContainer.new()
var message := Label.new()
var heading := Label.new()
var button := Button.new()
var rest := Button.new()
var clock := Button.new()
var photo := Button.new()
var camera := Camera3D.new()
var places := {}
var map_interior_points: Array[Vector2] = []
var nearby := -1
var region := -1
var elapsed := 0.0
var notice := 0.0
var dirty := false
var photo_mode := false
var save_delay := 0.0
var save_path := SAVE


func build(world: Node3D) -> void:
	scene = world
	hero = world.get_node("Explorer")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_create_places()
	map.custom_minimum_size = Vector2(440, 440)
	var config := ConfigFile.new()
	if DisplayServer.get_name() != "headless" and config.load(save_path) == OK:
		for id: String in config.get_value("atlas", "names", []):
			if places.has(id):
				map.visited[id] = places[id]
		for cell: Vector2i in config.get_value("atlas", "cells", []):
			if cell.x >= 0 and cell.y >= 0 and cell.x < map.side and cell.y < map.side:
				map.revealed[cell] = true
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	scene.add_child(camera)
	camera.current = false
	var bar := HBoxContainer.new()
	add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	bar.position += Vector2(-26, 18)
	bar.add_theme_constant_override("separation", 12)
	_action(bar, clock, "Wait  ·  T", _time)
	_action(bar, rest, "Sit  ·  E", _sit)
	_action(bar, photo, "Photo  ·  P", _photo)
	_action(bar, button, "Atlas  ·  M", _toggle)
	add_child(message)
	message.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	message.grow_horizontal = Control.GROW_DIRECTION_BOTH
	message.position.y = 95
	message.add_theme_font_size_override("font_size", 24)
	message.add_theme_color_override("font_color", PAPER)
	message.add_theme_constant_override("outline_size", 7)
	message.add_theme_color_override("font_outline_color", INK)
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.add_theme_stylebox_override("panel", _style(INK, 26))
	var row := HBoxContainer.new()
	panel.add_child(row)
	row.add_theme_constant_override("separation", 30)
	row.add_child(map)
	var list := VBoxContainer.new()
	row.add_child(list)
	heading.text = "Field journal"
	heading.add_theme_font_size_override("font_size", 28)
	list.add_child(heading)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(445, 384)
	list.add_child(scroll)
	scroll.add_child(entries)
	panel.hide()
	rest.hide()
	clock.hide()


func _style(color: Color, margin: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(12)
	style.set_content_margin_all(margin)
	return style


func _action(parent: Control, control: Button, title: String, callback: Callable) -> void:
	parent.add_child(control)
	control.text = title
	control.focus_mode = Control.FOCUS_NONE
	control.add_theme_font_size_override("font_size", 19)
	control.add_theme_color_override("font_color", PAPER)
	control.add_theme_stylebox_override("normal", _style(INK, 14))
	control.add_theme_stylebox_override("hover", _style(Color("24505b"), 14))
	control.pressed.connect(callback)


func _create_places() -> void:
	places = Atlas.LANDMARKS.duplicate()
	var groups := {
		"Cave": Atlas.CAVES,
		"Temple": Atlas.TEMPLES,
		"Lookout": Atlas.VIEWS,
		"Falls": Atlas.FALLS,
		"House": Atlas.HOUSES,
		"Island": Atlas.ISLANDS
	}
	for kind: String in groups:
		var points: Array = groups[kind]
		for i in points.size():
			var p: Vector2 = points[i]
			places["%s · %s %02d" % [Atlas.REGIONS[Atlas.region(p)], kind, i + 1]] = p
	for i in 8:
		var p: Vector3 = scene.sites.interiors[i]
		map_interior_points.append(Vector2(p.x, p.z))
		places[["Root Hall", "Watch Passage", "The Hollow", "Behind the Veil", "Buried Library", "Breath of Stone", "Ice Vault", "Tide Chamber"][i]] = Vector2(
			p.x, p.z
		)


func _save() -> void:
	if not dirty or DisplayServer.get_name() == "headless":
		return
	var config := ConfigFile.new()
	config.set_value("atlas", "names", map.visited.keys())
	config.set_value("atlas", "cells", map.revealed.keys())
	dirty = config.save(save_path) != OK
	save_delay = 4.0


func _exit_tree() -> void:
	_save()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_save()


func _say(line: String) -> void:
	message.text = line
	notice = 4


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	elapsed += delta
	save_delay -= delta
	notice -= delta
	message.visible = notice > 0
	if elapsed < 0.25:
		return
	elapsed = 0
	var p := Vector2(hero.position.x, hero.position.z)
	if region != Atlas.region(p):
		region = Atlas.region(p)
		_say(Atlas.REGIONS[region])
	dirty = map.reveal(p) or dirty
	var room := (p - Atlas.VAULT).abs()
	var inside: bool = room.x < 14 and room.y < 10 and hero.position.y < scene.sites.floor_at(Atlas.VAULT).y + 9.0
	for i in Atlas.CAVES.size():
		var local: Vector2 = p - Atlas.CAVES[i]
		var depth := 17 if i < 8 else 9
		if (
			absf(local.x) < 3.4
			and local.y < 0
			and local.y > -depth
			and hero.position.y < scene.sites.floor_at(Atlas.CAVES[i]).y + 4.6
		):
			inside = true
	scene.climate.sheltered = inside
	for id: String in places:
		var point: Vector2 = places[id]
		if map.visited.has(id) or p.distance_squared_to(point) > 40:
			continue
		var underground := point in map_interior_points
		if underground and not inside:
			continue
		if not underground and absf(hero.position.y - scene.land.height_at(point.x, point.y)) > 12:
			continue
		map.visited[id] = point
		_say(id)
		if point in Atlas.TEMPLES:
			_say(Atlas.STORIES[region])
		dirty = true
	if save_delay <= 0:
		_save()
	nearby = -1
	for i in scene.sites.benches.size():
		if hero.position.distance_to(scene.sites.benches[i]) < 2.25:
			nearby = i
	rest.visible = nearby >= 0
	clock.visible = nearby >= 0


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_M:
				_toggle()
			KEY_P:
				_photo()
			KEY_E:
				_sit()
			KEY_T:
				_time()
			KEY_ESCAPE:
				if photo_mode:
					_photo()
				elif panel.visible:
					_toggle()
	if photo_mode:
		if (
			event is InputEventScreenDrag
			or (event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT)
		):
			camera.rotation.y -= event.relative.x * 0.004
			camera.rotation.x = clampf(camera.rotation.x - event.relative.y * 0.004, -1.45, 1.45)
		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				camera.fov = maxf(25, camera.fov - 4)
			if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				camera.fov = minf(90, camera.fov + 4)


func _pause(active: bool) -> void:
	hero.controls.clear_input()
	hero.controls.visible = not active
	scene.get_node("HUD/FPS").visible = not active
	message.visible = false
	get_tree().paused = active
	rest.visible = not active and nearby >= 0
	clock.visible = rest.visible


func _photo() -> void:
	if panel.visible:
		return
	photo_mode = not photo_mode
	_pause(photo_mode)
	if photo_mode:
		var source: Camera3D = hero.get_node("Pivot/Arm/Camera")
		camera.global_transform = source.global_transform
		camera.fov = source.fov
		camera.current = true
		photo.text = "Back  ·  P"
		button.text = "Save photo"
	else:
		hero.get_node("Pivot/Arm/Camera").current = true
		photo.text = "Photo  ·  P"
		button.text = "Atlas  ·  M"


func _toggle() -> void:
	if photo_mode:
		hide()
		await RenderingServer.frame_post_draw
		var path := "user://Veloria-%d.png" % int(Time.get_unix_time_from_system() * 1000)
		var saved := get_viewport().get_texture().get_image().save_png(path)
		show()
		_photo()
		_say("Saved in " + path if saved == OK else "Photo could not be saved")
		return
	panel.visible = not panel.visible
	_pause(panel.visible)
	photo.visible = not panel.visible
	button.text = "Close  ·  M" if panel.visible else "Atlas  ·  M"
	if not panel.visible:
		return
	map.plot(scene.land)
	for child in entries.get_children():
		child.queue_free()
	for id: String in map.visited:
		var point: Vector2 = map.visited[id]
		if _is_travel_point(point):
			_action(entries, Button.new(), "Travel  ·  " + id, _travel.bind(point))
		else:
			var label := Label.new()
			label.text = id
			if point in Atlas.TEMPLES:
				label.text += "\n" + Atlas.STORIES[Atlas.region(point)]
				label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				label.custom_minimum_size.x = 395
			entries.add_child(label)


func _is_travel_point(point: Vector2) -> bool:
	return point in Atlas.VIEWS


func _travel(p: Vector2) -> void:
	if p not in Atlas.VIEWS or p not in map.visited.values():
		return
	hero.seated = false
	rest.text = "Sit  ·  E"
	hero.traversal.reset()
	hero.velocity = Vector3.ZERO
	hero.slide = 0
	hero.jump_buffer = 0
	hero.look_delta = Vector2.ZERO
	hero.position = scene.sites.floor_at(p) + Vector3.UP * 0.18
	if p == Atlas.SUMMIT:
		hero.pivot.rotation.y = PI
	else:
		hero.pivot.rotation.y = 0.0
	hero.arm.rotation.x = -0.17
	hero.reset_physics_interpolation()
	_toggle()


func _sit() -> void:
	if nearby < 0 or get_tree().paused:
		return
	hero.seated = not hero.seated
	hero.position = scene.sites.benches[nearby] + Vector3(0, 0.02, 0 if hero.seated else -0.94)
	hero.visual.rotation.y = PI
	rest.text = "Stand  ·  E" if hero.seated else "Sit  ·  E"


func _time() -> void:
	if nearby >= 0 and not get_tree().paused:
		scene.climate.hour = fposmod(scene.climate.hour + 3.0, 24)
		_say("%02d:00" % int(scene.climate.hour))
