extends SceneTree
func _init() -> void:
	var w = World.new()
	root.add_child(w)
	w.build("low")
	var bad := 0
	var checked := 0
	for idx in [0, 3, 4, 15]:
		var poly: PackedVector2Array = w.road_paths[idx]
		var wd: float = w.road_widths[idx]
		var step := maxi(1, int(poly.size() / 40))
		for i in range(0, poly.size() - 1, step):
			var a := poly[i]
			var b := poly[i + 1]
			var dir := (b - a).normalized()
			var nrm := Vector2(-dir.y, dir.x)
			for s in [-0.4, 0.0, 0.4]:
				var q: Vector2 = a + nrm * wd * float(s)
				var h := w.height_at(q.x, q.y)
				var ry: float = w.road_height(q.x, q.y) + 1.2
				checked += 1
				if h > ry:
					bad += 1
					if bad < 6:
						print("ABOVE idx=%d q=(%.1f,%.1f) terrain=%.2f road=%.2f infl=%.2f" % [idx, q.x, q.y, h, ry, w.road_influence(q.x, q.y)])
	print("checked=%d terrain_above_road=%d" % [checked, bad])
	quit()
