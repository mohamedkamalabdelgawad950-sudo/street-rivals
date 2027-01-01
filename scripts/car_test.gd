extends Node3D
## Isolated look test for the AI (box) car: tail/head lamps and their halos.

func _ready() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.16, 0.17, 0.20)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.86, 0.90)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.62
	env.glow_bloom = 0.10
	env.glow_hdr_threshold = 1.06
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34, -35, 0)
	sun.light_color = Color(1.0, 0.89, 0.72)
	sun.light_energy = 2.40
	add_child(sun)
	var c := Car.new()
	c.car_color = Color(0.72, 0.03, 0.04)
	c.detailed = false
	c.build_visual()
	add_child(c)
	c.reset_at(Vector3.ZERO, 0.0)
	c.apply_visual()
	var cam := Camera3D.new()
	cam.position = Vector3(3.4, 1.9, -5.2)
	cam.rotation_degrees = Vector3(-12, 148, 0)
	cam.fov = 46
	add_child(cam)
	cam.current = true
