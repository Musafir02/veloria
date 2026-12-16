extends SceneTree

var failed := false

func _initialize() -> void:
	_verify.call_deferred()

func _check(condition: bool, label: String) -> void:
	if not condition:
		printerr("FAIL ", label)
		failed = true
	else:
		print("PASS ", label)

func _verify() -> void:
	var terrain := preload("res://world/valley.gd").new()
	var plants := preload("res://world/botanical.gd").new()
	var parent := Node3D.new()
	root.add_child(parent)
	plants.build(parent,terrain)
	var clear := true
	var mapped := true
	var counts := [0,0,0]
	var sections := [plants.grove,plants.shrubs,plants.herbs]
	for index in sections.size():
		for child in sections[index].find_children("*","MultiMeshInstance3D",true,false):
			var batch: MultiMesh = child.multimesh
			counts[index] += batch.instance_count
			for surface in batch.mesh.get_surface_count():
				var mat := batch.mesh.surface_get_material(surface) as ShaderMaterial
				mapped = mapped and mat != null and (mat == plants.petals or mat.get_shader_parameter("atlas") is Texture2D)
	for collider: CollisionShape3D in plants.grove.solids.get_children():
		var p := collider.position
		clear = clear and terrain.path_distance(p.x,p.z) >= 3.5
	_check(clear and plants.grove.solids.get_child_count() == counts[0],"tree colliders clear of trail")
	_check(mapped,"all foliage surfaces have their materials")
	_check(counts[0] == plants.TREES.size(),"all ridge trees batched")
	_check(counts[1] >= 40 and counts[2] >= 450,"understory and flower clusters")
	_check(plants.blooms.size() == 3,"three wildflower silhouettes")
	print("Instances ", counts)
	parent.free()
	quit(1 if failed else 0)
