extends SceneTree

func _initialize() -> void:
	var p := OS.get_environment("MODEL")
	if p == "":
		p = "res://models/car_aventador/aventador_dq.glb"
	var res: PackedScene = load(p)
	if res == null:
		print("LOAD FAILED ", p)
		quit()
		return
	var root: Node = res.instantiate()
	var stack: Array[Node] = [root]
	var total := 0
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var m := mi.mesh
			var tris := 0
			var mats := []
			if m != null:
				for s in m.get_surface_count():
					var arr := m.surface_get_arrays(s)
					if arr.size() > 0 and arr[Mesh.ARRAY_INDEX] != null:
						tris += (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
					var mat := m.surface_get_material(s)
					mats.append("%s(%s)" % [mat.resource_name if mat else "null", mat.get_class() if mat else "-"])
			total += tris
			print("NODE %s tris=%d xf=%s mats=%s" % [mi.name, tris, mi.global_transform.origin, ",".join(mats)])
		for c in n.get_children():
			stack.append(c)
	print("TOTAL_TRIS ", total)
	quit()
