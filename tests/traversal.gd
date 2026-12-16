extends SceneTree

var scene := preload("res://world/meadow.tscn").instantiate()
var hero := scene.get_node("Explorer")
var failures := 0
var seen := {}

func _initialize() -> void:
	_run.call_deferred()

func _frames(count: int) -> void:
	for frame in count:
		await physics_frame
		seen[hero.traversal.action] = true

func _check(ok: bool, label: String) -> void:
	if ok:
		print("PASS ", label)
	else:
		failures += 1
		printerr("FAIL ", label, " at ", hero.position, " ", hero.traversal.action)

func _jump(pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 2
	event.position = hero.controls.leap
	event.pressed = pressed
	hero.controls._input(event)

func _run() -> void:
	root.add_child(scene)
	await _frames(15)
	Input.action_press("east")
	await _frames(95)
	_check(seen.has("vault") and hero.position.x > 5, "auto-vault the ridge fence")
	seen.clear()
	await _frames(145)
	_check(seen.has("vault") and hero.position.x > 11, "clear the stone hurdle")
	_check(hero.is_on_floor() and hero.position.x < 15, "stop at tall stone wall")
	_jump(true)
	await _frames(38)
	_check(hero.traversal.action == "climb" and hero.position.y > 23.5, "climb with touch held")
	_jump(false)
	await _frames(12)
	_check(hero.velocity.y < 0 and hero.traversal.action == "", "release wall")
	await _frames(48)
	_jump(true)
	await _frames(138)
	_check(hero.position.x > 15.5 and hero.position.y > 27.9, "mantle onto parapet")
	_jump(false)
	Input.action_release("east")
	await _frames(30)
	_check(hero.is_on_floor() and hero.position.y > 27.9, "stand on parapet")
	hero.position = Vector3(14.7, 22.3, 0)
	hero.velocity = Vector3.ZERO
	await _frames(18)
	Input.action_press("north")
	_jump(true)
	await _frames(62)
	_check(hero.traversal.action == "wall_run" and hero.position.z < -7, "run along west face")
	await _frames(66)
	_check(hero.traversal.action == "glide" and hero.visual.glider.visible, "glide off wall end")
	var height: float = hero.position.y
	await _frames(60)
	_check(hero.position.y < height and hero.position.y > height - 2.1, "controlled descent")
	Input.action_release("north")
	Input.action_press("west")
	await _frames(48)
	_check(hero.velocity.x < -5, "steer wings")
	Input.action_release("west")
	_jump(false)
	await _frames(15)
	_check(not hero.visual.glider.visible and hero.velocity.y < -4, "fold wings on release")
	await _frames(100)
	_check(hero.is_on_floor(), "land after flight")
	hero.position = Vector3(19.35, 21.9, 0)
	hero.velocity = Vector3.ZERO
	await _frames(24)
	Input.action_press("north")
	_jump(true)
	await _frames(38)
	_check(hero.traversal.action == "wall_run" and hero.visual.rotation.z > 0.35, "run along east face")
	Input.action_release("north")
	_jump(false)
	await _frames(8)
	_check(hero.traversal.action == "", "release wall run")
	hero.position = Vector3(-58, 3, -85)
	hero.velocity = Vector3.ZERO
	Input.action_press("leap")
	await _frames(22)
	_check(hero.traversal.action == "glide", "keyboard glide")
	await _frames(135)
	_check(hero.swimming and not hero.visual.glider.visible, "water landing goes to swim")
	Input.action_release("leap")
	quit(1 if failures else 0)
