extends Node3D

## Isolated turntable scene for checking the player car model without the game
## world (the software renderer here cannot draw the full scene with it).
func _ready() -> void:
	var car := get_node_or_null("Car") as Node3D
	if car == null:
		return
	# the glTF nose points -Z; the game drives along +Z
	car.rotation.y = 0.0
	var stack: Array[Node] = [car]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var m := mi.mesh
			for s in m.get_surface_count():
				var mat := m.surface_get_material(s)
				if mat is StandardMaterial3D:
					var sm := mat as StandardMaterial3D
					var nm := sm.resource_name
					if nm.find("Glass") >= 0:
						var g := sm.duplicate() as StandardMaterial3D
						g.albedo_color = Color(0.03, 0.04, 0.05)
						g.albedo_texture = null
						g.metallic = 0.9
						g.roughness = 0.07
						g.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
						g.cull_mode = BaseMaterial3D.CULL_DISABLED
						# lift the glass a few millimetres off the body shell so the
						# two coincident surfaces stop fighting
						g.grow = 0.006
						mi.set_surface_override_material(s, g)
		for ch in n.get_children():
			stack.append(ch)
