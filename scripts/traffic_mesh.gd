extends RefCounted
## A street car baked into one mesh with flat vertex colours, so six of them
## cost six draw calls instead of six stacks of boxes.

## One box appended to a SurfaceTool with a flat vertex colour.
static func _box(st: SurfaceTool, sz: Vector3, at: Vector3, col: Color) -> void:
	var h := sz * 0.5
	var c := [
		at + Vector3(-h.x, -h.y, -h.z), at + Vector3(h.x, -h.y, -h.z),
		at + Vector3(h.x, h.y, -h.z), at + Vector3(-h.x, h.y, -h.z),
		at + Vector3(-h.x, -h.y, h.z), at + Vector3(h.x, -h.y, h.z),
		at + Vector3(h.x, h.y, h.z), at + Vector3(-h.x, h.y, h.z),
	]
	var quads := [
		[4, 5, 6, 7, Vector3(0, 0, 1)], [1, 0, 3, 2, Vector3(0, 0, -1)],
		[5, 1, 2, 6, Vector3(1, 0, 0)], [0, 4, 7, 3, Vector3(-1, 0, 0)],
		[3, 7, 6, 2, Vector3(0, 1, 0)], [4, 0, 1, 5, Vector3(0, -1, 0)],
	]
	for q in quads:
		var n: Vector3 = q[4]
		for t in [0, 1, 2, 0, 2, 3]:
			st.set_color(col)
			st.set_normal(n)
			st.set_uv(Vector2(0.0, 0.0))
			st.add_vertex(c[q[t]])


static func build(col: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dark := Color(0.055, 0.06, 0.07)
	var glass := Color(0.07, 0.09, 0.12)
	var lamp_f := Color(1.0, 0.96, 0.86)
	var lamp_r := Color(0.95, 0.10, 0.06)
	_box(st, Vector3(1.80, 0.72, 4.20), Vector3(0, 0.62, 0), col)
	_box(st, Vector3(1.58, 0.44, 2.10), Vector3(0, 1.20, -0.30), glass)
	_box(st, Vector3(1.46, 0.09, 1.45), Vector3(0, 1.44, -0.36), col)
	_box(st, Vector3(1.86, 0.16, 0.22), Vector3(0, 0.44, 2.12), dark)
	_box(st, Vector3(1.86, 0.16, 0.22), Vector3(0, 0.44, -2.12), dark)
	for sx in [-1.0, 1.0]:
		for sz2 in [-1.36, 1.34]:
			_box(st, Vector3(0.28, 0.60, 0.60), Vector3(sx * 0.90, 0.30, sz2), dark)
		_box(st, Vector3(0.38, 0.13, 0.05), Vector3(sx * 0.60, 0.80, 2.16), lamp_f)
		_box(st, Vector3(0.44, 0.11, 0.05), Vector3(sx * 0.58, 0.86, -2.16), lamp_r)
	return st.commit()
