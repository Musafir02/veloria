extends SceneTree

const Atlas := preload("res://world/atlas.gd")
var scene := preload("res://world/meadow.tscn").instantiate()
var hero := scene.get_node("Explorer")
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if ok:
		print("PASS ", label)
	else:
		failures += 1
		printerr("FAIL ", label, " at ", hero.position)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _run() -> void:
	root.add_child(scene)
	await _frames(22)
	var journal: Control = scene.journal
	_check(journal.places.size() == 121, "individual discoveries")
	_check(journal.map.visited.values().has(Vector2.ZERO), "spawn lookout unlocked")
	_check(journal.map.revealed.size() > 0, "map fog clears around player")
	hero.queue_jump()
	await _frames(23)
	hero.queue_jump()
	await _frames(4)
	_check(hero.velocity.y > 5 and not hero.extra_jump, "second jump")
	await _frames(17)
	hero.queue_jump()
	await _frames(3)
	_check(hero.velocity.y < 1, "third jump blocked")
	await _frames(60)
	Input.action_press("north")
	await _frames(24)
	Input.action_press("lower")
	await _frames(5)
	_check(hero.slide > 0 and hero.visual.state == "slide", "slide on the trail")
	Input.action_release("lower")
	Input.action_release("north")
	await _frames(52)
	hero.position = Vector3(-58, -1.34, -84)
	hero.velocity = Vector3.ZERO
	Input.action_press("lower")
	await _frames(90)
	_check(hero.diving and hero.position.y < -4 and hero.visual.state == "dive", "dive below surface")
	Input.action_release("lower")
	await _frames(150)
	_check(hero.swimming and absf(hero.position.y + 1.34) < 0.035, "resurface")
	hero.position = scene.sites.floor_at(Atlas.SUMMIT) + Vector3.UP * 0.18
	hero.velocity = Vector3.ZERO
	await _frames(35)
	_check(hero.is_on_floor() and hero.position.y > 120, "stand on Frostcrown")
	_check(scene.get_node("Groves").chunks.size() <= 100, "bounded grove streaming")
	_check(journal.map.visited.values().has(Atlas.SUMMIT), "summit lookout unlocked")
	journal._toggle()
	_check(paused and journal.panel.visible and journal.map.texture != null, "open atlas")
	journal._travel(Vector2.ZERO)
	await _frames(30)
	_check(not paused and hero.position.distance_to(hero.spawn) < 0.4, "travel to discovered lookout")
	journal._photo()
	_check(paused and journal.camera.current and not hero.controls.visible, "photo camera")
	journal._photo()
	_check(not paused and hero.get_node("Pivot/Arm/Camera").current, "resume player camera")
	hero.position = scene.sites.benches[0] + Vector3.FORWARD
	await _frames(30)
	journal._sit()
	await _frames(5)
	_check(hero.seated and hero.visual.state == "sit", "rest at bench")
	var hour: float = scene.climate.hour
	journal._time()
	_check(absf(scene.climate.hour - hour) > 2.9, "advance time")
	journal._sit()
	scene.climate.hour = 1.6
	await _frames(18)
	_check(scene.climate.daylight < 0.1 and scene.climate.rain > 0.9, "night storm")
	for i in 8:
		hero.position = scene.sites.interiors[i] + Vector3.UP * 0.14
		hero.velocity = Vector3.ZERO
		await _frames(20)
		_check(scene.climate.sheltered and (hero.is_on_floor() or hero.swimming), "covered chamber %d" % i)
	hero.position = scene.sites.floor_at(Atlas.CAVES[4] + Vector2(0, 3)) + Vector3.UP * 0.1
	hero.velocity = Vector3.ZERO
	hero.pivot.rotation.y = 0
	Input.action_press("north")
	await _frames(364)
	Input.action_release("north")
	_check(hero.position.z < 118 and scene.climate.sheltered, "enter buried street through library")
	hero.position = Vector3(49, 31.2, -167.1)
	hero.velocity = Vector3.ZERO
	await _frames(18)
	Input.action_press("south")
	Input.action_press("leap")
	hero.queue_jump()
	await _frames(550)
	Input.action_release("leap")
	Input.action_release("south")
	_check(hero.position.y > 58, "climb the tallest watchtower")
	var reached := 0
	for point: Vector2 in Atlas.VIEWS:
		hero.position = scene.sites.floor_at(point) + Vector3.UP * 0.12
		hero.velocity = Vector3.ZERO
		await _frames(18)
		if hero.is_on_floor() and hero.position.distance_to(scene.sites.floor_at(point)) < 0.4:
			reached += 1
		else:
			printerr("Unsafe viewpoint ", point)
	_check(reached == Atlas.VIEWS.size(), "24 safe travel landings")
	_check(scene.land.bodies.size() <= 25, "bounded terrain collisions")
	quit(1 if failures else 0)
