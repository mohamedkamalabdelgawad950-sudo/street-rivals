extends SceneTree
func _init() -> void:
	var w = World.new()
	root.add_child(w)
	w.build("low")
	var poly: PackedVector2Array = w.road_paths[0]
	var degen := 0
	var maxjump := 0.0
	for i in poly.size() - 1:
		var d := poly[i].distance_to(poly[i + 1])
		if d < 1.0:
			degen += 1
		maxjump = maxf(maxjump, d)
	print("road0 points=%d degen=%d maxjump=%.2f" % [poly.size(), degen, maxjump])
	for c in w.get_node("Asphalt").get_children():
		var arr := (c.mesh as ArrayMesh).surface_get_arrays(0)
		print("mesh %s verts=%d indices=%d" % [c.name, (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size()])
	quit()
