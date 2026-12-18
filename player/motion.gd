extends Node3D

const Poses := preload("res://player/poses.gd")
const Glider := preload("res://player/glider.gd")
const CLIPS := {
	"idle": preload("res://assets/hero/Idle.fbx"),
	"walk": preload("res://assets/hero/Start Walking (1).fbx"),
	"run": preload("res://assets/hero/Running.fbx"),
	"sprint": preload("res://assets/hero/Fast Run.fbx"),
	"jump": preload("res://assets/hero/Jumping Up.fbx"),
	"fall": preload("res://assets/hero/Falling.fbx")
}
const STRIDE_SPEED := {"walk": 1.0, "run": 4.75, "sprint": 5.66}

var glider := Glider.new()
var animator: AnimationPlayer
var state := ""

func _ready() -> void:
	var body: Node3D = CLIPS.idle.instantiate()
	add_child(body)
	animator = body.get_node("AnimationPlayer")
	var library := AnimationLibrary.new()
	for action: String in CLIPS:
		var source: Node = CLIPS[action].instantiate()
		var player: AnimationPlayer = source.get_node("AnimationPlayer")
		var clip: Animation = player.get_animation("mixamo_com").duplicate()
		_prepare(clip, action)
		library.add_animation(action, clip)
		source.free()
	var skeleton: Skeleton3D = body.find_children("*", "Skeleton3D", true, false)[0]
	preload("res://player/mantle.gd").dress(body,skeleton)
	for action: String in Poses.DURATIONS:
		library.add_animation(action, Poses.clip(skeleton, library.get_animation("idle"), action))
	add_child(glider)
	animator.add_animation_library("motion", library)
	update_pose(0.0, 0.0, true)

func _prepare(clip: Animation, action: String) -> void:
	var start := 1.6 if action == "walk" else 0.0
	if action == "jump":
		start = 0.5
	var end := clip.length
	for track in clip.get_track_count():
		var hips := clip.track_get_type(track) == Animation.TYPE_POSITION_3D and str(clip.track_get_path(track)).ends_with(":mixamorig_Hips")
		for key in range(clip.track_get_key_count(track) - 1, -1, -1):
			var time := clip.track_get_key_time(track, key)
			if time < start - 0.0001:
				clip.track_remove_key(track, key)
			elif hips:
				var pos: Vector3 = clip.track_get_key_value(track, key)
				pos.z = 0.0
				if action == "jump":
					pos.y = 0.97
				clip.track_set_key_value(track, key, pos)
		if start > 0.0:
			for key in clip.track_get_key_count(track):
				clip.track_set_key_time(track, key, maxf(0.0, clip.track_get_key_time(track, key) - start))
	clip.length = end - start
	if action != "jump":
		clip.loop_mode = Animation.LOOP_LINEAR

func update_pose(speed: float, lift: float, grounded: bool, swimming := false, traversal := "") -> void:
	var next := "idle"
	glider.visible = traversal == "glide"
	if traversal != "":
		next = "sprint" if traversal == "wall_run" else traversal
	elif swimming:
		next = "swim" if speed > 0.1 else "tread"
	elif not grounded:
		next = "jump" if lift > 0.0 else "fall"
	elif speed > 5.1:
		next = "sprint"
	elif speed > 2.0:
		next = "run"
	elif speed > 0.1:
		next = "walk"
	animator.speed_scale = clampf(speed / STRIDE_SPEED[next], 0.65, 1.6) if next in STRIDE_SPEED else 1.0
	if next == "swim":
		animator.speed_scale = clampf(speed / 2.4, 0.85, 1.7)
	if next != state:
		var stride := next in STRIDE_SPEED and state in STRIDE_SPEED
		var phase := animator.current_animation_position / animator.current_animation_length if stride else 0.0
		state = next
		var blend := 0.045 if next == "land" else (0.16 if stride else 0.1)
		animator.play("motion/" + next, blend)
		if stride:
			animator.seek(phase * animator.current_animation_length)
