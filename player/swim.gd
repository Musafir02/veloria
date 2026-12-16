extends RefCounted

# Bake a looping breaststroke and a slower scull against the imported bind pose.
static func clip(rig: Skeleton3D, idle: Animation, moving: bool) -> Animation:
	var result := Animation.new()
	result.length = 1.24 if moving else 2.1
	result.loop_mode = Animation.LOOP_LINEAR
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
				var hip := Vector3(0, 1.19 if moving else 1.01, -0.24 if moving else 0.0)
				hip.y += 0.046 * sin(phase)
				result.position_track_insert_key(track, result.length * t, hip)
			elif kind == Animation.TYPE_ROTATION_3D:
				var pose := _rotation(joint, phase, moving, parent_axes, rest.basis.y) * rest.basis
				result.rotation_track_insert_key(track, result.length * t, pose.get_rotation_quaternion())
	return result

static func _rotation(joint: String, phase: float, moving: bool, parent_axes: Basis, bind_axis: Vector3) -> Basis:
	var lean := 0.98 if moving else 0.12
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
