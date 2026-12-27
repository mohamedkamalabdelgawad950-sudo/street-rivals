extends SceneTree
func _init() -> void:
	var w = World.new()
	root.add_child(w)
	w.build("low")
	var segs := 0
	for poly in w.road_paths:
		segs += (poly as PackedVector2Array).size() - 1
	var arr := (w.get_node("Asphalt").mesh as ArrayMesh).surface_get_arrays(0)
	var verts := (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	print("segments=%d expected_verts=%d mesh_verts=%d tris=%d" % [segs, segs * 6, verts, verts / 3])
	quit()
