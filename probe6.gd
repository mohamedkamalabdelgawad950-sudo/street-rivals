extends SceneTree
func _init() -> void:
	var w = World.new()
	root.add_child(w)
	w.build("low")
	var hi := 0
	for v in w.road_core:
		if v > 0.9:
			hi += 1
	print("core_cells_full=%d of %d" % [hi, w.road_core.size()])
	var p := w.find_road_point(0, 0.62)
	print("p=(%.1f,%.1f) h=%.2f terrain=%.2f road=%.2f core=%.2f" % [p.x, p.z, w.height_at(p.x, p.z), w.terrain_height(p.x, p.z), w.road_height(p.x, p.z), w._grid_sample(w.road_core, p.x, p.z)])
	var arr := (w.get_node("Terrain").get_child(0).mesh as ArrayMesh).surface_get_arrays(0)
	print("terrain_chunk0_first_verts=%d" % (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	quit()
