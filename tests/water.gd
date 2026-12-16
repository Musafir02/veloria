extends SceneTree

var scene := preload("res://world/meadow.tscn").instantiate()
var hero := scene.get_node("Explorer")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _frames(count: int) -> void:
	for frame in count:
		await physics_frame

func _check(ok: bool, label: String) -> void:
	if ok:
		print("PASS ", label)
	else:
		printerr("FAIL ", label, " at ", hero.position)
		failures += 1

func _run() -> void:
	root.add_child(scene)
	await _frames(12)
	var dock: Vector2 = scene.land.DOCK
	hero.position = Vector3(dock.x, 1.1, dock.y - 9)
	await _frames(20)
	_check(hero.is_on_floor() and not hero.swimming, "stand on dock")
	Input.action_press("north")
	await _frames(110)
	_check(hero.swimming and hero.visual.state == "swim", "enter Mirrorlake from dock")
	Input.action_release("north")
	await _frames(120)
	_check(hero.visual.state == "tread" and absf(hero.position.y + 1.34) < 0.03, "float at rest")
	hero.orbit(Vector2(0, -600))
	await _frames(8)
	_check(hero.get_node("Pivot/Arm/Camera").global_position.y > 0.1, "camera above water")
	Input.action_press("west")
	await _frames(30)
	var speed: float = hero.velocity.length()
	var tap := InputEventScreenTouch.new()
	tap.position = hero.controls.leap
	tap.pressed = true
	hero.controls._input(tap)
	await _frames(14)
	_check(hero.velocity.length() > speed + 1.0, "touch swim boost")
	tap.pressed = false
	hero.controls._input(tap)
	Input.action_release("west")
	await _frames(20)
	hero.position = Vector3(-14, -1.34, -80)
	Input.action_press("east")
	Input.action_press("sprint")
	await _frames(460)
	_check(hero.position.x > 10 and hero.swimming, "swim beneath the bridge")
	Input.action_release("east")
	Input.action_press("south")
	await _frames(210)
	_check(hero.is_on_floor() and not hero.swimming and hero.position.y > 0, "walk out on riverbank")
	Input.action_release("south")
	Input.action_release("sprint")
	hero.position = Vector3(-58, -1.34, -84)
	hero.velocity = Vector3.ZERO
	Input.action_press("north")
	await _frames(660)
	_check(hero.position.z < -108 and hero.swimming, "reach waterfall pool")
	Input.action_release("north")
	quit(1 if failures else 0)
