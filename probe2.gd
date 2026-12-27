extends SceneTree
func _init() -> void:
	var w = World.new()
	root.add_child(w)
	w.build("low")
	print("built " + w.stats_line())
	var poly: PackedVector2Array = w.road_paths[0]
	for i in range(0, 14):
		var p := poly[i * 4]
		print("i=%d x=%.1f z=%.1f road=%.2f h=%.2f infl=%.2f" % [i, p.x, p.y, w.road_height(p.x, p.y), w.height_at(p.x, p.y), w.road_influence(p.x, p.y)])
	quit()
