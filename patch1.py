import re, io

p = 'scripts/main.gd'
s = open(p, encoding='utf-8').read()

def rep(old, new, count=1):
    global s
    assert old in s, "MISSING: " + old[:80]
    s = s.replace(old, new, count)

# --- new state fields ---
rep("var state := 0  # 0 countdown, 1 racing, 2 finished",
    "var state := 3  # 3 menu, 0 countdown, 1 racing, 2 finished\nvar menu: Control\nvar cam_mode := 0\nvar quality := \"med\"\nvar menu_t := 0.0")

# --- _ready: menu + quality ---
rep("""	hud = HUD.new()
	add_child(hud)
	hud.setup_map(track)
	_snap_camera()""",
"""	hud = HUD.new()
	add_child(hud)
	hud.setup_map(track)
	hud.visible = false
	_build_menu()
	apply_quality(GS.quality)
	_snap_camera()""")

# --- physics: freeze in menu ---
rep("""func _physics_process(delta: float) -> void:
	if state == 0:""",
"""func _physics_process(delta: float) -> void:
	if state == 3:
		return
	if state == 0:""")

# --- process: menu branch, camera modes, audio ---
rep("""func _process(delta: float) -> void:
	for i in cars.size():
		cars[i].apply_visual()""",
"""func _process(delta: float) -> void:
	for i in cars.size():
		cars[i].apply_visual()
	if state == 3:
		menu_t += delta
		var c0 := cars[0]
		var ang := menu_t * 0.22
		var r := 11.0
		cam.position = Vector3(c0.pos.x + sin(ang) * r, 3.4 + sin(menu_t * 0.5) * 0.5, c0.pos.z + cos(ang) * r)
		cam.look_at(Vector3(c0.pos.x, 1.1, c0.pos.z), Vector3.UP)
		Audio.active = false
		return""")

# --- camera modes inside process: replace the chase block ---
rep("""	var c := cars[0]
	var f := Vector3(sin(c.yaw), 0, cos(c.yaw))
	var desired := Vector3(c.pos.x, 3.7, c.pos.z) - f * 9.4
	var k := 1.0 - exp(-delta * 6.5)
	cam.position = cam.position.lerp(desired, k)""",
"""	var c := cars[0]
	var f := Vector3(sin(c.yaw), 0, cos(c.yaw))
	if cam_mode == 2:
		cam.position = Vector3(c.pos.x, 1.18, c.pos.z) + f * 1.35
	else:
		var back := 13.5 if cam_mode == 1 else 9.4
		var up := 5.4 if cam_mode == 1 else 3.7
		var desired := Vector3(c.pos.x, up, c.pos.z) - f * back
		var k := 1.0 - exp(-delta * 6.5)
		cam.position = cam.position.lerp(desired, k)""")

rep("""	var look := Vector3(c.pos.x, 1.35, c.pos.z) + f * 7.5
	cam_look = cam_look.lerp(look, 1.0 - exp(-delta * 9.0))""",
"""	var look := Vector3(c.pos.x, 1.35, c.pos.z) + f * (24.0 if cam_mode == 2 else 7.5)
	cam_look = cam_look.lerp(look, 1.0 - exp(-delta * (30.0 if cam_mode == 2 else 9.0)))""")

# --- audio + brake lights at end of _process ---
rep("""	hud.player_dot = c.pos""",
"""	Audio.rpm = clampf(absf(c.v_long) / 55.0, 0.0, 1.0)
	Audio.throttle = _read_input(0).get("throttle", 0.0)
	Audio.active = state == 1
	if c.brake_mat:
		var braking: bool = state == 1 and _read_input(0).get("brake", 0.0) > 0.0
		c.brake_mat.emission_energy_multiplier = 4.5 if braking else 1.2
	hud.player_dot = c.pos""")

# --- menu / quality / camera functions appended ---
s += """

func _build_menu() -> void:
	menu = Control.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.04, 0.06, 0.82)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(bg)

	var title := Label.new()
	title.text = "STREET"
	title.add_theme_font_size_override("font_size", 96)
	title.add_theme_color_override("font_color", Color(1.0, 0.72, 0.25))
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	title.add_theme_constant_override("outline_size", 10)
	title.position = Vector2(80, 92)
	menu.add_child(title)

	var title2 := Label.new()
	title2.text = "RIVALS"
	title2.add_theme_font_size_override("font_size", 96)
	title2.add_theme_color_override("font_color", Color(1, 1, 1))
	title2.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	title2.add_theme_constant_override("outline_size", 10)
	title2.position = Vector2(80, 168)
	menu.add_child(title2)

	var tag := Label.new()
	tag.text = "RACE WITH YOUR CREW. OWN THE STREETS."
	tag.add_theme_font_size_override("font_size", 16)
	tag.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	tag.position = Vector2(84, 274)
	menu.add_child(tag)

	var play := Button.new()
	play.text = "PLAY"
	play.position = Vector2(84, 330)
	play.size = Vector2(300, 74)
	play.add_theme_font_size_override("font_size", 30)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 0.68, 0.18)
	sb.set_corner_radius_all(14)
	play.add_theme_stylebox_override("normal", sb)
	var sbp := sb.duplicate()
	sbp.bg_color = Color(1.0, 0.82, 0.45)
	play.add_theme_stylebox_override("pressed", sbp)
	play.add_theme_stylebox_override("hover", sb)
	play.add_theme_color_override("font_color", Color(0.12, 0.08, 0.03))
	play.pressed.connect(_on_play)
	menu.add_child(play)

	var rec := Label.new()
	rec.name = "Record"
	var best := GS.best_lap
	rec.text = "BEST LAP  " + (fmt_time(best) if best > 0.0 else "--:--.---")
	rec.add_theme_font_size_override("font_size", 20)
	rec.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	rec.position = Vector2(84, 430)
	menu.add_child(rec)

	var qrow := HBoxContainer.new()
	qrow.position = Vector2(84, 476)
	qrow.add_theme_constant_override("separation", 8)
	menu.add_child(qrow)
	var qlabel := Label.new()
	qlabel.text = "GRAPHICS"
	qlabel.add_theme_font_size_override("font_size", 14)
	qlabel.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
	qlabel.custom_minimum_size = Vector2(90, 34)
	qrow.add_child(qlabel)
	for q in ["low", "med", "high"]:
		var b := Button.new()
		b.text = q.to_upper()
		b.custom_minimum_size = Vector2(78, 34)
		b.add_theme_font_size_override("font_size", 14)
		var qsb := StyleBoxFlat.new()
		qsb.bg_color = Color(1.0, 0.68, 0.18) if q == GS.quality else Color(1, 1, 1, 0.1)
		qsb.set_corner_radius_all(8)
		b.add_theme_stylebox_override("normal", qsb)
		b.add_theme_stylebox_override("hover", qsb)
		b.add_theme_stylebox_override("pressed", qsb)
		b.add_theme_color_override("font_color", Color(0.1, 0.07, 0.02) if q == GS.quality else Color(1, 1, 1, 0.75))
		b.pressed.connect(func() -> void: _on_quality(q))
		qrow.add_child(b)

	var hint := Label.new()
	hint.text = "TOUCH: arrows to steer, GAS / BRK.  KEYBOARD: WASD / arrows, SPACE handbrake, R reset, C camera."
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.35))
	hint.position = Vector2(84, 560)
	menu.add_child(hint)

	var ver := Label.new()
	ver.text = "v" + GS.version
	ver.add_theme_font_size_override("font_size", 12)
	ver.add_theme_color_override("font_color", Color(1, 1, 1, 0.25))
	ver.position = Vector2(1180, 690)
	menu.add_child(ver)

	hud.add_child(menu)


func fmt_time(sec: float) -> String:
	if sec <= 0.0:
		return "--:--.---"
	var m := int(sec / 60.0)
	var s := int(fmod(sec, 60.0))
	var ms := int(fmod(sec, 1.0) * 1000.0)
	return "%d:%02d.%03d" % [m, s, ms]


func _on_play() -> void:
	Audio.ui_click()
	_start_race()


func _on_quality(q: String) -> void:
	GS.quality = q
	GS.save()
	apply_quality(q)
	Audio.ui_click()
	_build_menu_again()


func _build_menu_again() -> void:
	if menu:
		menu.queue_free()
		menu = null
	_build_menu()


func _start_race() -> void:
	if menu:
		menu.visible = false
	for i in cars.size():
		var pose := track.grid_pose(i)
		cars[i].reset_at(pose["pos"], pose["yaw"])
		var pr := track.project(cars[i].pos, track.count - 1)
		car_s[i] = pr["s"]
		car_prev_s[i] = pr["s"]
		car_hint[i] = pr["i"]
		car_lap[i] = 1
		car_cp[i] = 0
		car_lap_start[i] = 0.0
		car_times[i] = []
		car_best[i] = INF
		car_done[i] = false
		car_total[i] = 0.0
		stuck_t[i] = 0.0
	sim_time = 0.0
	countdown = 3.6
	state = 0
	hud.visible = true
	if results_label:
		results_label.visible = false
	_snap_camera()


func apply_quality(q: String) -> void:
	quality = q
	var sun := _find_sun()
	var vp := get_viewport()
	match q:
		"low":
			vp.msaa_3d = Viewport.MSAA_DISABLED
			if sun: sun.shadow_enabled = false
		"med":
			vp.msaa_3d = Viewport.MSAA_2X
			if sun: sun.shadow_enabled = true
		_:
			vp.msaa_3d = Viewport.MSAA_4X
			if sun: sun.shadow_enabled = true
	if sun:
		sun.directional_shadow_max_distance = 90.0 if q == "high" else 60.0


func _find_sun() -> DirectionalLight3D:
	for c in get_children():
		if c is DirectionalLight3D:
			return c
	return null


func cycle_camera() -> void:
	cam_mode = (cam_mode + 1) % 3
	Audio.ui_click()
	hud.countdown_label.text = ["CHASE CAM", "FAR CAM", "HOOD CAM"][cam_mode]
	hud.countdown_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	var t := get_tree().create_timer(1.1)
	t.timeout.connect(func() -> void: hud.countdown_label.text = "")
"""

# keyboard C cycles camera, and restart from results goes back to menu
rep("""	if event is InputEventKey and event.pressed and event.keycode == KEY_R:
		_reset_car(0)""",
"""	if event is InputEventKey and event.pressed and event.keycode == KEY_R:
		_reset_car(0)
	if event is InputEventKey and event.pressed and event.keycode == KEY_C:
		cycle_camera()""")

rep("""	if state == 2 and event is InputEventScreenTouch and event.pressed:
		get_tree().reload_current_scene()""",
"""	if state == 2 and event is InputEventScreenTouch and event.pressed:
		get_tree().reload_current_scene()
	if state == 2 and event is InputEventKey and event.pressed and event.keycode == KEY_ENTER:
		get_tree().reload_current_scene()""")

# record best lap in game state when player finishes a lap
rep("""						if i == 0:
							print("LAP %d: %.2fs" % [car_lap[i] - 1, lt])""",
"""						if i == 0:
							print("LAP %d: %.2fs" % [car_lap[i] - 1, lt])
							GS.record_lap(lt)""")

open(p, 'w', encoding='utf-8').write(s)
print("main.gd patched, lines:", len(s.splitlines()))
