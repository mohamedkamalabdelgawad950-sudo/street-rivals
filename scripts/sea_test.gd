extends Node3D
## Isolated look test for the sea shader and the beach material. The full world
## cannot be rendered here (the software renderer runs out of memory), so the
## water and sand are checked on their own.

func _ready() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/sky.gdshader")
	sm.set_shader_parameter("zenith", Color(0.14, 0.33, 0.66))
	sm.set_shader_parameter("horizon", Color(1.00, 0.81, 0.55))
	sm.set_shader_parameter("below", Color(0.40, 0.38, 0.40))
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.95, 0.87, 0.78)
	env.ambient_light_energy = 0.74
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.02
	env.fog_enabled = true
	env.fog_light_color = Color(0.96, 0.80, 0.60)
	env.fog_density = 0.00016
	env.fog_sky_affect = 0.10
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
	sun.shadow_enabled = true
	add_child(sun)

	var sea := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(4000, 4000)
	sea.mesh = pm
	var wm := ShaderMaterial.new()
	wm.shader = load("res://shaders/sea.gdshader")
	sea.material_override = wm
	sea.position = Vector3(0, 0, -1400)
	add_child(sea)

	var sand := MeshInstance3D.new()
	var sp := PlaneMesh.new()
	sp.size = Vector2(600, 60)
	sand.mesh = sp
	var sand_mat := StandardMaterial3D.new()
	sand_mat.albedo_color = Color(0.72, 0.64, 0.47)
	sand_mat.albedo_texture = GameTextures.sand()
	sand_mat.uv1_scale = Vector3(18.0, 18.0, 18.0)
	sand_mat.uv1_triplanar = true
	sand_mat.roughness = 1.0
	sand_mat.metallic_specular = 0.0
	sand.material_override = sand_mat
	sand.position = Vector3(0, 0.3, -30)
	add_child(sand)

	var prom := MeshInstance3D.new()
	var pp := PlaneMesh.new()
	pp.size = Vector2(600, 26)
	prom.mesh = pp
	var prom_mat := StandardMaterial3D.new()
	prom_mat.albedo_color = Color(0.62, 0.59, 0.54)
	prom_mat.albedo_texture = GameTextures.pavement()
	prom_mat.uv1_scale = Vector3(10.0, 10.0, 10.0)
	prom_mat.uv1_triplanar = true
	prom_mat.roughness = 1.0
	prom_mat.metallic_specular = 0.0
	prom.material_override = prom_mat
	prom.position = Vector3(0, 0.32, 0)
	add_child(prom)

	var wall := MeshInstance3D.new()
	var wb := BoxMesh.new()
	wb.size = Vector3(600, 0.95, 0.5)
	wall.mesh = wb
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.96, 0.94, 0.89)
	wall_mat.albedo_texture = GameTextures.concrete()
	wall_mat.uv1_scale = Vector3(1.0, 34.0, 1.0)
	wall_mat.roughness = 0.8
	wall.material_override = wall_mat
	wall.position = Vector3(0, 0.47, -12)
	add_child(wall)

	var cam := Camera3D.new()
	cam.position = Vector3(-6, 2.6, 18)
	cam.look_at(Vector3(6, 1.2, -60))
	cam.fov = 62
	add_child(cam)
	cam.current = true
