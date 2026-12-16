extends RefCounted

const PALETTE := [
	Color("fffcdb"), Color("eaffff"), Color("ffcd41"),
	Color("ffffff"), Color("86ccff"), Color("fff5b0"), Color("f9fcff")
]

static func blossom(material: Material, petals: int, radius: float, cup: float, tilt: float) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(material)
	var hub := Vector3(0.046,0.69,0.025)
	var axis := Basis(Vector3.RIGHT,tilt)
	var center := hub + axis.y * 0.018
	for i in petals:
		var a := TAU * i / petals
		var b := TAU * (i+1) / petals
		var ray := axis * Vector3(cos(a),0,sin(a))
		var next := axis * Vector3(cos(b),0,sin(b))
		var across := ray.cross(axis.y)
		var root := hub + ray * (radius * 0.11)
		var end := hub + ray * radius * (1.0 + 0.10 * sin(i * 7.8)) + axis.y * cup
		var shoulder := hub.lerp(end,0.72) + axis.y * 0.009
		var wing := across * radius * (1.79 / petals)
		_triangle(st,root,shoulder-wing,end,1.0)
		_triangle(st,root,end,shoulder+wing,1.0)
		_triangle(st,center,hub+ray*radius*0.28,hub+next*radius*0.28,2.0)
	for i in 2:
		var side := Vector3.RIGHT if i == 0 else Vector3.BACK
		var tip := Vector3(0.022,0.36,0.01) + side * (0.17 if i == 0 else -0.16)
		_triangle(st,-side*0.009,side*0.009,hub,-1.0)
		_triangle(st,hub*0.31,hub*0.42+side.cross(Vector3.UP)*0.036,tip,-1.0)
	return st.commit()

static func _triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, kind: float) -> void:
	for p in [a,b,c]:
		st.set_uv(Vector2(kind,clampf(p.y/0.69,0,1)))
		st.add_vertex(p)
