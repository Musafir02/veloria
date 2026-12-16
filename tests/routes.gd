extends SceneTree

const ACTIONS := ["east", "west", "north", "south"]

var scene := preload("res://world/meadow.tscn").instantiate()
var hero := scene.get_node("Explorer")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.add_child(scene)
	for i in 10:
		await physics_frame
	Input.action_press("sprint")
	for i in range(2, 155, 2):
		var target := Vector2(scene.land.trail(-i), -i)
		if not await _reach(target):
			quit(1)
			return
	print("PASS spawn to fort via bridge")
	for x in [scene.land.WEST_FORD, scene.land.EAST_FORD]:
		var z: float = scene.land.river(x)
		hero.position = Vector3(x, scene.land.height_at(x, z + 17) + 0.12, z + 17)
		hero.velocity = Vector3.ZERO
		if not await _reach(Vector2(x, z - 17)):
			quit(1)
			return
		print("PASS shallow crossing at ", x)
	hero.position = Vector3(0, scene.land.height_at(0, 173) + 0.1, 173)
	hero.velocity = Vector3.ZERO
	for i in range(1, 361):
		var point := Vector2.from_angle(deg_to_rad(90 - i)) * 165
		point.x /= 0.93
		point.y += 8 + scene.land.ring_offset(point.x, point.y + 8)
		if not await _reach(point):
			quit(1)
			return
	print("PASS outer trail circuit")
	hero.position = Vector3(0, scene.land.height_at(0, -40) + 0.1, -40)
	hero.velocity = Vector3.ZERO
	for target in [Vector2(-10, -43.6), Vector2(-46, -43), Vector2(-46, -60)]:
		if not await _reach(target):
			quit(1)
			return
	print("PASS windmill fork to Mirrorlake dock")
	var approach := Vector2(scene.land.snow_trail(-214),-214)
	hero.position = Vector3(approach.x,scene.land.height_at(approach.x,approach.y)+0.1,approach.y)
	hero.velocity = Vector3.ZERO
	for i in range(216,320,2):
		if not await _reach(Vector2(scene.land.snow_trail(-i),-i)):
			quit(1)
			return
	print("PASS Frostcrown path to summit")
	quit(0)

func _reach(point: Vector2) -> bool:
	var remaining := 420
	var best := INF
	var stalled := 0
	while remaining > 0:
		var delta := point - Vector2(hero.position.x, hero.position.z)
		if delta.length() < 0.6:
			return true
		if delta.length() < best - 0.05:
			best = delta.length()
			stalled = 0
		if stalled > 40:
			break
		var direction := delta.normalized()
		var levels := [direction.x, -direction.x, -direction.y, direction.y]
		for i in 4:
			if levels[i] > 0:
				Input.action_press(ACTIONS[i], levels[i])
			else:
				Input.action_release(ACTIONS[i])
		await physics_frame
		remaining -= 1
		stalled += 1
	printerr("FAIL route to ", point, " at ", hero.position)
	return false
