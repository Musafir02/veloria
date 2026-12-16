extends RefCounted

const INK := Color("14283d")
const TEAL := Color("11656b")
const GOLD := Color("eca54a")
const LINING := Color("fff0c0")


static func dress(model: Node3D, rig: Skeleton3D) -> void:
	var fabric := StandardMaterial3D.new()
	fabric.albedo_color = INK
	fabric.roughness = 0.91
	for part in model.find_children("*", "MeshInstance3D", true, false):
		part.material_override = fabric
	var head := _attach(rig, "Head")
	_oval(head, Vector3(0, 0.095, -0.036), Vector3(0.348, 0.367, 0.365), TEAL)
	_oval(head, Vector3(0, 0.065, 0.089), Vector3(0.247, 0.243, 0.148), INK)
	for side: int in [-1, 1]:
		_oval(head, Vector3(side * 0.046, 0.079, 0.159), Vector3(0.019, 0.041, 0.015), LINING)
	var neck := _attach(rig, "Neck")
	_oval(neck, Vector3(0, 0.012, 0.011), Vector3(0.438, 0.176, 0.395), GOLD)
	_oval(neck, Vector3(0, -0.043, -0.004), Vector3(0.51, 0.148, 0.379), TEAL)
	var back := _attach(rig, "Spine2")
	var cloak := SurfaceTool.new()
	cloak.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 13:
		var t := row / 12.0
		for col in 13:
			var u := col / 6.0 - 1
			var hem := 0.22 * absf(u) * t * t
			var z := -0.165 - t * 0.16 + 0.115 * u * u + 0.017 * sin(u * 12) * t
			var point := Vector3(u * (0.207 + t * 0.193), 0.155 - 0.96 * t + hem, z)
			var tint := TEAL.lerp(INK, t * 0.72)
			if col in [0, 12] or row == 11:
				tint = GOLD
			if absi(col - 6) + absi(row - 5) == 2:
				tint = LINING
			cloak.set_color(tint.srgb_to_linear())
			cloak.set_uv(Vector2(u, t))
			cloak.add_vertex(point)
			if row < 12 and col < 12:
				var i := row * 13 + col
				for index in [i, i + 13, i + 1, i + 1, i + 13, i + 14]:
					cloak.add_index(index)
	cloak.generate_normals()
	var silk := ShaderMaterial.new()
	silk.shader = preload("res://player/mantle.gdshader")
	cloak.set_material(silk)
	var mesh := MeshInstance3D.new()
	mesh.mesh = cloak.commit()
	back.add_child(mesh)


static func _attach(rig: Skeleton3D, joint: String) -> BoneAttachment3D:
	var anchor := BoneAttachment3D.new()
	rig.add_child(anchor)
	anchor.bone_name = "mixamorig_" + joint
	return anchor


static func _oval(parent: Node3D, offset: Vector3, size: Vector3, color: Color) -> void:
	var part := MeshInstance3D.new()
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	var mesh := SphereMesh.new()
	mesh.radial_segments = 16
	mesh.rings = 9
	mesh.material = material
	part.mesh = mesh
	part.position = offset
	part.scale = size
	parent.add_child(part)
