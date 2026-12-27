extends SceneTree
func _init() -> void:
	var w = World.new()
	root.add_child(w)
	w.build("low")
	var p := w.find_road_point(0, 0.62)
	var d := w.road_direction(0, 0.62)
	var nrm := Vector2(-d.z, d.x)
	print("center p=(%.1f,%.1f)" % [p.x, p.z])
	for k in range(-6, 7):
		var q := Vector2(p.x, p.z) + nrm * float(k) * 5.0
		print("off=%d h=%.2f road=%.2f infl=%.2f" % [k * 5, w.height_at(q.x, q.y), w.road_height(q.x, q.y), w.road_influence(q.x, q.y)])
	quit()
