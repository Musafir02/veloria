extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", label)
	else:
		print("PASS ", label)

func _frames(count: int) -> void:
	for i in count:
		await physics_frame

func _touch(target: Control, id: int, position: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = id
	event.pressed = pressed
	event.position = position
	target._input(event)

func _run() -> void:
	var scene := preload("res://world/meadow.tscn").instantiate()
	root.add_child(scene)
	var hero := scene.get_node("Explorer")
	var controls := hero.get_node("Controls")
	var model := hero.get_node("Visual")
	var arm := hero.get_node("Pivot/Arm")
	await _frames(15)
	_check(hero.is_on_floor() and model.state == "idle", "idle on terrain")
	Input.action_press("north")
	Input.action_press("walk")
	await _frames(12)
	_check(model.state == "walk" and hero.position.z < -0.1, "walk forward")
	Input.action_release("walk")
	await _frames(16)
	_check(model.state == "run", "run")
	Input.action_press("sprint")
	await _frames(60)
	_check(model.state == "sprint" and hero.position.z < -7, "sprint across animation loops")
	Input.action_release("north")
	Input.action_release("sprint")
	await _frames(20)
	_touch(controls, 1, controls.home + Vector2.RIGHT * 70, true)
	_touch(controls, 2, controls.size * 0.65, true)
	var drag := InputEventScreenDrag.new()
	drag.index = 2
	drag.relative = Vector2(100, 900)
	controls._input(drag)
	_touch(controls, 3, controls.leap, true)
	await _frames(10)
	_check(hero.position.y > 0.5 and model.state == "jump", "touch jump")
	_check(hero.velocity.x > 0 and arm.rotation.x < -1, "move and orbit simultaneously")
	for id in [1, 2, 3]:
		_touch(controls, id, Vector2.ZERO, false)
	_check(controls.direction().is_zero_approx(), "release joystick")
	await _frames(20)
	_check(model.state == "fall", "fall")
	await _frames(36)
	_check(hero.is_on_floor(), "land")
	hero.position = Vector3(2.8, 0.1, -14)
	hero.pivot.rotation.y = 0
	arm.rotation.x = 0
	await _frames(12)
	_check(arm.get_hit_length() < 2.0, "camera clears gate")
	hero.position = Vector3(0, -5, 0)
	await _frames(4)
	_check(hero.position.y > 0, "return from shoreline")
	quit(1 if failures else 0)
