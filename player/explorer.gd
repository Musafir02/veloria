extends CharacterBody3D

const WALK := 1.55
const RUN := 4.75
const SPRINT := 7.2
const GRAVITY := 21.0

@onready var visual := $Visual
@onready var controls := $Controls
@onready var pivot: Node3D = $Pivot
@onready var arm: SpringArm3D = $Pivot/Arm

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
	var stick: Vector2 = controls.direction()
	var direction := pivot.basis * Vector3(stick.x, 0, stick.y).normalized()
	var speed := RUN
	if controls.walking() or stick.length() < 0.55:
		speed = WALK
	elif controls.sprinting():
		speed = SPRINT
	var flat := Vector3(velocity.x, 0, velocity.z)
	flat = flat.move_toward(direction * speed, (30.0 if is_on_floor() else 12.0) * delta)
	velocity.x = flat.x
	velocity.z = flat.z
	if not direction.is_zero_approx():
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(direction.x, direction.z), 1.0 - exp(-18.0 * delta))
	grace = 0.1 if is_on_floor() else maxf(0.0, grace - delta)
	if jump_buffer > 0 and grace > 0:
		velocity.y = 7.6
		grace = 0.0
		jump_buffer = 0.0
	else:
		velocity.y -= GRAVITY * delta
	jump_buffer = maxf(0.0, jump_buffer - delta)
	move_and_slide()
	visual.update_pose(Vector2(velocity.x, velocity.z).length(), velocity.y, is_on_floor())
	if global_position.y < -0.46:
		global_position = spawn
		velocity = Vector3.ZERO
