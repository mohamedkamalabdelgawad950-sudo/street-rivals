extends SceneTree
func _init() -> void:
	var w = World.new()
	root.add_child(w)
	w.build("low")
	var p := w.find_road_point(0, 0.62)
	var tn: Node = w.get_node("Terrain")
	var above := 0
	var total := 0
	var worst := 0.0
	for mi in tn.get_children():
		var mesh: ArrayMesh = mi.mesh
		var arr := mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for v in verts:
			if Vector2(v.x - p.x, v.z - p.z).length() > 30.0:
				continue
			total += 1
			var ry: float = w.road_height(v.x, v.z) + 1.2
			if v.y > ry:
				above += 1
				worst = maxf(worst, v.y - ry)
				if above < 5:
					print("MESH_ABOVE v=(%.1f,%.2f,%.1f) height_at=%.2f road=%.2f" % [v.x, v.y, v.z, w.height_at(v.x, v.z), ry])
	print("mesh_verts_near_road=%d above=%d worst=%.2f" % [total, above, worst])
	quit()
