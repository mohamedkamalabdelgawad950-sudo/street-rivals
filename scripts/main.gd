extends Node3D

const LAPS := 3
const CPS := [0.25, 0.5, 0.75, 0.0]
const FIXED := 1.0 / 120.0
const COLORS := [Color(1.0, 0.54, 0.12), Color(0.23, 0.82, 1.0), Color(0.85, 0.23, 0.29), Color(0.95, 0.88, 0.29)]

# headless test settings
const MAX_TEST_SIM_SECONDS := 1800.0   # a 3-lap race takes ~215 s; this is a failure guard
const REPLAY_STEPS := 1200             # 10 s of sim at 120 Hz
const REPLAY_SNAPSHOT_EVERY := 6       # a 20 Hz snapshot stream
const REPLAY_SPLIT := 300              # step where B starts, once the steering lag is non-zero
const REPLAY_EXACT_TOLERANCE := 1e-9   # metres, full state free-run from the first snapshot
const LOCAL_PEER_ID := 1               # single player / host placeholder peer id

var track: Track
var cars: Array[Car] = []
var drivers: Array = []          # AIDriver or null
var car_lap: Array[int] = []
var car_cp: Array[int] = []
var car_prev_s: Array[float] = []
var car_s: Array[float] = []
var car_hint: Array[int] = []
var car_lap_start: Array[float] = []
var car_times: Array = []
var car_best: Array[float] = []
var car_done: Array[bool] = []
var car_total: Array[float] = []
var car_place: Array[int] = []
var stuck_t: Array[float] = []

# --- which car this process drives ---
var local_index := 0            # index into cars[] that this process controls
var local_peer_id := LOCAL_PEER_ID
var peer_to_car := {}           # peer id -> cars[] index; single player: {LOCAL_PEER_ID: 0}
var _test_snapshot_mode := false

var cam: Camera3D
var hud: HUD
var state := 3  # 3 menu, 0 countdown, 1 racing, 2 finished
var menu: Control
var cam_mode := 0
var quality := "med"
var menu_t := 0.0
var countdown := 3.6
var sim_time := 0.0
var race_time := 0.0
var acc := 0.0
var test_mode := false
var finished_at := 0.0
var results_label: Label
var shake := 0.0
var shot_mode := false
var shot_t := 0.0
var cam_look := Vector3.ZERO


func _ready() -> void:
	test_mode = "--test" in OS.get_cmdline_user_args()
	_test_snapshot_mode = "--test-snapshot" in OS.get_cmdline_user_args()
	shot_mode = "--shot" in OS.get_cmdline_user_args()
	if _test_snapshot_mode:
		_run_snapshot_replay_test()
		return
	_assign_local_player()
	track = Track.new(1000)
	_build_environment()
	add_child(track.build_road())
	add_child(track.build_kerbs())
	add_child(track.build_walls())
	add_child(track.build_dashes())
	_build_props()
	_build_start()
	_build_cars()
	_build_camera()
	hud = HUD.new()
	add_child(hud)
	hud.setup_map(track)
	hud.visible = false
	_build_menu()
	apply_quality(GS.quality)
	_snap_camera()
	if test_mode:
		print("TEST: track_len=%.1f cars=%d laps=%d" % [track.total, cars.size(), LAPS])
		_run_headless_race()


func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.16, 0.24, 0.42)
	sm.sky_horizon_color = Color(0.72, 0.62, 0.55)
	sm.ground_bottom_color = Color(0.04, 0.05, 0.07)
	sm.ground_horizon_color = Color(0.4, 0.36, 0.34)
	sm.sun_angle_max = 25.0
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.7
	env.fog_enabled = true
	env.fog_light_color = Color(0.13, 0.15, 0.2)
	env.fog_density = 0.004
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, -35, 0)
	sun.light_color = Color(1.0, 0.95, 0.9)
	sun.light_energy = 2.4
	sun.shadow_enabled = false
	sun.directional_shadow_max_distance = 120.0
	add_child(sun)

	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(4000, 4000)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.10, 0.13, 0.11)
	gm.roughness = 1.0
	ground.material_override = gm
	ground.position.y = -0.04
	add_child(ground)


func _build_props() -> void:
	# buildings
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var box := BoxMesh.new()
	box.size = Vector3(1, 1, 1)
	mm.mesh = box
	var maxb := 140
	mm.instance_count = maxb
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var placed := 0
	var guard := 0
	while placed < maxb and guard < maxb * 40:
		guard += 1
		var s := rng.randf()
		var side := 1.0 if rng.randf() > 0.5 else -1.0
		var lat := side * (Track.WALL_OFF + 14.0 + rng.randf() * 150.0)
		var p := track.point_at(s, lat)
		var near := track.project_global(p)
		if absf(near["lat"]) < Track.WALL_OFF + 10.0:
			continue
		var w := 8.0 + rng.randf() * 20.0
		var dp := 8.0 + rng.randf() * 20.0
		var h := 6.0 + pow(rng.randf(), 2.0) * 60.0
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(w, h, dp))
		mm.set_instance_transform(placed, Transform3D(basis, Vector3(p.x, h * 0.5, p.z)))
		var c := Color.from_hsv(0.58 + rng.randf() * 0.06, 0.1, 0.25 + rng.randf() * 0.2)
		mm.set_instance_color(placed, c)
		placed += 1
	mm.instance_count = placed
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var bm := StandardMaterial3D.new()
	bm.vertex_color_use_as_albedo = true
	bm.albedo_texture = GameTextures.windows()
	bm.emission_enabled = true
	bm.emission_texture = GameTextures.windows()
	bm.emission_energy_multiplier = 1.5
	bm.uv1_scale = Vector3(2.0, 6.0, 1.0)
	bm.roughness = 0.8
	mmi.material_override = bm
	add_child(mmi)

	# street lamps
	var lamps := Node3D.new()
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.09
	pole_mesh.bottom_radius = 0.12
	pole_mesh.height = 7.0
	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color(0.17, 0.18, 0.2)
	pole_mat.metallic = 0.6
	var head_mesh := BoxMesh.new()
	head_mesh.size = Vector3(1.5, 0.22, 0.5)
	var head_mat := StandardMaterial3D.new()
	head_mat.albedo_color = Color(1, 0.94, 0.8)
	head_mat.emission_enabled = true
	head_mat.emission = Color(1, 0.8, 0.5)
	head_mat.emission_energy_multiplier = 2.0
	var n := int(track.total / 42.0)
	for i in n:
		for side in [-1.0, 1.0]:
			var idx := track.sample_at_s((i * 42.0 + (21.0 if side > 0.0 else 0.0)) / track.total)
			var base: Vector3 = track.pts[idx] + track.nors[idx] * side * (Track.WALL_OFF + 1.1)
			var pole := MeshInstance3D.new()
			pole.mesh = pole_mesh
			pole.material_override = pole_mat
			pole.position = base + Vector3(0, 3.5, 0)
			lamps.add_child(pole)
			var head := MeshInstance3D.new()
			head.mesh = head_mesh
			head.material_override = head_mat
			head.position = base + Vector3(0, 7.05, 0) - track.nors[idx] * side * 0.8
			head.rotation.y = atan2(track.tans[idx].x, track.tans[idx].z)
			lamps.add_child(head)
	add_child(lamps)


func _build_start() -> void:
	var idx := 0
	var base: Vector3 = track.pts[idx]
	var yaw := atan2(track.tans[idx].x, track.tans[idx].z)
	var g := Node3D.new()
	g.position = base
	g.rotation.y = yaw
	add_child(g)

	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.1, 0.11, 0.13)
	dark.metallic = 0.6
	dark.roughness = 0.4
	for side in [-1.0, 1.0]:
		var p := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.7, 7.2, 0.7)
		p.mesh = bm
		p.material_override = dark
		p.position = Vector3(side * (Track.ROAD_HALF + 1.2), 3.6, 0)
		g.add_child(p)
	var beam := MeshInstance3D.new()
	var bbm := BoxMesh.new()
	bbm.size = Vector3(Track.ROAD_HALF * 2.0 + 3.4, 1.9, 0.5)
	beam.mesh = bbm
	beam.material_override = dark
	beam.position = Vector3(0, 7.0, 0)
	g.add_child(beam)

	var lbl := Label3D.new()
	lbl.text = "STREET RIVALS"
	lbl.font_size = 96
	lbl.pixel_size = 0.008
	lbl.modulate = Color(1, 1, 1)
	lbl.outline_size = 0
	lbl.position = Vector3(0, 7.0, 0.3)
	lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	lbl.no_depth_test = false
	g.add_child(lbl)
	var lbl2 := lbl.duplicate() as Label3D
	lbl2.position = Vector3(0, 7.0, -0.3)
	lbl2.rotation.y = PI
	g.add_child(lbl2)

	# start line
	var line := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(Track.ROAD_HALF * 2.0, 3.4)
	line.mesh = qm
	line.rotation.x = -PI / 2.0
	line.rotation.y = 0.0
	line.position = Vector3(0, 0.02, 0)
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color(0.9, 0.9, 0.9)
	lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line.material_override = lm
	g.add_child(line)


func _build_cars() -> void:
	for i in 4:
		var pose := track.grid_pose(i)
		var c := Car.new()
		c.car_color = COLORS[i]
		c.build_visual()
		add_child(c)
		c.reset_at(pose["pos"], pose["yaw"])
		c.apply_visual()
		cars.append(c)
		drivers.append(null if i == local_index else AIDriver.new(track, [0.0, 0.96, 0.90, 0.85][i], [-0.0, -2.2, 2.2, 0.0][i]))
		var pr := track.project(c.pos, track.count - 1)
		car_lap.append(1)
		car_cp.append(0)
		car_prev_s.append(pr["s"])
		car_s.append(pr["s"])
		car_hint.append(pr["i"])
		car_lap_start.append(0.0)
		car_times.append([])
		car_best.append(INF)
		car_done.append(false)
		car_total.append(0.0)
		car_place.append(i + 1)
		stuck_t.append(0.0)
	if test_mode or shot_mode:
		drivers[local_index] = AIDriver.new(track, 0.95, 0.0)


## Sets which car this process drives and the peer -> car map. Single player:
## one peer, one car. Networking replaces this with the host's lobby assignment.
func _assign_local_player() -> void:
	local_index = 0
	peer_to_car.clear()
	peer_to_car[local_peer_id] = local_index


func local_car() -> Car:
	return cars[local_index]


func car_index_for_peer(id: int) -> int:
	return peer_to_car.get(id, -1)


func _build_camera() -> void:
	cam = Camera3D.new()
	cam.fov = 68.0
	cam.near = 0.3
	cam.far = 900.0
	add_child(cam)


func _snap_camera() -> void:
	var c := cars[local_index]
	var f := Vector3(sin(c.yaw), 0, cos(c.yaw))
	cam.position = Vector3(c.pos.x, 3.7, c.pos.z) - f * 9.4
	cam_look = Vector3(c.pos.x, 1.35, c.pos.z) + f * 7.5
	cam.look_at(cam_look, Vector3.UP)


func _read_input(idx: int) -> Dictionary:
	if idx < 0 or idx >= cars.size():
		return {}
	# Any car with a driver is driven by it, local or not. Previously only
	# index 0 was ever asked for control, so the three AI cars never moved.
	if drivers[idx] != null:
		return drivers[idx].control(cars[idx], car_s[idx], FIXED)
	if idx != local_index:
		return {}
	var throttle := 0.0
	var brake := 0.0
	var steer := 0.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or hud.touch["gas"]:
		throttle = 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or hud.touch["brake"]:
		brake = 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or hud.touch["left"]:
		steer -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or hud.touch["right"]:
		steer += 1.0
	return {"throttle": throttle, "brake": brake, "steer": steer}


func _physics_process(delta: float) -> void:
	if state == 3:
		return
	if state == 0:
		countdown -= delta
		if countdown <= 0.0:
			state = 1
			sim_time = 0.0
			for i in cars.size():
				car_lap_start[i] = 0.0
		return

	acc += delta
	var steps := 0
	while acc >= FIXED and steps < 16:
		acc -= FIXED
		steps += 1
		_step(FIXED)
	if steps >= 16:
		acc = 0.0


func _step(dt: float) -> void:
	if state == 1:
		sim_time += dt
	for i in cars.size():
		var c := cars[i]
		var ctrl := _read_input(i)
		if car_done[i]:
			c.update_car(dt, 0.0, 0.4, 0.0, false, 1.0)
			continue
		var pr := track.project(c.pos, car_hint[i])
		car_hint[i] = pr["i"]
		var lat := absf(pr["lat"])
		var grip := 1.0
		if lat > Track.ROAD_HALF + Track.KERB_W:
			grip = 0.55
		elif lat > Track.ROAD_HALF:
			grip = 0.82
		c.update_car(dt, ctrl.get("throttle", 0.0), ctrl.get("brake", 0.0), ctrl.get("steer", 0.0), false, grip)
		var pr2 := track.project(c.pos, car_hint[i])
		car_hint[i] = pr2["i"]
		var impact := c.hit_wall(pr2["lat"], Track.WALL_OFF - 1.0)
		if impact > 0.4 and i == local_index:
			shake = minf(1.0, shake + impact * 0.06)
		car_s[i] = pr2["s"]
		if drivers[i] != null:
			var v := absf(c.v_long)
			stuck_t[i] = stuck_t[i] + (dt if v < 2.0 else -dt * 0.5)
			if stuck_t[i] > 2.2:
				_reset_car(i)
				stuck_t[i] = 0.0
		# checkpoints
		if state == 1:
			var prev_s: float = car_prev_s[i]
			var cur_s: float = car_s[i]
			var ds := Track.delta_s(prev_s, cur_s)
			if ds > 0.0:
				var target: float = CPS[car_cp[i]]
				var dtar := Track.delta_s(prev_s, target)
				if dtar > 0.0 and dtar <= ds:
					if car_cp[i] == CPS.size() - 1:
						var lt := sim_time - car_lap_start[i]
						car_times[i].append(lt)
						car_best[i] = minf(car_best[i], lt)
						car_lap_start[i] = sim_time
						car_cp[i] = 0
						car_lap[i] += 1
						if i == local_index:
							print("LAP %d: %.2fs" % [car_lap[i] - 1, lt])
							GS.record_lap(lt)
						if car_lap[i] > LAPS:
							car_done[i] = true
							car_total[i] = sim_time
							if i == local_index and state == 1:
								_finish()
					else:
						car_cp[i] += 1
			car_prev_s[i] = cur_s
	_car_collisions()
	_update_places()


func _car_collisions() -> void:
	for i in cars.size():
		for j in range(i + 1, cars.size()):
			var a := cars[i]
			var b := cars[j]
			var d := Vector2(b.pos.x - a.pos.x, b.pos.z - a.pos.z)
			var dist := d.length()
			if dist > 0.001 and dist < 2.35:
				var push := (2.35 - dist) * 0.5
				var n := d / dist
				a.pos.x -= n.x * push
				a.pos.z -= n.y * push
				b.pos.x += n.x * push
				b.pos.z += n.y * push
				a.v_long *= 0.985
				b.v_long *= 0.985


func _update_places() -> void:
	var order: Array = []
	for i in cars.size():
		order.append(i)
	order.sort_custom(func(x, y):
		var ax: float = 999.0 if car_done[x] else float(car_lap[x]) + car_s[x]
		var ay: float = 999.0 if car_done[y] else float(car_lap[y]) + car_s[y]
		if car_done[x] and car_done[y]:
			return car_total[x] < car_total[y]
		return ax > ay)
	for k in order.size():
		car_place[order[k]] = k + 1


func _reset_car(i: int) -> void:
	var c := cars[i]
	var pr := track.project(c.pos, car_hint[i])
	var idx: int = pr["i"]
	c.reset_at(track.pts[idx], atan2(track.tans[idx].x, track.tans[idx].z))
	car_s[i] = track.ss[idx]
	car_hint[i] = idx
	if i == local_index:
		_snap_camera()


func _finish() -> void:
	state = 2
	finished_at = sim_time
	var place: int = car_place[local_index]
	var txt := "RACE COMPLETE\n%d%s PLACE\nBEST LAP %s\nTOTAL %s\n\nTAP TO RACE AGAIN" % [
		place, _suffix(place), hud.fmt_time(car_best[local_index] * 1000.0), hud.fmt_time(car_total[local_index] * 1000.0)]
	if test_mode:
		print("RESULT: place=%d best=%.2f total=%.2f times=%s" % [place, car_best[local_index], car_total[local_index], str(car_times[local_index])])
		print("TEST: done")
		get_tree().quit(0)
		return
	if results_label == null:
		results_label = Label.new()
		results_label.add_theme_font_size_override("font_size", 34)
		results_label.add_theme_color_override("font_color", Color(1, 1, 1))
		results_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		results_label.add_theme_constant_override("outline_size", 10)
		results_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		results_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		results_label.set_anchors_preset(Control.PRESET_FULL_RECT)
		results_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hud.add_child(results_label)
	results_label.text = txt
	results_label.visible = true


func _suffix(n: int) -> String:
	match n:
		1: return "ST"
		2: return "ND"
		3: return "RD"
		_: return "TH"


func _unhandled_input(event: InputEvent) -> void:
	if state == 2 and event is InputEventScreenTouch and event.pressed:
		get_tree().reload_current_scene()
	if state == 2 and event is InputEventKey and event.pressed and event.keycode == KEY_ENTER:
		get_tree().reload_current_scene()
	if event is InputEventKey and event.pressed and event.keycode == KEY_R:
		_reset_car(local_index)
	if event is InputEventKey and event.pressed and event.keycode == KEY_C:
		cycle_camera()


func _process(delta: float) -> void:
	if cars.is_empty():
		return
	for i in cars.size():
		cars[i].apply_visual()
	if state == 3:
		menu_t += delta
		var c0 := cars[local_index]
		var ang := menu_t * 0.22
		var r := 11.0
		cam.position = Vector3(c0.pos.x + sin(ang) * r, 3.4 + sin(menu_t * 0.5) * 0.5, c0.pos.z + cos(ang) * r)
		cam.look_at(Vector3(c0.pos.x, 1.1, c0.pos.z), Vector3.UP)
		Audio.active = false
		return

	var c := cars[local_index]
	var f := Vector3(sin(c.yaw), 0, cos(c.yaw))
	if cam_mode == 2:
		cam.position = Vector3(c.pos.x, 1.18, c.pos.z) + f * 1.35
	else:
		var back := 13.5 if cam_mode == 1 else 9.4
		var up := 5.4 if cam_mode == 1 else 3.7
		var desired := Vector3(c.pos.x, up, c.pos.z) - f * back
		var k := 1.0 - exp(-delta * 6.5)
		cam.position = cam.position.lerp(desired, k)
	if shake > 0.001:
		cam.position.x += randf_range(-1, 1) * shake * 0.3
		cam.position.y += randf_range(-1, 1) * shake * 0.2
		shake *= exp(-delta * 6.0)
	var look := Vector3(c.pos.x, 1.35, c.pos.z) + f * (24.0 if cam_mode == 2 else 7.5)
	cam_look = cam_look.lerp(look, 1.0 - exp(-delta * (30.0 if cam_mode == 2 else 9.0)))
	cam.look_at(cam_look, Vector3.UP)
	cam.fov = lerpf(cam.fov, 68.0 + minf(16.0, c.speed() * 0.24), minf(1.0, delta * 3.0))

	# HUD
	hud.speed_label.text = str(int(round(c.kmh())))
	hud.gear_label.text = "R" if c.v_long < -0.6 else ("N" if c.kmh() < 1.0 else str(mini(6, 1 + int(c.kmh() / 42.0))))
	hud.lap_label.text = "LAP %d/%d" % [mini(car_lap[local_index], LAPS), LAPS]
	var lap_ms := 0.0
	if state == 1:
		lap_ms = (sim_time - car_lap_start[local_index]) * 1000.0
	elif car_times[local_index].size() > 0:
		lap_ms = car_times[local_index][car_times[local_index].size() - 1] * 1000.0
	hud.time_label.text = hud.fmt_time(lap_ms)
	hud.best_label.text = "BEST " + hud.fmt_time(car_best[local_index] * 1000.0)
	hud.pos_label.text = "POS %d/%d" % [car_place[local_index], cars.size()]

	if state == 0:
		var n := int(ceil(countdown - 0.6))
		hud.countdown_label.text = "GO" if n <= 0 else str(n)
		hud.countdown_label.add_theme_color_override("font_color", Color(0.5, 1.0, 0.6) if n <= 0 else Color(1.0, 0.7, 0.23))
	else:
		hud.countdown_label.text = ""

	Audio.rpm = clampf(absf(c.v_long) / 55.0, 0.0, 1.0)
	Audio.throttle = _read_input(local_index).get("throttle", 0.0)
	Audio.active = state == 1
	if c.brake_mat:
		var braking: bool = state == 1 and _read_input(local_index).get("brake", 0.0) > 0.0
		c.brake_mat.emission_energy_multiplier = 4.5 if braking else 1.2
	hud.player_dot = c.pos
	hud.cars_dots.clear()
	for i in cars.size():
		if i == local_index:
			continue
		hud.cars_dots.append(cars[i].pos)
	hud.minimap.queue_redraw()

	if shot_mode:
		shot_t += delta
		if int(shot_t * 60.0) % 60 == 0:
			print("DBG t=%.2f carpos=%s yaw=%.2f campos=%s" % [shot_t, str(c.pos), c.yaw, str(cam.position)])
		if shot_t > 2.2:
			var img := get_viewport().get_texture().get_image()
			var shot_path := "user://sr_shot.png"
			var err := img.save_png(shot_path)
			if err != OK:
				printerr("SHOT save failed (%d) at %s" % [err, ProjectSettings.globalize_path(shot_path)])
			else:
				print("SHOT saved %s" % ProjectSettings.globalize_path(shot_path))
			get_tree().quit(0)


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

# ---------------------------------------------------------------------------
# Input release on focus loss
# ---------------------------------------------------------------------------

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_release_inputs()


## hud.gd sets a touch flag on button_down and clears it on button_up. If the
## app loses focus while a finger is down (call, notification shade, app
## switch), button_up never arrives and the throttle stays at 1.0 on resume.
## The game loop owns this, so it clears the flags here; the tidier fix is a
## release_all() on the HUD, which needs a one-line change in hud.gd.
func _release_inputs() -> void:
	if hud == null:
		return
	for k in hud.touch.keys():
		hud.touch[k] = false


# ---------------------------------------------------------------------------
# Headless tests. Both quit with a non-zero exit status on failure.
#   godot --headless --path . scenes/Main.tscn -- --test
#   godot --headless --path . scenes/Main.tscn -- --test-snapshot
# ---------------------------------------------------------------------------

## Deterministic three-lap race. Steps the fixed simulation directly instead of
## accumulating frame deltas, so the outcome does not depend on frame timing
## (the old --test path did: two runs of the same build produced different lap
## times because the accumulator drops time after 16 catch-up steps).
func _run_headless_race() -> void:
	_start_race()
	state = 1                       # skip the countdown, it is presentation only
	sim_time = 0.0
	for i in cars.size():
		car_lap_start[i] = 0.0
	var max_steps := int(MAX_TEST_SIM_SECONDS / FIXED)
	var steps := 0
	while state != 2 and steps < max_steps:
		_step(FIXED)
		steps += 1
	if state != 2:
		printerr("TEST FAIL: race did not finish in %.0f sim-seconds (%d steps) lap=%d cp=%d s=%.1f" % [
			MAX_TEST_SIM_SECONDS, steps, car_lap[local_index], car_cp[local_index], car_s[local_index]])
		get_tree().quit(1)
		return
	print("TEST: steps=%d sim=%.4f cars=%d" % [steps, sim_time, cars.size()])
	print("TEST PASS: %d laps, fingerprint=%s" % [LAPS, _fingerprint()])
	get_tree().quit(0)


## Every car's final position, printed so two runs can be compared exactly.
func _fingerprint() -> String:
	var parts := PackedStringArray()
	for i in cars.size():
		parts.append("%d:%.4f,%.4f,%.4f" % [i, cars[i].pos.x, cars[i].pos.z, cars[i].yaw])
	return " ".join(parts)


## Proves the snapshot boundary is complete.
##   A  state at step 0, then free-run to the end    must be bit-exact
##   B  state at step 300 without steer_angle        drift proves it is real state
##   C  20 Hz snapshots, last control held between   the drift a client sees
##   D  max displacement per 50 ms snapshot          the interpolation budget
func _run_snapshot_replay_test() -> void:
	var snaps: Array[Dictionary] = []
	var ctls: Array[Dictionary] = []
	var ref := Car.new()
	ref.reset_at(Vector3.ZERO, 0.0)
	# snaps[i] is the state before control i is applied, so a replay that applies
	# snaps[i] and steps with ctls[i] must land exactly on snaps[i + 1].
	for i in REPLAY_STEPS:
		var ctl := _scripted_control(float(i) * FIXED)
		ctls.append(ctl)
		snaps.append(ref.snapshot())
		ref.update_car(FIXED, ctl["throttle"], ctl["brake"], ctl["steer"], ctl["handbrake"], ctl["grip"])
	snaps.append(ref.snapshot())
	ref.free()

	# A: free-run the whole stream from the first snapshot. Bit-exact means the
	# seven fields plus the controls determine the trajectory, with no hidden
	# state left behind in the node.
	var full := Car.new()
	full.apply_snapshot(snaps[0])
	var err_full := 0.0
	for i in REPLAY_STEPS:
		var ctl: Dictionary = ctls[i]
		full.update_car(FIXED, ctl["throttle"], ctl["brake"], ctl["steer"], ctl["handbrake"], ctl["grip"])
		var want: Dictionary = snaps[i + 1]
		err_full = maxf(err_full, full.pos.distance_to(Vector3(want["x"], 0.0, want["z"])))
	full.free()

	# B: the same state at REPLAY_SPLIT, with steer_angle left out, then free-run
	# to the end. This is what a peer gets if the snapshot drops the steering lag.
	var part := Car.new()
	var s_part := snaps[REPLAY_SPLIT].duplicate()
	s_part.erase("steer_angle")
	part.apply_snapshot(s_part)
	var err_no_steer := 0.0
	for i in range(REPLAY_SPLIT, REPLAY_STEPS):
		var ctl: Dictionary = ctls[i]
		part.update_car(FIXED, ctl["throttle"], ctl["brake"], ctl["steer"], ctl["handbrake"], ctl["grip"])
		var want: Dictionary = snaps[i + 1]
		err_no_steer = maxf(err_no_steer, part.pos.distance_to(Vector3(want["x"], 0.0, want["z"])))
	part.free()

	# C: re-sync from a 20 Hz snapshot stream and hold the last control between,
	# which is what a client without prediction does.
	var stream := Car.new()
	var held: Dictionary = ctls[0]
	var err_stream := 0.0
	var err_stream_step := -1
	var max_disp := 0.0
	for i in REPLAY_STEPS:
		if i % REPLAY_SNAPSHOT_EVERY == 0:
			stream.apply_snapshot(snaps[i])
			held = ctls[i]
		stream.update_car(FIXED, held["throttle"], held["brake"], held["steer"], held["handbrake"], held["grip"])
		var want: Dictionary = snaps[i + 1]
		var e_stream := stream.pos.distance_to(Vector3(want["x"], 0.0, want["z"]))
		if e_stream > err_stream:
			err_stream = e_stream
			err_stream_step = i + 1
		var prev: Dictionary = snaps[i]
		max_disp = maxf(max_disp, Vector2(prev["x"] - want["x"], prev["z"] - want["z"]).length())
	stream.free()

	print("TEST: replay steps=%d dt=%.6f snapshot_hz=%d" % [REPLAY_STEPS, FIXED, int(120.0 / REPLAY_SNAPSHOT_EVERY)])
	print("TEST: A full state, free-run from step 0: max_error=%.9f m (tolerance %.9f)" % [err_full, REPLAY_EXACT_TOLERANCE])
	print("TEST: B state at step %d (steer_angle=%.4f rad) with steer_angle dropped: max_error=%.4f m" % [REPLAY_SPLIT, snaps[REPLAY_SPLIT]["steer_angle"], err_no_steer])
	print("TEST: C 20 Hz snapshots, control held between: max_error=%.4f m at step %d" % [err_stream, err_stream_step])
	print("TEST: D max displacement per snapshot interval: %.4f m" % max_disp)
	if err_full <= REPLAY_EXACT_TOLERANCE and err_no_steer > 0.001:
		print("TEST PASS: snapshot boundary complete (A exact, B proves steer_angle is state)")
		get_tree().quit(0)
	else:
		printerr("TEST FAIL: A=%.9f m (must be <= %.9f) B=%.4f m (must be > 0.001)" % [err_full, REPLAY_EXACT_TOLERANCE, err_no_steer])
		get_tree().quit(1)


## Deterministic input for the replay test: no randomness, identical every run.
func _scripted_control(t: float) -> Dictionary:
	# A hard turn from a standing start first: at low speed the lateral model is
	# not saturated, which is where the steering filter is visible. Then it
	# accelerates, brakes, and pulls the handbrake on a low-grip surface.
	var throttle := 0.55 if t < 3.0 else 1.0
	var brake := 1.0 if (t > 8.0 and t < 8.6) else 0.0
	var steer := clampf(t * 1.2, -1.0, 1.0) if t < 0.8 else 0.9 * sin((t - 0.8) * 1.4)
	return {
		"throttle": throttle,
		"brake": brake,
		"steer": clampf(steer, -1.0, 1.0),
		"handbrake": t > 9.5,
		"grip": 0.82 if (t > 5.0 and t < 6.0) else 1.0,
	}
