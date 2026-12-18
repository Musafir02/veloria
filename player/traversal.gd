extends RefCounted

const MAX_VAULT := 1.38
const GLIDE_SPEED := 8.8
const SINK_SPEED := 1.85
const CLIMB_SPEED := 3.25
const RUN_SPEED := 7.8

var action := ""
var facing := Vector3.ZERO
var bank := 0.0
var crest := Vector3.ZERO
var landing := Vector3.ZERO
var crossing := false
var vault_time := 0.0
var run_lift := 0.0

func reset() -> void:
	action = ""
	bank = 0.0

# Probes choose a velocity. The explorer's normal physics step resolves every move.
func steer(body: CharacterBody3D, direction: Vector3, forward: Vector3, held: bool, running: bool, delta: float, water_level: float, gust: bool, allow_glide: bool) -> void:
	if action == "vault":
		if _vault_step(body, delta):
			return
	var was_running := action == "wall_run"
	reset()
	facing = direction
	if body.is_on_floor():
		if running and body.velocity.y <= 0 and not direction.is_zero_approx():
			var obstacle := _wall(body, direction, 0.32, 0.76)
			if not obstacle.is_empty() and _start_vault(body, obstacle, direction):
				_vault_step(body, delta)
		return
	if not held:
		return
	if not direction.is_zero_approx():
		var wall := _wall(body, direction, 0.28, 0.62)
		if not wall.is_empty() and direction.dot(wall.normal) < -0.62:
			var inward := -Vector3(wall.normal.x, 0, wall.normal.z).normalized()
			if _start_vault(body, wall, inward):
				_vault_step(body, delta)
			else:
				facing = inward
				action = "climb"
				body.velocity = inward * 2.6 + Vector3.UP * CLIMB_SPEED
			return
		var right := direction.cross(Vector3.UP)
		for side: int in [-1, 1]:
			var flank := _wall(body, right * side, 1.0, 0.68)
			if flank.is_empty() or absf(direction.dot(flank.normal)) > 0.62:
				continue
			var normal := Vector3(flank.normal.x, 0, flank.normal.z).normalized()
			facing = direction.slide(normal).normalized()
			action = "wall_run"
			bank = -side * 0.49
			run_lift = maxf(-2.0, run_lift - 4.2 * delta) if was_running else 2.4
			body.velocity = facing * RUN_SPEED - normal * 2.2 + Vector3.UP * run_lift
			return
	if not allow_glide or (body.velocity.y > 0 and not gust) or body.position.y < water_level + 0.15:
		return
	var clearance := clampf(-body.velocity.y * 0.14, 0.55, 1.25)
	if not _ray(body, body.position + Vector3.UP * 0.12, Vector3.DOWN * clearance).is_empty():
		return
	action = "glide"
	var flat := Vector3(body.velocity.x, 0, body.velocity.z)
	var aim := direction if not direction.is_zero_approx() else forward
	var target := flat.move_toward(aim * GLIDE_SPEED, 17.0 * delta)
	facing = target.normalized()
	bank = clampf(facing.cross(aim).y, -0.42, 0.42)
	body.velocity = target + Vector3.UP * maxf(body.velocity.y, -SINK_SPEED)

func _ray(body: CharacterBody3D, origin: Vector3, offset: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(origin, origin + offset, body.collision_mask, [body.get_rid()])
	return body.get_world_3d().direct_space_state.intersect_ray(query)

func _wall(body: CharacterBody3D, direction: Vector3, height: float, reach: float) -> Dictionary:
	var hit := _ray(body, body.position + Vector3.UP * height, direction * reach)
	if hit.is_empty() or absf(hit.normal.y) > 0.63:
		return {}
	return hit

func _start_vault(body: CharacterBody3D, wall: Dictionary, direction: Vector3) -> bool:
	var edge: Vector3 = wall.position + direction * 0.10
	edge.y = body.position.y + MAX_VAULT + 0.08
	var top := _ray(body, edge, Vector3.DOWN * MAX_VAULT)
	if top.is_empty() or top.normal.y < 0.72:
		return false
	var rise: float = top.position.y - body.position.y
	if rise < 0.22 or rise > MAX_VAULT:
		return false
	# Check the entire capsule on both legs, including headroom under bridges.
	var up := Vector3.UP * (rise + 0.12)
	var across := direction * ((edge - body.position).dot(direction) + 0.68)
	if body.test_move(body.global_transform, up):
		return false
	if body.test_move(body.global_transform.translated(up), across):
		return false
	crest = body.position + up
	landing = crest + across
	crossing = false
	vault_time = 0.65
	action = "vault"
	facing = direction
	return true

func _vault_step(body: CharacterBody3D, delta: float) -> bool:
	vault_time -= delta
	if vault_time <= 0 or body.is_on_ceiling() or (crossing and body.is_on_wall()):
		return false
	if body.position.y >= crest.y - 0.01:
		crossing = true
	var remaining := (landing if crossing else crest) - body.position
	if remaining.length() <= 0.012:
		body.velocity = facing * 4.75
		return false
	body.velocity = remaining.limit_length(6.0 * delta) / delta
	return true
