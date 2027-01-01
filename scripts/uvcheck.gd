extends SceneTree
func _initialize() -> void:
	var res: PackedScene = load("res://models/car_ferrari/ferrari_plain.glb")
	var root: Node = res.instantiate()
	var st: Array[Node] = [root]
	var n_uv := 0
	var n_no := 0
	while not st.is_empty():
		var n: Node = st.pop_back()
		if n is MeshInstance3D:
			var m := (n as MeshInstance3D).mesh
			for s in m.get_surface_count():
				var arr := m.surface_get_arrays(s)
				if arr[Mesh.ARRAY_TEX_UV] != null:
					n_uv += 1
				if arr[Mesh.ARRAY_NORMAL] != null:
					n_no += 1
		for c in n.get_children():
			st.append(c)
	print("SURFACES_WITH_UV=", n_uv, " WITH_NORMAL=", n_no)
	quit()
