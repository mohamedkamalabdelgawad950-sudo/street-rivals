extends SceneTree
func _initialize() -> void:
	var p := OS.get_environment("MODEL")
	var res: PackedScene = load(p)
	var root: Node = res.instantiate()
	var st: Array[Node] = [root]
	while not st.is_empty():
		var n: Node = st.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var m := mi.mesh
			var b: AABB = mi.global_transform * mi.get_aabb()
			for s in m.get_surface_count():
				var mat := m.surface_get_material(s)
				if mat is StandardMaterial3D:
					var sm := mat as StandardMaterial3D
					print("%s | %s | alb=%s tex=%s met=%.2f rough=%.2f aabb=(%.2f,%.2f,%.2f)-(%.2f,%.2f,%.2f)" % [mi.name, sm.resource_name, sm.albedo_color, sm.albedo_texture != null, sm.metallic, sm.roughness, b.position.x, b.position.y, b.position.z, b.end.x, b.end.y, b.end.z])
		for c in n.get_children():
			st.append(c)
	quit()
