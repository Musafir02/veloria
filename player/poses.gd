extends RefCounted

# Build movement clips from the same bind pose and track paths as the FBX actions.
const DURATIONS := {"slide": 0.68, "sit": 3.0, "dive": 1.2, "swim": 1.24, "tread": 2.1, "climb": 0.92, "glide": 2.4, "vault": 0.5, "land": 0.19, "crouch": 1.6, "crouch_walk": 0.72}

static func clip(rig: Skeleton3D, idle: Animation, action: String) -> Animation:
	var result := Animation.new()
	result.length = DURATIONS[action]
	result.loop_mode = Animation.LOOP_NONE if action in ["vault", "land"] else Animation.LOOP_LINEAR
	for i in idle.get_track_count():
		var path := idle.track_get_path(i)
		var bone := rig.find_bone(path.get_subname(0))
		if bone < 0:
			continue
		var kind := idle.track_get_type(i)
		var joint := rig.get_bone_name(bone).trim_prefix("mixamorig_")
		if kind != Animation.TYPE_ROTATION_3D and joint != "Hips":
			continue
		var track := result.add_track(kind)
		result.track_set_path(track, path)
		var rest := rig.get_bone_rest(bone)
		var parent := rig.get_bone_parent(bone)
		var parent_axes := rig.get_bone_global_rest(parent).basis if parent >= 0 else Basis.IDENTITY
		for frame in 17:
			var t := frame / 16.0
			var phase := t * TAU
			if kind == Animation.TYPE_POSITION_3D:
				var hip := _hips(action, phase)
				result.position_track_insert_key(track, result.length * t, hip)
			elif kind == Animation.TYPE_ROTATION_3D:
				var pose := _rotation(joint, phase, action, parent_axes, rest.basis.y) * rest.basis
				result.rotation_track_insert_key(track, result.length * t, pose.get_rotation_quaternion())
	return result

static func _hips(action: String, phase: float) -> Vector3:
	match action:
		"sit":
			return Vector3(0, 0.57, 0)
		"slide":
			return Vector3(0, 0.38, 0)
		"dive":
			return Vector3(0, 0.98, -0.17)
		"swim":
			return Vector3(0, 1.19 + 0.046 * sin(phase), -0.24)
		"tread":
			return Vector3(0, 1.01 + 0.046 * sin(phase), 0)
		"climb":
			return Vector3(0.06 * sin(phase), 0.94, -0.13)
		"vault":
			return Vector3(0, 1.02 - 0.21 * sin(phase * 0.5), 0)
		"land":
			return Vector3(0, 1.00 - 0.21 * _impact(phase), 0)
		"crouch", "crouch_walk":
			return Vector3(0, 0.68 + 0.025 * cos(phase * 2.0), 0)
	return Vector3(0, 1.04, 0)

static func _impact(phase: float) -> float:
	var time := phase / TAU
	return smoothstep(0.0, 0.26, time) * (1.0 - smoothstep(0.26, 1.0, time))

static func _rotation(joint: String, phase: float, action: String, parent_axes: Basis, bind_axis: Vector3) -> Basis:
	if action in ["crouch", "crouch_walk"]:
		var left := 1.0 if joint.begins_with("Left") else -1.0
		var step := sin(phase) * left * (0.38 if action == "crouch_walk" else 0.0)
		if joint == "Hips":
			return Basis(Vector3.RIGHT, 0.34)
		if joint == "Neck":
			return Basis(Vector3.RIGHT, -0.18)
		if joint.ends_with("UpLeg"):
			return Basis(Vector3.RIGHT, -0.79 + step)
		if joint.ends_with("Leg"):
			return Basis(Vector3.RIGHT, 1.32 - step * 0.55)
		if joint.ends_with("ForeArm"):
			return Basis(Vector3.RIGHT, -0.46)
		if joint.ends_with("Arm"):
			return Basis(Vector3.BACK, -left * 1.05) * Basis(Vector3.RIGHT, -step)
		return Basis.IDENTITY
	if action == "land":
		var bend := _impact(phase)
		if joint == "Hips":
			return Basis(Vector3.RIGHT, 0.34 * bend)
		if joint.ends_with("UpLeg"):
			return Basis(Vector3.RIGHT, -0.62 * bend)
		if joint.ends_with("Leg"):
			return Basis(Vector3.RIGHT, 0.91 * bend)
		if joint.ends_with("Arm") and not joint.ends_with("ForeArm"):
			return Basis(Vector3.BACK, -1.24 if joint.begins_with("Left") else 1.24)
		return Basis.IDENTITY
	if action in ["slide", "sit"]:
		if joint == "Hips":
			return Basis(Vector3.RIGHT, -0.39 if action == "slide" else 0.1)
		if joint.ends_with("UpLeg"):
			return Basis(Vector3.RIGHT, -1.54 if action == "sit" else -1.04)
		if joint.ends_with("Leg"):
			return Basis(Vector3.RIGHT, 1.5 if action == "sit" else 0.32)
		if joint.ends_with("Arm") and not joint.ends_with("ForeArm"):
			return Basis(Vector3.BACK, -1.29 if joint.begins_with("Left") else 1.29)
		return Basis.IDENTITY
	if action not in ["swim", "tread", "dive"]:
		return _traversal(joint, phase, action, parent_axes, bind_axis)
	var moving := action != "tread"
	var lean := 0.98 if moving else 0.12
	if action == "dive":
		lean = 1.66
	var sweep := 0.5 - 0.5 * cos(phase)
	var side := 1.0 if joint.begins_with("Left") else -1.0
	if joint == "Hips":
		return Basis(Vector3.RIGHT, lean - 0.07 * sin(phase))
	if joint == "Neck":
		return Basis(Vector3.RIGHT, -lean * 0.77)
	if joint.ends_with("ForeArm"):
		return Basis(Vector3.BACK, -side * (0.18 + 1.1 * sweep))
	if joint.ends_with("Arm"):
		# Transform a surface-level sweep into the shoulder's local coordinates.
		var reach := 1.38 - 1.92 * sweep if moving else 0.32 * sin(phase)
		var axis := Vector3(side * cos(reach), -0.17 - 0.22 * sweep, sin(reach))
		axis = axis.rotated(Vector3.RIGHT, -lean + 0.12)
		var local := parent_axes.inverse() * axis
		return Basis(Quaternion(bind_axis.normalized(), local.normalized()))
	if joint.ends_with("UpLeg"):
		var kick := sin(phase) * side
		return Basis(Vector3.BACK, side * (0.16 + sweep * 0.22)) * Basis(Vector3.RIGHT, -0.16 + kick * 0.29)
	if joint.ends_with("Leg"):
		return Basis(Vector3.RIGHT, -0.38 - 0.28 * cos(phase) * side)
	return Basis.IDENTITY

static func _traversal(joint: String, phase: float, action: String, parent_axes: Basis, bind_axis: Vector3) -> Basis:
	var side := 1.0 if joint.begins_with("Left") else -1.0
	var reach := sin(phase) * side
	var tuck := sin(phase * 0.5) if action == "vault" else 0.0
	if joint == "Hips":
		return Basis(Vector3.RIGHT, 0.18 + tuck * 0.58)
	if joint == "Neck":
		return Basis(Vector3.RIGHT, -0.14 - tuck * 0.4)
	if joint.ends_with("ForeArm"):
		return Basis(Vector3.BACK, -side * (0.38 if action == "climb" else 0.14))
	if joint.ends_with("Arm"):
		var axis := Vector3(side * 0.51, 0.73, 0.15)
		if action == "climb":
			axis = Vector3(side * 0.26, 0.39 + reach * 0.69, 0.64)
		elif action == "vault":
			axis = Vector3(side * 0.56, -0.55, cos(phase * 0.5))
		var local := parent_axes.inverse() * axis.rotated(Vector3.RIGHT, -0.18 - tuck * 0.58)
		return Basis(Quaternion(bind_axis.normalized(), local.normalized()))
	if joint.ends_with("UpLeg"):
		var step := -0.66 + reach * 0.53 if action == "climb" else 0.14 + reach * 0.09
		return Basis(Vector3.RIGHT, step - tuck * 1.92)
	if joint.ends_with("Leg"):
		var bend := 1.08 - reach * 0.7 if action == "climb" else 0.36 + tuck * 1.18
		return Basis(Vector3.RIGHT, -bend)
	return Basis.IDENTITY
