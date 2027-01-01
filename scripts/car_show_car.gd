extends Node3D

## Isolated turntable that instantiates the real Car node, so the frame shows
## exactly what the game builds (detail pass, paint shader, glass) without the
## whole world, which the software renderer here cannot draw.
func _ready() -> void:
	# outdoor sky so the paint actually reflects something (clearcoat needs it)
	var we := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we != null and we.environment != null:
		var env: Environment = we.environment
		var sky := Sky.new()
		var sm := ShaderMaterial.new()
		sm.shader = load("res://shaders/sky.gdshader")
		sky.sky_material = sm
		env.sky = sky
		env.background_mode = Environment.BG_SKY
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.70, 0.76, 0.86)
		env.ambient_light_energy = 0.55
		env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
		env.tonemap_mode = Environment.TONE_MAPPER_ACES
	if OS.get_environment("CAR") == "1":
		GS.selected_car = 1
	var CarScript: GDScript = load("res://scripts/car.gd")
	var car: Node3D = CarScript.new()
	car.detailed = true
	car.car_color = Color(0.72, 0.03, 0.04)
	add_child(car)
	car.build_visual()
	car.apply_visual(0.0)
	# drop it on the floor
	var aabb := AABB()
	var first := true
	var stack: Array[Node] = [car]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var b: AABB = mi.global_transform * mi.get_aabb()
			aabb = b if first else aabb.merge(b)
			first = false
		for ch in n.get_children():
			stack.append(ch)
	car.position.y -= aabb.position.y

	var cam := get_node_or_null("Camera3D") as Camera3D
	if cam != null and cam.has_meta("look"):
		cam.look_at(cam.get_meta("look"))
	if OS.get_environment("SHOWDBG") != "":
		var st2: Array[Node] = [car]
		while not st2.is_empty():
			var n2: Node = st2.pop_back()
			if n2 is MeshInstance3D:
				print("MESH ", n2.name, " pos=", (n2 as MeshInstance3D).global_position)
			for ch2 in n2.get_children():
				st2.append(ch2)
