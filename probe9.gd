extends SceneTree
func _init() -> void:
	var w = World.new()
	root.add_child(w)
	w.build("low")
	var arr := (w.get_node("Asphalt").mesh as ArrayMesh).surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var bad_y := 0
	var nan_v := 0
	var degen := 0
	var bad_n := 0
	for i in range(0, v.size() - 2, 3):
		var a := v[i]
		var b := v[i + 1]
		var c := v[i + 2]
		if is_nan(a.y) or is_nan(b.y) or is_nan(c.y):
			nan_v += 1
		if (b - a).cross(c - a).length() < 0.01:
			degen += 1
		if n[i].y < 0.99 or n[i + 1].y < 0.99 or n[i + 2].y < 0.99:
			bad_n += 1
	print("tris=%d nan=%d degenerate=%d bad_normal_tris=%d" % [v.size() / 3, nan_v, degen, bad_n])
	print("sample v0=%s v1=%s v2=%s" % [v[0], v[1], v[2]])
	print("sample v3=%s v4=%s v5=%s" % [v[3], v[4], v[5]])
	quit()
