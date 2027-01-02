extends Node3D
## Isolated check of the building facade texture and its world-space mapping,
## at the same scale the street uses (one tile = four floors).

func _ready() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.70, 0.82)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.95, 0.87, 0.78)
	env.ambient_light_energy = 0.74
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.02
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34, -35, 0)
	sun.light_color = Color(1.0, 0.89, 0.72)
	sun.light_energy = 2.4
	add_child(sun)
	for v in 3:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(14, 21, 12)
		mi.mesh = bm
		var m := StandardMaterial3D.new()
		m.albedo_texture = GameTextures.facade(v)
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.081, 0.081, 0.081)
		m.roughness = 0.72
		m.metallic_specular = 0.35
		mi.material_override = m
		mi.position = Vector3(v * 16.0 - 16.0, 10.5, 0)
		add_child(mi)
	var cam := Camera3D.new()
	cam.position = Vector3(-2, 9, 34)
	cam.rotation_degrees = Vector3(-4, 0, 0)
	cam.fov = 50
	add_child(cam)
	cam.current = true
