extends Node3D

func _aabb(root: Node) -> AABB:
	var ab := AABB()
	var first := true
	var st: Array[Node] = [root]
	while not st.is_empty():
		var n: Node = st.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var b: AABB = mi.global_transform * mi.get_aabb()
			ab = b if first else ab.merge(b)
			first = false
		for c in n.get_children():
			st.append(c)
	return ab

func _ready() -> void:
	var p := OS.get_environment("MODEL")
	if p == "":
		p = "res://models/car_aventador/aventador_dq.glb"
	var m := (load(p) as PackedScene).instantiate() as Node3D
	add_child(m)
	var ab := _aabb(m)
	print("RAW_AABB pos=%s size=%s" % [ab.position, ab.size])
	var s := 4.4 / ab.size.z
	m.scale = Vector3.ONE * s
	ab = _aabb(m)
	m.position.x -= ab.get_center().x
	m.position.z -= ab.get_center().z
	m.position.y -= ab.position.y
	ab = _aabb(m)
	print("SCALED_AABB pos=%s size=%s scale=%.4f" % [ab.position, ab.size, s])
	if OS.get_environment("SHOWDBG") != "":
		var st: Array[Node] = [m]
		while not st.is_empty():
			var n: Node = st.pop_back()
			if n is MeshInstance3D:
				var mi := n as MeshInstance3D
				var mat := mi.mesh.surface_get_material(0) if mi.mesh.get_surface_count() > 0 else null
				var b: AABB = mi.global_transform * mi.get_aabb()
				print("D %s mat=%s min=(%.2f,%.2f,%.2f) max=(%.2f,%.2f,%.2f)" % [mi.name, mat.resource_name if mat else "-", b.position.x, b.position.y, b.position.z, b.end.x, b.end.y, b.end.z])
			for c in n.get_children():
				st.append(c)
	var cam := get_node_or_null("Camera3D") as Camera3D
	if cam != null and cam.has_meta("look"):
		cam.look_at(cam.get_meta("look"))
