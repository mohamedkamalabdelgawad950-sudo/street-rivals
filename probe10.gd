extends SceneTree
func _init() -> void:
	var w = World.new()
	root.add_child(w)
	w.build("low")
	for z in [700, 800, 900, 1000, 1100, 1200, 1400, 1700]:
		print("z=%d h0=%.1f h400=%.1f hm400=%.1f" % [z, w.base_height(0, z), w.base_height(400, z), w.base_height(-400, z)])
	quit()
