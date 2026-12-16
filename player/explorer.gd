extends CharacterBody3D

const WALK := 1.55
const RUN := 4.75
const SPRINT := 7.2
const Valley := preload("res://world/valley.gd")
const FLOAT_Y := -1.34
const GRAVITY := 21.0

@onready var visual := $Visual
@onready var controls := $Controls
@onready var pivot: Node3D = $Pivot
@onready var arm: SpringArm3D = $Pivot/Arm

var traversal := preload("res://player/traversal.gd").new()
var swimming := false
var burst := 0.0
var spawn := Vector3.ZERO
var grace := 0.0
var jump_buffer := 0.0

func _ready() -> void:
	arm.add_excluded_object(get_rid())
	controls.look.connect(orbit)
	controls.jump.connect(queue_jump)

func orbit(distance: Vector2) -> void:
	pivot.rotation.y -= distance.x * 0.004
	arm.rotation.x = clampf(arm.rotation.x - distance.y * 0.004, -1.12, 0.42)

func queue_jump() -> void:
	jump_buffer = 0.14

func _physics_process(delta: float) -> void:
	if global_position.y < -4:
		traversal.reset()
		global_position = spawn
		velocity = Vector3.ZERO
	# Hysteresis keeps contact with a gently sloping bank from toggling states.
	swimming = position.y < (-1.06 if swimming else -1.20)
	var stick: Vector2 = controls.direction()
	var direction := pivot.basis * Vector3(stick.x, 0, stick.y).normalized()
	var speed := RUN
	if controls.walking() or stick.length() < 0.55:
		speed = WALK
	elif controls.sprinting():
		speed = SPRINT
	if swimming:
		if jump_buffer > 0 and burst <= 0:
			burst = 0.85
		speed = 3.8 if controls.sprinting() else 2.4
		if burst > 0.51:
			speed = 5.6
		speed *= stick.length()
	var flat := Vector3(velocity.x, 0, velocity.z)
	flat = flat.move_toward(direction * speed, (30.0 if is_on_floor() else 12.0) * delta)
	velocity.x = flat.x
	velocity.z = flat.z
	if swimming:
		traversal.reset()
		grace = 0.0
		jump_buffer = 0.0
		velocity.y = clampf((FLOAT_Y - position.y) * 9.0, -2.0, 4.0)
	elif jump_buffer > 0 and (grace > 0 or is_on_floor()):
		velocity.y = 7.6
		grace = 0.0
		jump_buffer = 0.0
	else:
		grace = 0.1 if is_on_floor() else maxf(0.0, grace - delta)
		velocity.y -= GRAVITY * delta
	burst = maxf(0.0, burst - delta) if swimming else 0.0
	jump_buffer = maxf(0.0, jump_buffer - delta)
	var facing := direction
	if not swimming:
		traversal.steer(self, direction, -pivot.basis.z, controls.jump_held(), speed >= RUN, delta)
		facing = traversal.facing
		if traversal.action != "":
			grace = 0.0
			jump_buffer = 0.0
	if not facing.is_zero_approx():
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(facing.x, facing.z), 1.0 - exp(-18.0 * delta))
	var lean := 1.0 - exp(-12.0 * delta)
	visual.rotation.z = lerpf(visual.rotation.z, traversal.bank, lean)
	# Bring the runner's feet to the wall while keeping the capsule upright.
	var foot_offset := -traversal.facing.cross(Vector3.UP) * signf(traversal.bank) * 0.24
	var offset := foot_offset if traversal.action == "wall_run" else Vector3.ZERO
	visual.position = visual.position.lerp(offset, lean)
	move_and_slide()
	if is_on_floor() and traversal.action != "vault":
		traversal.reset()
	# Keep swimmers inside the terrain and the orbit camera above the waterline.
	var limit := Valley.EXTENT - 1.0
	position.x = clampf(position.x, -limit, limit)
	position.z = clampf(position.z, -limit, limit)
	var clearance := (pivot.global_position.y - 0.28) / arm.spring_length
	arm.rotation.x = minf(arm.rotation.x, asin(clampf(clearance, -1.0, 1.0)))
	visual.update_pose(Vector2(velocity.x, velocity.z).length(), velocity.y, is_on_floor(), swimming, traversal.action)
