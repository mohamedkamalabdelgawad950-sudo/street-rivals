extends Node3D
## Free-drive scene: open world, player car, chase camera, menu.

const COLORS := [Color(1.0, 0.54, 0.12), Color(0.23, 0.82, 1.0), Color(0.85, 0.23, 0.29), Color(0.95, 0.88, 0.29)]

var world: World
var car: Car
var cam: Camera3D
var hud: CanvasLayer
var speed_label: Label
var region_label: Label
var hint_label: Label
var menu: Control
var cam_mode := 0
var state := 3           # 3 menu, 1 driving
var menu_t := 0.0
var sim_time := 0.0
var acc := 0.0
var test_mode := false
var shot_mode := false
var tracks_mode := false
var sync_steps := 0
var sync_frames := 0
var map_mode := false
var perf_label: Label
var settings: Control
var perf_t := 0.0
var dust: CPUParticles3D
var skid_pool: Array = []
var skid_age: Array = []
var skid_i := 0
var skid_last := Vector3.ZERO
var skid_root: Node3D
var freecam := Vector3.ZERO
var freecam_look := Vector3.ZERO
var topdown_mode := false
var map_saved := false
var shot_i := 0
var shot_t := 0.0
var max_speed := 0.0
var distance := 0.0
var last_pos := Vector3.ZERO
var start_pos := Vector3.ZERO
var road_t := 0.05
var regions_seen := {}


func _ready() -> void:
	test_mode = "--test" in OS.get_cmdline_user_args()
	shot_mode = "--shot" in OS.get_cmdline_user_args()
	tracks_mode = "--tracks" in OS.get_cmdline_user_args()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tracksync="):
			sync_steps = int(a.substr(12))
	if tracks_mode:
		test_mode = true
		road_t = 0.02
	map_mode = "--map" in OS.get_cmdline_user_args()
	topdown_mode = "--topdown" in OS.get_cmdline_user_args()
	_build_env()
	world = World.new()
	add_child(world)
	var q: String = GS.quality
	if test_mode or shot_mode or map_mode:
		q = "med"
	world.build(q)
	_build_car()
	_build_camera()
	_build_hud()
	if sync_steps > 0:
		test_mode = true
		state = 1
		shot_mode = true
	if test_mode or shot_mode or map_mode or topdown_mode:
		state = 1
	if topdown_mode:
		hud.visible = false
	if sync_steps > 0:
		for i in sync_steps:
			if i % 100 == 0:
				printerr("SYNCPROG %d km=%.3f" % [i, distance])
			_step(1.0 / 120.0)
			sim_time += 1.0 / 120.0
		var sf := Vector3(sin(car.yaw), 0, cos(car.yaw))
		freecam = car.pos - sf * 17.0 + Vector3(0.0, 7.0, 0.0)
		freecam_look = car.pos - sf * 6.0
		print("SYNC steps=%d km=%.2f kmh=%.1f tracks=%d" % [sync_steps, distance / 1000.0, car.kmh(), _visible_skids()])
	elif shot_mode:
		_place_shot(0)
	elif not (test_mode or shot_mode or map_mode or topdown_mode):
		# no menu is built when the game starts straight in driving state
		_build_menu()
	_snap_camera()
	if "--noterrain" in OS.get_cmdline_user_args():
		world.get_node("Terrain").visible = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cam="):
			var cp: PackedStringArray = a.substr(6).split(",")
			if cp.size() >= 6:
				freecam = Vector3(float(cp[0]), float(cp[1]), float(cp[2]))
				freecam_look = Vector3(float(cp[3]), float(cp[4]), float(cp[5]))
		if a.begins_with("--at="):
			var parts: PackedStringArray = a.substr(5).split(",")
			if parts.size() >= 3:
				car.pos = Vector3(float(parts[0]), 0.0, float(parts[1]))
				car.pos.y = world.height_at(car.pos.x, car.pos.z)
				car.yaw = float(parts[2])
				last_pos = car.pos
				_snap_camera()
	print("WORLD: " + world.stats_line())


func _build_env() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var pano: Texture2D = Assets.tex("sky_hdri.hdr")
	if pano:
		var pm := PanoramaSkyMaterial.new()
		pm.panorama = pano
		pm.energy_multiplier = 1.45
		sky.sky_material = pm
	else:
		var sm := ProceduralSkyMaterial.new()
		sm.sky_top_color = Color(0.16, 0.36, 0.74)
		sm.sky_horizon_color = Color(0.68, 0.78, 0.88)
		sm.sky_curve = 0.13
		sm.ground_bottom_color = Color(0.18, 0.15, 0.12)
		sm.ground_horizon_color = Color(0.55, 0.50, 0.42)
		sm.sun_angle_max = 22.0
		sm.sun_curve = 0.08
		sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.1
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled = true
	env.fog_light_color = Color(0.78, 0.80, 0.84)
	env.fog_density = 0.0011
	env.fog_aerial_perspective = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.95
	env.tonemap_white = 1.25
	# SSAO / SSR are Forward+ only: the Mobile renderer rejects them at runtime
	# Bloom: cheap post pass, kept low so it does not wash out the desert sun
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_strength = 0.9
	env.glow_bloom = 0.05
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_hdr_threshold = 1.05
	env.glow_hdr_scale = 2.0
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-28, -70, 0)
	sun.light_color = Color(1.0, 0.955, 0.88)
	sun.light_energy = 1.55
	sun.shadow_enabled = true
	sun.light_angular_distance = 1.4
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_blend_splits = false
	sun.directional_shadow_max_distance = 90.0
	sun.shadow_bias = 0.01
	sun.shadow_normal_bias = 0.0
	add_child(sun)


func _build_car() -> void:
	car = Car.new()
	car.car_color = COLORS[0]
	car.build_visual()
	add_child(car)
	var p := world.find_road_point(0, 0.05)
	car.reset_at(p, 0.0)
	var dir := world.road_direction(0, 0.05)
	car.yaw = atan2(dir.x, dir.z)
	car.pos.y = world.height_at(p.x, p.z)
	start_pos = car.pos
	last_pos = car.pos

	dust = CPUParticles3D.new()
	dust.amount = 40
	dust.lifetime = 1.3
	dust.local_coords = false
	dust.emitting = false
	dust.direction = Vector3(0, 1, 0)
	dust.spread = 42.0
	dust.initial_velocity_min = 1.2
	dust.initial_velocity_max = 3.8
	dust.gravity = Vector3(0, -1.4, 0)
	dust.scale_amount_min = 0.8
	dust.scale_amount_max = 2.2
	dust.color = Color(0.80, 0.68, 0.46, 0.5)
	var quad := QuadMesh.new()
	quad.size = Vector2(1.1, 1.1)
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	dm.vertex_color_use_as_albedo = true
	dm.albedo_texture = GameTextures.puff()
	dm.albedo_color = Color(1, 1, 1, 0.35)
	dm.billboard_keep_scale = true
	quad.material = dm
	dust.mesh = quad
	dust.position = Vector3(0, 0.35, -2.1)
	car.add_child(dust)

	# tyre tracks: pooled ground quads stamped behind the rear wheels
	skid_root = Node3D.new()
	skid_root.name = "Tracks"
	add_child(skid_root)
	var q := PlaneMesh.new()
	q.size = Vector2(0.34, 0.95)
	for i in 220:
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = Color(0.19, 0.14, 0.10, 0.0)
		mi.material_override = m
		mi.visible = false
		skid_root.add_child(mi)
		skid_pool.append(mi)
		skid_age.append(0.0)


func _build_camera() -> void:
	cam = Camera3D.new()
	cam.fov = 70.0
	cam.near = 0.4
	cam.far = 3000.0
	add_child(cam)


func _snap_camera() -> void:
	var f := Vector3(sin(car.yaw), 0, cos(car.yaw))
	cam.position = Vector3(car.pos.x, car.pos.y + 3.9, car.pos.z) - f * 9.5
	cam.look_at(Vector3(car.pos.x, car.pos.y + 1.3, car.pos.z) + f * 7.5, Vector3.UP)


func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(root)

	var back := Button.new()
	back.text = "MENU"
	back.position = Vector2(560, 14)
	back.size = Vector2(140, 46)
	back.add_theme_font_size_override("font_size", 20)
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0, 0, 0, 0.45)
	bsb.set_corner_radius_all(12)
	back.add_theme_stylebox_override("normal", bsb)
	var bsp := bsb.duplicate()
	bsp.bg_color = Color(1, 1, 1, 0.25)
	back.add_theme_stylebox_override("pressed", bsp)
	back.add_theme_stylebox_override("hover", bsb)
	back.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/Main.tscn"))
	root.add_child(back)

	speed_label = Label.new()
	speed_label.add_theme_font_size_override("font_size", 58)
	speed_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	speed_label.add_theme_constant_override("outline_size", 8)
	speed_label.position = Vector2(1040, 6)
	speed_label.size = Vector2(216, 70)
	speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(speed_label)

	region_label = Label.new()
	region_label.add_theme_font_size_override("font_size", 22)
	region_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.25))
	region_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	region_label.add_theme_constant_override("outline_size", 6)
	region_label.position = Vector2(24, 18)
	root.add_child(region_label)

	hint_label = Label.new()
	hint_label.add_theme_font_size_override("font_size", 15)
	hint_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	hint_label.position = Vector2(24, 52)
	root.add_child(hint_label)

	# touch controls
	_tbtn(root, "◀", Vector2(26, 596), Vector2(96, 96), "left")
	_tbtn(root, "▶", Vector2(138, 596), Vector2(96, 96), "right")
	_tbtn(root, "GAS", Vector2(1128, 588), Vector2(120, 108), "gas")
	_tbtn(root, "BRK", Vector2(1004, 606), Vector2(110, 88), "brake")
	_tbtn(root, "CAM", Vector2(1090, 20), Vector2(90, 44), "cam")
	_tbtn(root, "SET", Vector2(1000, 20), Vector2(80, 44), "settings")

	perf_label = Label.new()
	perf_label.add_theme_font_size_override("font_size", 15)
	perf_label.add_theme_color_override("font_color", Color(0.65, 0.95, 0.7, 0.9))
	perf_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	perf_label.add_theme_constant_override("outline_size", 4)
	perf_label.position = Vector2(24, 74)
	root.add_child(perf_label)
	_build_settings(root)


var touch := {"left": false, "right": false, "gas": false, "brake": false}


func _tbtn(parent: Control, text: String, at: Vector2, sz: Vector2, key: String) -> void:
	var b := Button.new()
	b.text = text
	b.position = at
	b.size = sz
	b.add_theme_font_size_override("font_size", 22)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.1, 0.5)
	sb.set_corner_radius_all(16)
	sb.set_border_width_all(2)
	sb.border_color = Color(1, 1, 1, 0.16)
	b.add_theme_stylebox_override("normal", sb)
	var sb2 := sb.duplicate()
	sb2.bg_color = Color(1.0, 0.68, 0.18, 0.45)
	b.add_theme_stylebox_override("pressed", sb2)
	b.add_theme_stylebox_override("hover", sb)
	b.focus_mode = Control.FOCUS_NONE
	if key == "cam":
		b.pressed.connect(func() -> void: cycle_camera())
	elif key == "settings":
		b.pressed.connect(func() -> void: toggle_settings())
	else:
		b.button_down.connect(func() -> void: touch[key] = true)
		b.button_up.connect(func() -> void: touch[key] = false)
	parent.add_child(b)


func _build_settings(root: Control) -> void:
	settings = Control.new()
	settings.set_anchors_preset(Control.PRESET_FULL_RECT)
	settings.visible = false
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.04, 0.06, 0.9)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	settings.add_child(bg)

	var t := Label.new()
	t.text = "SETTINGS"
	t.add_theme_font_size_override("font_size", 40)
	t.add_theme_color_override("font_color", Color(1.0, 0.72, 0.25))
	t.position = Vector2(80, 70)
	settings.add_child(t)

	var qh := Label.new()
	qh.text = "GRAPHICS QUALITY"
	qh.add_theme_font_size_override("font_size", 17)
	qh.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	qh.position = Vector2(82, 140)
	settings.add_child(qh)

	var names := [["LOW", "low"], ["MEDIUM", "med"], ["HIGH", "high"]]
	for i in 3:
		var b := Button.new()
		b.text = names[i][0]
		b.position = Vector2(82 + i * 180, 172)
		b.size = Vector2(168, 60)
		b.add_theme_font_size_override("font_size", 22)
		var q: String = names[i][1]
		b.pressed.connect(func() -> void: _set_quality(q))
		settings.add_child(b)

	var info := Label.new()
	info.name = "QInfo"
	info.add_theme_font_size_override("font_size", 15)
	info.add_theme_color_override("font_color", Color(1, 1, 1, 0.65))
	info.position = Vector2(82, 244)
	settings.add_child(info)

	var fh := Button.new()
	fh.text = "FPS COUNTER: ON"
	fh.position = Vector2(82, 300)
	fh.size = Vector2(340, 56)
	fh.add_theme_font_size_override("font_size", 20)
	fh.pressed.connect(func() -> void: _toggle_fps())
	settings.add_child(fh)
	fh.set_meta("kind", "fps")

	var ch := Button.new()
	ch.text = "CAMERA: CHASE"
	ch.position = Vector2(82, 366)
	ch.size = Vector2(340, 56)
	ch.add_theme_font_size_override("font_size", 20)
	ch.pressed.connect(func() -> void: cycle_camera())
	settings.add_child(ch)
	ch.set_meta("kind", "cam")

	var close := Button.new()
	close.text = "CLOSE"
	close.position = Vector2(82, 450)
	close.size = Vector2(200, 56)
	close.add_theme_font_size_override("font_size", 20)
	close.pressed.connect(func() -> void: toggle_settings())
	settings.add_child(close)
	root.add_child(settings)


func toggle_settings() -> void:
	Audio.ui_click()
	settings.visible = not settings.visible
	_refresh_settings()


func _toggle_fps() -> void:
	Audio.ui_click()
	perf_label.visible = not perf_label.visible
	_refresh_settings()


func _refresh_settings() -> void:
	var info: Label = settings.get_node("QInfo")
	info.text = "current: %s   tris: %d   props: %d" % [GS.quality.to_upper(), world.stats["tris"], world.stats["props"]]
	for b in settings.get_children():
		if b is Button and b.has_meta("kind"):
			if b.get_meta("kind") == "fps":
				b.text = "FPS COUNTER: " + ("ON" if perf_label.visible else "OFF")
			elif b.get_meta("kind") == "cam":
				b.text = "CAMERA: " + ["CHASE", "FAR", "HOOD"][cam_mode]


func _set_quality(q: String) -> void:
	Audio.ui_click()
	if q == GS.quality:
		return
	GS.quality = q
	GS.save()
	var sun := get_node_or_null("Sun")
	if sun:
		sun.shadow_enabled = q != "low"
	cam.far = 1400.0 if q == "low" else (2400.0 if q == "med" else 3200.0)
	var pos := car.pos
	var yaw := car.yaw
	world.queue_free()
	world = World.new()
	add_child(world)
	world.build(q)
	car.pos = Vector3(pos.x, world.height_at(pos.x, pos.z), pos.z)
	car.yaw = yaw
	last_pos = car.pos
	print("QUALITY %s tris=%d props=%d draws=%d" % [q, world.stats["tris"], world.stats["props"],
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
	_refresh_settings()


func _build_menu() -> void:
	menu = Control.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.04, 0.06, 0.72)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(bg)

	var t1 := Label.new()
	t1.text = "STREET"
	t1.add_theme_font_size_override("font_size", 96)
	t1.add_theme_color_override("font_color", Color(1.0, 0.72, 0.25))
	t1.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	t1.add_theme_constant_override("outline_size", 10)
	t1.position = Vector2(80, 84)
	menu.add_child(t1)

	var t2 := Label.new()
	t2.text = "RIVALS"
	t2.add_theme_font_size_override("font_size", 96)
	t2.add_theme_color_override("font_color", Color(1, 1, 1))
	t2.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	t2.add_theme_constant_override("outline_size", 10)
	t2.position = Vector2(80, 160)
	menu.add_child(t2)

	var tag := Label.new()
	tag.text = "OPEN WORLD — DESERT · CITY · COAST"
	tag.add_theme_font_size_override("font_size", 16)
	tag.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	tag.position = Vector2(84, 266)
	menu.add_child(tag)

	var play := Button.new()
	play.text = "DRIVE"
	play.position = Vector2(84, 316)
	play.size = Vector2(300, 74)
	play.add_theme_font_size_override("font_size", 30)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 0.68, 0.18)
	sb.set_corner_radius_all(14)
	play.add_theme_stylebox_override("normal", sb)
	play.add_theme_stylebox_override("pressed", sb)
	play.add_theme_stylebox_override("hover", sb)
	play.add_theme_color_override("font_color", Color(0.12, 0.08, 0.03))
	play.pressed.connect(func() -> void: _on_play())
	menu.add_child(play)

	var hint := Label.new()
	hint.text = "TOUCH: ◀ ▶ to steer, GAS / BRK.  KEYBOARD: WASD / arrows, R reset, C camera."
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.35))
	hint.position = Vector2(84, 420)
	menu.add_child(hint)

	var ver := Label.new()
	ver.text = "v" + GS.version + "  ·  world 4×4 km"
	ver.add_theme_font_size_override("font_size", 12)
	ver.add_theme_color_override("font_color", Color(1, 1, 1, 0.25))
	ver.position = Vector2(1080, 690)
	menu.add_child(ver)

	hud.add_child(menu)


func _on_play() -> void:
	Audio.ui_click()
	menu.visible = false
	state = 1


func cycle_camera() -> void:
	cam_mode = (cam_mode + 1) % 3
	Audio.ui_click()


func _physics_process(delta: float) -> void:
	if state != 1:
		return
	acc += delta
	var steps := 0
	var max_steps := 60 if (tracks_mode or shot_mode) else 8
	while acc >= 1.0 / 120.0 and steps < max_steps:
		acc -= 1.0 / 120.0
		steps += 1
		_step(1.0 / 120.0)
	sim_time += delta


func _read_input() -> Dictionary:
	if test_mode:
		var t := road_t
		var target := world.find_road_point(0, clampf(t + 0.02, 0.0, 1.0))
		var d := Vector2(target.x - car.pos.x, target.z - car.pos.z)
		var desired := atan2(d.x, d.y)
		var diff := wrapf(desired - car.yaw, -PI, PI)
		return {"throttle": 1.0 if absf(diff) < 0.5 else 0.4, "brake": 0.0 if absf(diff) < 0.8 else 0.35, "steer": clampf(diff * 1.8, -1.0, 1.0)}
	var throttle := 0.0
	var brake := 0.0
	var steer := 0.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or touch["gas"]:
		throttle = 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or touch["brake"]:
		brake = 1.0
	# same convention as the race: +steer is the car's own right axis, which
	# shows up as screen-left for the chase camera
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or touch["left"]:
		steer += 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or touch["right"]:
		steer -= 1.0
	return {"throttle": throttle, "brake": brake, "steer": steer}


func _step(dt: float) -> void:
	var c := _read_input()
	var f := Vector3(sin(car.yaw), 0, cos(car.yaw))
	var h := world.height_at(car.pos.x, car.pos.z)
	var ahead := world.height_at(car.pos.x + f.x * 3.5, car.pos.z + f.z * 3.5)
	var behind := world.height_at(car.pos.x - f.x * 3.5, car.pos.z - f.z * 3.5)
	var slope := atan2(ahead - behind, 7.0)
	var in_water := h < World.SEA_LEVEL + 0.2
	var grip := 1.0
	if in_water:
		grip = 0.35
	car.update_car(dt, c["throttle"], c["brake"], c["steer"], false, grip)
	# gravity along the slope
	car.v_long -= 9.81 * sin(slope) * dt
	if in_water:
		car.v_long *= 0.94
		car.v_lat *= 0.94
	car.pos.y = world.height_at(car.pos.x, car.pos.z)
	# keep inside the world bounds
	car.pos.x = clampf(car.pos.x, -World.HALF + 60.0, World.HALF - 60.0)
	car.pos.z = clampf(car.pos.z, -World.HALF + 60.0, World.HALF - 60.0)
	# advance the test route
	if test_mode:
		road_t = minf(1.0, road_t + (absf(car.v_long) * dt) / 9000.0)
		regions_seen[world.region_at(car.pos.x, car.pos.z)] = true
	var d := Vector2(car.pos.x - last_pos.x, car.pos.z - last_pos.z).length()
	distance += d
	last_pos = car.pos
	max_speed = maxf(max_speed, absf(car.v_long) * 3.6)
	_skids(dt)


func _process(delta: float) -> void:
	if topdown_mode:
		sim_time += delta
		if sim_time > 1.2 and not map_saved:
			map_saved = true
			world.get_node("Terrain").visible = false
			var rp := world.find_road_point(0, 0.30)
			cam.projection = Camera3D.PROJECTION_ORTHOGONAL
			cam.size = 160.0
			cam.position = Vector3(rp.x, rp.y + 200.0, rp.z + 0.01)
			cam.look_at(Vector3(rp.x, rp.y, rp.z), Vector3.UP)
			await get_tree().process_frame
			await get_tree().process_frame
			var im := get_viewport().get_texture().get_image()
			im.save_png("/tmp/world_topdown.png")
			print("TOPDOWN saved")
			get_tree().quit()
		return
	if map_mode:
		sim_time += delta
		cam.position = Vector3(0, 2400, 0.1)
		cam.look_at(Vector3(0, 0, 0), Vector3.UP)
		cam.fov = 60.0
		if sim_time > 1.6 and not map_saved:
			map_saved = true
			var img := get_viewport().get_texture().get_image()
			img.save_png("/tmp/world_map.png")
			print("MAP saved tris=%d draws=%d" % [world.stats["tris"], int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
			get_tree().quit()
		return
	car.apply_visual(delta)
	var f := Vector3(sin(car.yaw), 0, cos(car.yaw))
	var ahead := world.height_at(car.pos.x + f.x * 3.5, car.pos.z + f.z * 3.5)
	var behind := world.height_at(car.pos.x - f.x * 3.5, car.pos.z - f.z * 3.5)
	var right := Vector3(cos(car.yaw), 0, -sin(car.yaw))
	var rl := world.height_at(car.pos.x + right.x * 2.0, car.pos.z + right.z * 2.0)
	var rr := world.height_at(car.pos.x - right.x * 2.0, car.pos.z - right.z * 2.0)
	var slope := atan2(ahead - behind, 7.0)
	var roll_s := atan2(rl - rr, 4.0)
	if car.body:
		car.body.rotation.x = car.pitch - slope
		car.body.rotation.z = car.roll + roll_s

	_skids(0.0)

	if state == 3:
		menu_t += delta
		var ang := menu_t * 0.18
		cam.position = Vector3(car.pos.x + sin(ang) * 12.0, car.pos.y + 4.2, car.pos.z + cos(ang) * 12.0)
		cam.look_at(Vector3(car.pos.x, car.pos.y + 1.1, car.pos.z), Vector3.UP)
		Audio.active = false
		return

	# camera
	if tracks_mode and sim_time > 5.0:
		var tf := Vector3(sin(car.yaw), 0, cos(car.yaw))
		freecam = car.pos - tf * 17.0 + Vector3(0.0, 7.0, 0.0)
		freecam_look = car.pos - tf * 6.0
	if freecam != Vector3.ZERO:
		cam.position = freecam
		cam.look_at(freecam_look, Vector3.UP)
	elif cam_mode == 2:
		cam.position = Vector3(car.pos.x, car.pos.y + 1.2, car.pos.z) + f * 1.3
		cam.look_at(Vector3(car.pos.x, car.pos.y + 1.0, car.pos.z) + f * 24.0, Vector3.UP)
	else:
		var back := 13.5 if cam_mode == 1 else 9.5
		var up := 5.6 if cam_mode == 1 else 3.9
		var desired := Vector3(car.pos.x, car.pos.y + up, car.pos.z) - f * back
		cam.position = cam.position.lerp(desired, 1.0 - exp(-delta * 6.5))
		var look := Vector3(car.pos.x, car.pos.y + 1.4, car.pos.z) + f * 8.0
		cam.look_at(look, Vector3.UP)
	cam.fov = lerpf(cam.fov, 70.0 + minf(14.0, car.speed() * 0.22), minf(1.0, delta * 3.0))

	if dust:
		if shot_mode:
			dust.emitting = true
		else:
			dust.emitting = state == 1 and car.speed() > 14.0 and not world.is_water(car.pos.x, car.pos.z)
	Audio.rpm = clampf(absf(car.v_long) / 55.0, 0.0, 1.0)
	Audio.throttle = _read_input().get("throttle", 0.0)
	Audio.active = state == 1

	perf_t += delta
	if perf_t > 0.25:
		perf_t = 0.0
		if perf_label and perf_label.visible:
			perf_label.text = "FPS %d  |  draws %d  |  tris %dk  |  %s" % [
				Engine.get_frames_per_second(),
				int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
				int(world.stats["tris"] / 1000), GS.quality.to_upper()]

	speed_label.text = str(int(round(car.kmh())))
	region_label.text = _region_name()
	hint_label.text = "%.2f km driven" % (distance / 1000.0)

	if sync_steps > 0:
		sync_frames += 1
		if sync_frames == 4:
			_take_shot()
			get_tree().quit()
		return

	if tracks_mode and sim_time > 5.0 and distance > 70.0:
		print("TRACKS: km=%.2f tracks_visible=%d" % [distance / 1000.0, _visible_skids()])
		_take_shot()
		return

	if test_mode and sim_time > 30.0:
		print("TEST: km=%.2f max_kmh=%.1f regions=%s" % [distance / 1000.0, max_speed, str(regions_seen.keys())])
		get_tree().quit()
		return

	if shot_mode:
		shot_t += delta
		if shot_t > 2.0:
			shot_t = 0.0
			_take_shot()


func _region_name() -> String:
	return world.region_at(car.pos.x, car.pos.z)


const SHOTS := [
	[0, 0.10, "desert"],
	[0, 0.60, "city"],
]


func _place_shot(i: int) -> void:
	var sp = SHOTS[i]
	var idx: int = world.track_idx if int(sp[0]) < 0 else int(sp[0])
	var t: float = float(sp[1])
	var p := world.find_road_point(idx, t)
	car.pos = Vector3(p.x, world.height_at(p.x, p.z), p.z)
	var d := world.road_direction(idx, t)
	car.yaw = atan2(d.x, d.z)
	car.v_long = 0.0
	car.v_lat = 0.0
	last_pos = car.pos
	_snap_camera()


func _take_shot() -> void:
	var img := get_viewport().get_texture().get_image()
	img.save_png("/tmp/world_shot_%d.png" % shot_i)
	print("SHOT %d %s draws=%d fps=%.1f" % [shot_i, SHOTS[mini(shot_i, SHOTS.size() - 1)][2],
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			Engine.get_frames_per_second()])
	shot_i += 1
	if shot_i >= SHOTS.size():
		print("SHOTS done")
		get_tree().quit()
		return
	_place_shot(shot_i)


func _skids(delta: float) -> void:
	var life := 18.0
	for i in skid_pool.size():
		if skid_pool[i].visible:
			skid_age[i] += delta
			var a: float = 1.0 - skid_age[i] / life
			if a <= 0.0:
				skid_pool[i].visible = false
			else:
				var mm: StandardMaterial3D = skid_pool[i].material_override
				mm.albedo_color = Color(0.19, 0.14, 0.10, 0.62 * a)
	if state != 1 and not test_mode:
		return
	if car.speed() < 4.0:
		return
	if world.is_water(car.pos.x, car.pos.z):
		return
	if skid_last != Vector3.ZERO and car.pos.distance_to(skid_last) < 0.40:
		return
	skid_last = car.pos
	var f := Vector3(sin(car.yaw), 0, cos(car.yaw))
	var r := Vector3(cos(car.yaw), 0, -sin(car.yaw))
	var back := car.pos - f * 1.15
	for side: float in [-1.0, 1.0]:
		var p := back + r * (0.78 * side)
		var idx: int = skid_i
		skid_i = (skid_i + 1) % skid_pool.size()
		var mi: MeshInstance3D = skid_pool[idx]
		mi.position = Vector3(p.x, world.height_at(p.x, p.z) + 0.24, p.z)
		mi.rotation = Vector3(0.0, car.yaw, 0.0)
		mi.visible = true
		skid_age[idx] = 0.0


func _visible_skids() -> int:
	var n := 0
	for mi in skid_pool:
		if mi.visible:
			n += 1
	return n
