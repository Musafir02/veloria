extends MeshInstance3D

const GOLD := Color("ffca58")
const IVORY := Color("fff3be")
const LAGOON := Color("14cbc2")
const TEAL := Color("036c81")
const INK := Color("163653")

func _ready() -> void:
	visible = false
	position = Vector3(0, 1.97, 0.16)
	var fabric := SurfaceTool.new()
	fabric.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: int in [-1, 1]:
		_wing(fabric, side)
	var silk := StandardMaterial3D.new()
	silk.vertex_color_use_as_albedo = true
	silk.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	silk.cull_mode = BaseMaterial3D.CULL_DISABLED
	fabric.set_material(silk)
	mesh = fabric.commit()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_changed.connect(_unfold)

func _unfold() -> void:
	if visible:
		scale = Vector3(0.1, 0.2, 0.5)
		create_tween().tween_property(self, "scale", Vector3.ONE, 0.19).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _wing(fabric: SurfaceTool, side: int) -> void:
	# Each rib runs from the swept leading edge to a scalloped feather tip.
	var front := [Vector3(0, 0.12, 0.64), Vector3(0.54, 0.18, 0.56), Vector3(1.26, 0.47, 0.33),
		Vector3(1.91, 0.69, 0.02), Vector3(2.59, 0.78, -0.52)]
	var back := [Vector3(0, -0.02, -0.53), Vector3(0.4, -0.06, -0.64), Vector3(0.89, 0.02, -0.74),
		Vector3(1.49, 0.2, -0.78), Vector3(2.59, 0.78, -0.52)]
	var mirror := Vector3(side, 1, 1)
	for i in 4:
		var a: Vector3 = front[i] * mirror
		var b: Vector3 = front[i + 1] * mirror
		var c: Vector3 = back[i + 1] * mirror
		var d: Vector3 = back[i] * mirror
		var tip := (c + d) * 0.5 + Vector3(side * 0.16, -0.18, -0.29)
		var hub := (a + b + c + d) * 0.25
		_triangle(fabric, a, b, hub, TEAL)
		_triangle(fabric, a, hub, d, LAGOON)
		_triangle(fabric, b, c, hub, IVORY if i == 3 else TEAL.lightened(0.16))
		var stripe := tip.lerp(d, 0.32)
		_triangle(fabric, hub, c, tip, GOLD)
		_triangle(fabric, hub, tip, stripe, IVORY)
		_triangle(fabric, hub, stripe, d, INK)
		var edge := Vector3(0, 0.058, 0)
		_triangle(fabric, a, a + edge, b, GOLD)
		_triangle(fabric, b, a + edge, b + edge, GOLD)
	_triangle(fabric, Vector3.ZERO, Vector3(side * 0.48, -0.08, -0.35), Vector3(side * 0.42, -0.22, -1.12), GOLD)
	_triangle(fabric, Vector3.ZERO, Vector3(side * 0.42, -0.22, -1.12), Vector3(side * 0.17, -0.15, -0.61), TEAL)

func _triangle(fabric: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	fabric.set_color(color.srgb_to_linear())
	fabric.add_vertex(a)
	fabric.add_vertex(b)
	fabric.add_vertex(c)
