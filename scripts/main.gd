extends Node3D

const LAPS := 3
const CPS := [0.25, 0.5, 0.75, 0.0]
const FIXED := 1.0 / 120.0
const TrafficMesh = preload("res://scripts/traffic_mesh.gd")
const BUILD_NUM := 66
const VERSION_URL := "https://mohamedkamalabdelgawad950-sudo.github.io/street-rivals/version.json"
const PLAYER_RED := Color(0.72, 0.03, 0.04)
const COLORS := [Color(1.0, 0.54, 0.12), Color(0.23, 0.82, 1.0), Color(0.85, 0.23, 0.29), Color(0.95, 0.88, 0.29)]

# headless test settings
const MAX_TEST_SIM_SECONDS := 1800.0   # a 3-lap race takes ~215 s; this is a failure guard
const REPLAY_STEPS := 1200             # 10 s of sim at 120 Hz
const REPLAY_SNAPSHOT_EVERY := 6       # a 20 Hz snapshot stream
const REPLAY_SPLIT := 300              # step where B starts, once the steering lag is non-zero
const REPLAY_EXACT_TOLERANCE := 1e-9   # metres, full state free-run from the first snapshot
const LOCAL_PEER_ID := 1               # single player / host placeholder peer id
var sea_side := 1.0                    # corniche side: away from the loop centre

var track: Track
var cars: Array[Car] = []
var drivers: Array = []          # AIDriver or null
var car_lap: Array[int] = []
var car_cp: Array[int] = []
var car_prev_s: Array[float] = [] # car_s from the previous step, also normalised 0..1
var car_s: Array[float] = []     # arc position along the loop, normalised 0..1 (not metres)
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
var _aerial := false
var _sign_slots: Array = []
var _drift_off := Vector3.ZERO
var traffic: Array = []
var _crash_n: Array = []
var _topspeed := false
var _dbg_n := 0
var _crashtest := 0.0
var _traffictest := false

# --- LAN session (net/) ---
var net: NetSession
var lobby: NetLobby
var interp := SnapshotBuffer.new()
var car_input: Array = []       # per car index: last control received from that car's peer
var car_is_remote: Array[bool] = []   # true when a remote peer owns that car
var _net_steps := 0
var _net_test_host := false
var _net_test_client := ""
var _net_speed := 1.0
var _net_t := 0.0
var _net_start_ms := 0
var _net_end_t := 0.0
var _snap_count := 0
var _net_booted := false
var _net_failed := false
var _net_all_done_ms := 0
var _render_log := 0
var _disc_reported := false
var _test_autopilot: AIDriver
var _test_hint := 0

var cam: Camera3D
var hud: HUD
var ui: CanvasLayer
var _fx_layer: CanvasLayer
var _fx_rect: ColorRect
var _fx_mat: ShaderMaterial
var _probe: ReflectionProbe
var _probe_t := 0.0
var _chasecam := false
var _prev_thr := 0.0
var _upd_label: Label
var _upd_btn: Button
var _upd_seen := -1
var drift_score := 0.0
var drift_mult := 1.0
var drift_idle := 9.0
var back_btn: Button
var state := 3  # 3 menu, 0 countdown, 1 racing, 2 finished
var map_kind := "coast"
var near_tree_idx := 0
var _sea_mat: ShaderMaterial = null
var cam_locked := false
var _perf_done := false
var _perf_frames := 0
var menu: Control
var cam_mode := 0
var quality := "med"
var menu_t := 0.0
var countdown := 2.2
var sim_time := 0.0
var race_time := 0.0
var acc := 0.0
var test_mode := false
var band_dbg := false
var sign_cam := false
var no_ground := false
var finished_at := 0.0
var results_label: Label
var shake := 0.0
var _shake_t := 0.0
var shot_mode := false
var _touchtest := false
var _tt_t := 0.0
var _tt_phase := 0
var _tt_btns: Array = []
var shot_t := 0.0
var cam_look := Vector3.ZERO
var cam_yaw := 0.0
var cam_roll := 0.0
var _cam_lag := 0.0
var _prev_vlong := 0.0
var _max_roll := 0.0


func _ready() -> void:
	test_mode = "--test" in OS.get_cmdline_user_args()
	band_dbg = "--bandtest" in OS.get_cmdline_user_args()
	sign_cam = "--signcam" in OS.get_cmdline_user_args()
	no_ground = "--noground" in OS.get_cmdline_user_args()
	_test_snapshot_mode = "--test-snapshot" in OS.get_cmdline_user_args()
	shot_mode = "--shot" in OS.get_cmdline_user_args()
	_aerial = "--aerial" in OS.get_cmdline_user_args()
	_topspeed = "--topspeed" in OS.get_cmdline_user_args()
	_traffictest = "--traffictest" in OS.get_cmdline_user_args()
	if "--crash-left" in OS.get_cmdline_user_args():
		_crashtest = 1.0
	if "--crash-right" in OS.get_cmdline_user_args():
		_crashtest = -1.0
	_touchtest = "--touchtest" in OS.get_cmdline_user_args()
	if _test_snapshot_mode:
		_run_snapshot_replay_test()
		return
	_read_net_args()
	_setup_net()
	_assign_local_player()
	map_kind = "mountain" if GS.selected_map == 1 else "coast"
	if "--map2" in OS.get_cmdline_user_args():
		map_kind = "mountain"
	track = Track.new(1000, map_kind)
	print("MAP: kind=%s total=%.1f" % [map_kind, track.total])
	_compute_sea_side()
	_build_environment()
	var road_node := track.build_road()
	add_child(road_node)
	if map_kind == "mountain":
		var rm := road_node.material_override
		if rm is StandardMaterial3D:
			rm.albedo_color = Color(0.10, 0.105, 0.125)
			rm.roughness = 0.85
			rm.metallic = 0.0
			rm.metallic_specular = 0.25
			rm.clearcoat_enabled = true
			rm.clearcoat = 0.55
			rm.clearcoat_roughness = 0.04
			print("ROADMAT: albedo=%s tex=%s" % [rm.albedo_color, rm.albedo_texture])
	if map_kind == "mountain":
		for side in [-1.0, 1.0]:
			add_child(_terrain_ribbon(side * Track.ROAD_HALF, side * (Track.ROAD_HALF + Track.KERB_W), 0.06, 0.06, Color(0.55, 0.55, 0.56)))
	else:
		add_child(track.build_kerbs())
	add_child(track.build_dashes())
	if map_kind == "mountain":
		_build_mountain()
	else:
		add_child(track.build_walls())
		_build_props()
		_build_shop_signs(_sign_slots)
	_build_start()
	_build_cars()
	_build_traffic()
	_build_camera()
	hud = HUD.new()
	add_child(hud)
	hud.setup_map(track)
	hud.visible = false
	ui = CanvasLayer.new()
	ui.name = "UI"
	add_child(ui)
	# update check: a tiny version.json on the same site. Nothing is downloaded
	# or installed without the player tapping the button.
	_upd_label = Label.new()
	_upd_label.text = ""
	_upd_label.add_theme_font_size_override("font_size", 18)
	_upd_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.35))
	_upd_label.position = Vector2(420, 84)
	_upd_label.size = Vector2(420, 26)
	_upd_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_upd_label.visible = false
	ui.add_child(_upd_label)
	_upd_btn = Button.new()
	_upd_btn.text = "UPDATE"
	_upd_btn.position = Vector2(560, 112)
	_upd_btn.size = Vector2(160, 44)
	_upd_btn.add_theme_font_size_override("font_size", 20)
	_upd_btn.visible = false
	_upd_btn.pressed.connect(_on_update_pressed)
	ui.add_child(_upd_btn)
	_check_version()

	# speed lines + edge blur (plan item 4). Sits under the HUD, off at LOW.
	_fx_layer = CanvasLayer.new()
	_fx_layer.name = "SpeedFX"
	_fx_layer.layer = 0
	add_child(_fx_layer)
	_fx_rect = ColorRect.new()
	_fx_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fx_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx_mat = ShaderMaterial.new()
	_fx_mat.shader = load("res://shaders/speed_fx.gdshader")
	_fx_rect.material = _fx_mat
	_fx_layer.add_child(_fx_rect)
	# a small probe around the player car so the clearcoat has something to
	# reflect that is not just the sky (plan item 10)
	_probe = ReflectionProbe.new()
	_probe.size = Vector3(16, 8, 16)
	_probe.intensity = 1.0
	_probe.max_distance = 90.0
	_probe.update_mode = ReflectionProbe.UPDATE_ONCE
	add_child(_probe)
	_build_menu()
	_setup_lobby()
	apply_quality(GS.quality)
	_snap_camera()
	if shot_mode:
		# frame-capture run: start the race immediately, AI drives car 0
		_start_race()
		# frame capture starts racing at once: the countdown would waste the
		# whole capture sitting on the grid
		state = 1
		countdown = 0.0
		_snap_camera()
	if _aerial:
		var c0: Car = cars[local_index]
		var f0 := Vector3(sin(c0.yaw), 0, cos(c0.yaw))
		cam.position = Vector3(c0.pos.x, 0, c0.pos.z) - f0 * 55.0 + Vector3(0, 62.0, 0)
		cam.look_at(Vector3(c0.pos.x, 0, c0.pos.z) + f0 * 55.0 + Vector3(0, 0, 0), Vector3.UP)
	if "--suncam" in OS.get_cmdline_user_args():
		# stand where the road points at the sun, so sky + sun + asphalt share a frame
		var sl := _find_sun()
		var sdv := Vector3(0, 0, -1)
		if sl != null:
			sdv = Vector3(sl.global_transform.basis.z.x, 0, sl.global_transform.basis.z.z).normalized()
		var bi := 0
		var bd := -2.0
		# prefer a stretch where the road heads at the sun AND the hillside is
		# not in the way, otherwise the ridge eats the disc
		for i in track.count:
			var d: float = track.tans[i].dot(sdv) - 2.2 * max(0.0, track.nors[i].dot(sdv))
			if d > bd:
				bd = d
				bi = i
		var sc: Car = cars[local_index]
		var sp: Vector3 = track.pts[bi]
		sc.pos = Vector3(sp.x, sp.y, sp.z)
		sc.yaw = atan2(track.tans[bi].x, track.tans[bi].z)
		car_hint[local_index] = bi
		_snap_camera()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--carshot="):
			# --carshot=angle_deg,dist,height[,look_y] around the player car
			var pp := a.split("=")[1].split(",")
			var ang := deg_to_rad(float(pp[0]))
			var dist := float(pp[1]) if pp.size() > 1 else 5.2
			var hh := float(pp[2]) if pp.size() > 2 else 1.5
			var ly := float(pp[3]) if pp.size() > 3 else 0.7
			cam_locked = true
			var cc0: Car = cars[local_index]
			var dir0 := Vector3(sin(cc0.yaw + ang), 0, cos(cc0.yaw + ang))
			cam.position = cc0.pos + dir0 * dist + Vector3(0, hh, 0)
			cam.look_at(cc0.pos + Vector3(0, ly, 0), Vector3.UP)
	_chasecam = "--chasecam" in OS.get_cmdline_user_args()
	if "--audiodump" in OS.get_cmdline_user_args():
		Audio.dump_wav("/tmp/engine.wav", 5.0)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--updfake="):
			# debug: run the update branch with a fake reply, so the banner can be
			# checked without a newer build on the server
			var n := a.split("=")[1]
			_apply_version_json("{\"build\": %s}" % n)
	if _chasecam:
		# the real chase camera, parked: shows the in-race framing and the car's
		# contact with the road without running the race
		cam_locked = true
		var qc: Car = cars[local_index]
		var qf := Vector3(sin(qc.yaw), 0, cos(qc.yaw))
		cam.position = Vector3(qc.pos.x, qc.pos.y + 1.86, qc.pos.z) - qf * 4.30
		cam.look_at(Vector3(qc.pos.x, qc.pos.y + 0.95, qc.pos.z) + qf * 5.2, Vector3.UP)
		cam.fov = 50.0
		# debug view: the real chase framing without the menu over it
		if menu != null:
			menu.visible = false
		hud.visible = true
	if "--carcam" in OS.get_cmdline_user_args():
		# fixed three-quarter view of the car, for paint before/after frames
		cam_locked = true
		var cc: Car = cars[local_index]
		var cf := Vector3(sin(cc.yaw), 0, cos(cc.yaw))
		var cr := Vector3(cos(cc.yaw), 0, -sin(cc.yaw))
		cam.position = Vector3(cc.pos.x, cc.pos.y + 1.85, cc.pos.z) + cf * 4.8 + cr * 3.2
		cam.look_at(Vector3(cc.pos.x, cc.pos.y + 0.72, cc.pos.z), Vector3.UP)
	if "--treecam" in OS.get_cmdline_user_args():
		var kc: Car = cars[local_index]
		var kp: Vector3 = track.pts[near_tree_idx]
		kc.pos = Vector3(kp.x, kp.y, kp.z)
		kc.yaw = atan2(track.tans[near_tree_idx].x, track.tans[near_tree_idx].z) + 0.62
		car_hint[local_index] = near_tree_idx
		_snap_camera()
	if "--tunnelcam" in OS.get_cmdline_user_args():
		var tc: Car = cars[local_index]
		var tp: Vector3 = track.point_at(0.578, 0.0)
		tc.pos = Vector3(tp.x, tp.y, tp.z)
		var ti: int = track.sample_at_s(0.578)
		tc.yaw = atan2(track.tans[ti].x, track.tans[ti].z)
		car_hint[local_index] = ti
		_snap_camera()
	if _touchtest:
		_start_race()
	if test_mode:
		_crash_n.clear()
		for i in cars.size():
			_crash_n.append(0)
		print("TEST: track_len=%.1f cars=%d laps=%d traffic=%d" % [track.total, cars.size(), LAPS, traffic.size()])
		_run_headless_race()


func _check_version() -> void:
	var http := HTTPRequest.new()
	http.timeout = 6.0
	add_child(http)
	http.request_completed.connect(_on_version_reply)
	var err := http.request(VERSION_URL + "?t=" + str(Time.get_unix_time_from_system()))
	if err != OK:
		print("UPDATE: request failed err=%d" % err)


func _on_version_reply(_result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if code != 200 or body.is_empty():
		print("UPDATE: no version file (code=%d)" % code)
		return
	_apply_version_json(body.get_string_from_utf8())


func _apply_version_json(txt: String) -> void:
	var data: Variant = JSON.parse_string(txt)
	if typeof(data) != TYPE_DICTIONARY:
		print("UPDATE: bad version file")
		return
	var latest := int((data as Dictionary).get("build", 0))
	_upd_seen = latest
	print("UPDATE: running=%d latest=%d" % [BUILD_NUM, latest])
	if latest > BUILD_NUM:
		_upd_label.text = "NEW VERSION AVAILABLE (%d)" % latest
		_upd_label.visible = true
		_upd_btn.visible = true


func _on_update_pressed() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("location.reload(true)")
	else:
		OS.shell_open("https://mohamedkamalabdelgawad950-sudo.github.io/street-rivals/")


func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	# A sky shader, not ProceduralSkyMaterial: the gradient has to stay blue
	# low in the frame, where the chase camera actually looks.
	var sm := ShaderMaterial.new()
	if map_kind == "mountain":
		sm.shader = load("res://shaders/sky_sunset.gdshader")
	else:
		sm.shader = load("res://shaders/sky.gdshader")
		# golden hour: warm horizon, deeper zenith, so the low sun matches the sky
		sm.set_shader_parameter("zenith", Color(0.14, 0.33, 0.66))
		sm.set_shader_parameter("horizon", Color(1.00, 0.81, 0.55))
		sm.set_shader_parameter("below", Color(0.40, 0.38, 0.40))
	sky.sky_material = sm
	env.sky = sky
	# Fixed sky-blue ambient rather than sampling the sky shader: sampling it
	# turned every grey surface (the road) deep blue.
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.95, 0.87, 0.78)
	env.ambient_light_energy = 0.74
	env.fog_enabled = true
	env.fog_light_color = Color(0.96, 0.80, 0.60)
	env.fog_density = 0.00016
	env.fog_sky_affect = 0.10
	env.fog_sun_scatter = 0.30
	if map_kind == "mountain":
		env.fog_light_color = Color(0.90, 0.76, 0.60)
		env.fog_density = 0.00011
		env.fog_sky_affect = 0.15
		env.fog_sun_scatter = 0.35
		env.ambient_light_color = Color(0.72, 0.78, 0.90)
		env.ambient_light_energy = 0.40
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	# Bloom for the night city: neon and headlights glow, kept modest for mobile
	env.glow_enabled = true
	env.glow_intensity = 0.62
	env.glow_strength = 1.0
	env.glow_bloom = 0.10
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_hdr_threshold = 1.06
	env.glow_hdr_scale = 2.0
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	if map_kind == "mountain":
		# late afternoon sun sitting low over the ridge, like the reference
		sun.rotation_degrees = Vector3(-16, -118, 0)
		sun.light_color = Color(1.0, 0.90, 0.74)
		sun.light_energy = 1.30
		env.tonemap_exposure = 0.90
	else:
		sun.rotation_degrees = Vector3(-34, -35, 0)
		sun.light_color = Color(1.0, 0.89, 0.72)
		sun.light_energy = 2.40
		env.tonemap_exposure = 1.02
	sun.light_angular_distance = 1.4
	print("SUN: energy=%.2f map=%s" % [sun.light_energy, map_kind])
	sun.shadow_enabled = true
	sun.shadow_bias = 0.04
	sun.directional_shadow_max_distance = 160.0
	add_child(sun)
	if map_kind == "mountain":
		var sd := sun.transform.basis.z
		var smat := (env.sky.sky_material as ShaderMaterial)
		if smat != null:
			smat.set_shader_parameter("sun_dir", sd)
			print("SKY: sun_dir=%.2f,%.2f,%.2f" % [sd.x, sd.y, sd.z])

	var centroid_x := 0.0
	var centroid_z := 0.0
	if track != null:
		for i in track.count:
			centroid_x += track.pts[i].x
			centroid_z += track.pts[i].z
		centroid_x /= float(track.count)
		centroid_z /= float(track.count)
	# --- the corniche: tiled promenade, sand, then water ---
	var prom_mat := StandardMaterial3D.new()
	prom_mat.albedo_color = Color(0.62, 0.59, 0.54)
	prom_mat.albedo_texture = GameTextures.pavement()
	prom_mat.uv1_scale = Vector3(10.0, 10.0, 10.0)
	prom_mat.uv1_triplanar = true
	prom_mat.roughness = 1.0
	prom_mat.metallic_specular = 0.0
	var prom := MeshInstance3D.new()
	prom.mesh = _band(10.9, 28.0, 0.22, 3.0)
	prom.material_override = prom_mat
	add_child(prom)

	var sand_mat := StandardMaterial3D.new()
	sand_mat.albedo_color = Color(0.72, 0.64, 0.47)
	sand_mat.albedo_texture = GameTextures.sand()
	sand_mat.uv1_scale = Vector3(18.0, 18.0, 18.0)
	sand_mat.uv1_triplanar = true
	sand_mat.roughness = 1.0
	sand_mat.metallic_specular = 0.0
	var sand := MeshInstance3D.new()
	sand.mesh = _band(28.0, 47.0, 0.15, 6.0)
	sand.material_override = sand_mat
	add_child(sand)

	var walk := MeshInstance3D.new()
	walk.name = "InlandWalk"
	walk.mesh = _band(-28.0, -10.9, 0.20, 3.0)
	walk.material_override = prom_mat
	add_child(walk)

	var water_mat := ShaderMaterial.new()
	water_mat.shader = load("res://shaders/sea.gdshader")
	_sea_mat = water_mat
	var water := MeshInstance3D.new()
	water.mesh = _sea_polar(30.0, 6000.0, 0.05)
	water.material_override = water_mat
	add_child(water)

	var ground := MeshInstance3D.new()
	ground.name = "GroundPlane"
	var pm := PlaneMesh.new()
	pm.size = Vector2(4000, 4000)
	ground.mesh = pm
	ground.position = Vector3(centroid_x, -0.04, centroid_z)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.52, 0.51, 0.47)
	gm.metallic_specular = 0.0
	gm.albedo_texture = GameTextures.pavement()
	gm.uv1_scale = Vector3(60.0, 60.0, 60.0)
	gm.uv1_triplanar = true
	gm.roughness = 1.0
	gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	ground.material_override = gm
	add_child(ground)
	# the corniche, sand and sea belong to the coast map only
	print("SCENERY: map_kind=%s" % map_kind)
	if map_kind != "coast":
		for n in [prom, sand, water, walk, ground]:
			n.visible = false
		print("SCENERY: coast meshes hidden")
		var floor_mi := MeshInstance3D.new()
		var fp := PlaneMesh.new()
		fp.size = Vector2(4000, 4000)
		floor_mi.mesh = fp
		floor_mi.position = Vector3(centroid_x, -95.0, centroid_z)
		var fm := StandardMaterial3D.new()
		fm.albedo_color = Color(0.20, 0.24, 0.21)
		fm.roughness = 1.0
		floor_mi.material_override = fm
		add_child(floor_mi)
	if no_ground:
		ground.visible = false
		print("BANDDBG ground plane hidden")
	if band_dbg:
		prom_mat.albedo_color = Color(1, 0, 1)
		prom_mat.emission_enabled = true
		prom_mat.emission = Color(1, 0, 1)
		prom_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		sand_mat.albedo_color = Color(0, 1, 1)
		sand_mat.emission_enabled = true
		sand_mat.emission = Color(0, 1, 1)
		sand_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		prom.name = "PromenadeBand"
		sand.name = "SandBand"
		print("BANDDBG prom y=0.22 lat 18..28 sand y=0.15 lat 28..47 sea_side=%.0f" % sea_side)
		for ch in get_children():
			if ch is MeshInstance3D:
				var mm = ch.material_override
				var col = "-"
				if mm is StandardMaterial3D:
					col = str(mm.albedo_color)
				print("BANDDBG mesh %s y=%.2f albedo=%s" % [ch.name, ch.global_position.y, col])



# --- mountain map ---------------------------------------------------------
# The road climbs and falls (track.hs); every piece of scenery is built on the
# same profile so nothing floats. Mountain side rises to a treed rock face, the
# other side falls away into haze like the reference clip.

func _mountain_h(lat_abs: float) -> float:
	if lat_abs < 18.0:
		return 0.0
	if lat_abs < 45.0:
		return (lat_abs - 18.0) / 27.0 * 22.0
	if lat_abs < 95.0:
		return 22.0 + (lat_abs - 45.0) / 50.0 * 48.0
	return 70.0 + (lat_abs - 95.0) * 0.22


func _valley_h(lat_abs: float) -> float:
	if lat_abs < 18.0:
		return 0.0
	if lat_abs < 45.0:
		return -(lat_abs - 18.0) / 27.0 * 26.0
	if lat_abs < 140.0:
		return -26.0 - (lat_abs - 45.0) / 95.0 * 74.0
	return -100.0 - (lat_abs - 140.0) * 0.15


func _terrain_ribbon(a: float, b: float, ya: float, yb: float, col: Color, tex: ImageTexture = null, steep := false) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in track.count:
		var i2 := (i + 1) % track.count
		var pa: Vector3 = track.pts[i] + track.nors[i] * a + Vector3(0, ya, 0)
		var pb: Vector3 = track.pts[i] + track.nors[i] * b + Vector3(0, yb, 0)
		var pc: Vector3 = track.pts[i2] + track.nors[i2] * a + Vector3(0, ya, 0)
		var pd: Vector3 = track.pts[i2] + track.nors[i2] * b + Vector3(0, yb, 0)
		for v in [pa, pb, pc, pb, pd, pc]:
			if not steep:
				st.set_normal(Vector3.UP)
			st.add_vertex(v)
	if steep:
		st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 1.0
	m.metallic_specular = 0.0
	if tex != null:
		m.albedo_texture = tex
		m.uv1_scale = Vector3(28.0, 28.0, 28.0)
		m.uv1_triplanar = true
	mi.material_override = m
	return mi


# A canopy texture: a cluster of leaf blobs on transparent background. Alpha
# scissor, not blending, so it sorts correctly and stays cheap on mobile.
# --- forest ---------------------------------------------------------------
# Real trees at 10-30 m, not flat cards: a leaf texture with actual leaf
# shapes, three tree kinds, and a leaf-filled core so the canopy has volume
# when a card is seen edge-on.
func _build_forest(up_side: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210
	var leaf := StandardMaterial3D.new()
	leaf.albedo_texture = _leaf_tex()
	leaf.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	leaf.alpha_scissor_threshold = 0.42
	leaf.cull_mode = BaseMaterial3D.CULL_DISABLED
	leaf.vertex_color_use_as_albedo = true
	leaf.roughness = 1.0
	leaf.metallic_specular = 0.0
	leaf.backlight_enabled = GS.quality != "low"
	leaf.backlight = Color(0.16, 0.30, 0.13)
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.15, 0.115, 0.085)
	bark.roughness = 1.0
	bark.metallic_specular = 0.0
	var kinds := [
		{"mesh": _fir_crown_mesh(), "count": 850, "hmin": 9.0, "hmax": 20.0, "w": 0.30, "tr": 0.55},
		{"mesh": _broad_crown_mesh(), "count": 750, "hmin": 6.0, "hmax": 14.0, "w": 0.62, "tr": 0.45},
		{"mesh": _bush_mesh(), "count": 500, "hmin": 1.6, "hmax": 4.2, "w": 0.95, "tr": 0.0},
	]
	var near_lat := 1e9
	for k in kinds:
		var crowns: Array = []
		var cols: Array = []
		var trunks: Array = []
		for i in int(k["count"]):
			var idx: int = track.sample_at_s(rng.randf())
			# 45% of the trees sit in the band the player actually sees
			var lat_abs: float
			if rng.randf() < 0.45:
				lat_abs = 16.0 + rng.randf() * 26.0
			else:
				lat_abs = 42.0 + pow(rng.randf(), 0.7) * 230.0
			var p: Vector3 = track.pts[idx] + track.nors[idx] * (lat_abs * up_side)
			var gy: float = _mountain_h(lat_abs)
			var hgt: float = float(k["hmin"]) + pow(rng.randf(), 1.25) * (float(k["hmax"]) - float(k["hmin"]))
			var wid: float = hgt * float(k["w"]) * (0.85 + rng.randf() * 0.35)
			var yaw := rng.randf() * TAU
			var base := Vector3(p.x, p.y + gy, p.z)
			crowns.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(wid, hgt * 0.88, wid)), base + Vector3(0, hgt * 0.10, 0)))
			if float(k["tr"]) > 0.0:
				trunks.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(hgt * 0.055, hgt * float(k["tr"]), hgt * 0.055)), base))
			var fam := rng.randf()
			if fam < 0.42:
				cols.append(Color(0.085 + rng.randf() * 0.03, 0.24 + rng.randf() * 0.07, 0.10 + rng.randf() * 0.03))
			elif fam < 0.78:
				cols.append(Color(0.11 + rng.randf() * 0.04, 0.33 + rng.randf() * 0.09, 0.13 + rng.randf() * 0.04))
			else:
				cols.append(Color(0.07 + rng.randf() * 0.02, 0.20 + rng.randf() * 0.05, 0.12 + rng.randf() * 0.04))
			if lat_abs < near_lat:
				near_lat = lat_abs
				near_tree_idx = idx
		var cm := MultiMesh.new()
		cm.transform_format = MultiMesh.TRANSFORM_3D
		cm.use_colors = true
		cm.mesh = k["mesh"]
		cm.instance_count = crowns.size()
		for i in crowns.size():
			cm.set_instance_transform(i, crowns[i])
			cm.set_instance_color(i, cols[i])
		var cmi := MultiMeshInstance3D.new()
		cmi.multimesh = cm
		cmi.material_override = leaf
		add_child(cmi)
		if trunks.is_empty():
			continue
		var tm2 := MultiMesh.new()
		tm2.transform_format = MultiMesh.TRANSFORM_3D
		tm2.mesh = _trunk_mesh()
		tm2.instance_count = trunks.size()
		for i in trunks.size():
			tm2.set_instance_transform(i, trunks[i])
		var tmi2 := MultiMeshInstance3D.new()
		tmi2.multimesh = tm2
		tmi2.material_override = bark
		add_child(tmi2)


func _add_card(st: SurfaceTool, quad: QuadMesh, pos: Vector3, rot_y: float, tilt: float, sx: float, sy: float) -> void:
	var b := Basis(Vector3.UP, rot_y) * Basis(Vector3.RIGHT, tilt) * Basis.from_scale(Vector3(sx, sy, 1.0))
	st.append_from(quad, 0, Transform3D(b, pos))


# Fir: three narrowing layers of tilted cards.
func _fir_crown_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	for L in 3:
		var y := 0.16 + float(L) * 0.30
		var sc := 1.0 - float(L) * 0.27
		for a in 3:
			_add_card(st, quad, Vector3(0, y, 0), TAU * float(a) / 3.0 + float(L) * 0.35, 0.14 - float(L) * 0.04, sc, 0.46 * sc)
	return st.commit()


# Broadleaf: four cards around a leaf-filled core, so it reads round, not flat.
func _broad_crown_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	for a in 4:
		_add_card(st, quad, Vector3(0, 0.5, 0), TAU * float(a) / 4.0, 0.18, 1.0, 0.92)
	var core := SphereMesh.new()
	core.radial_segments = 8
	core.rings = 5
	core.radius = 0.5
	core.height = 1.0
	st.append_from(core, 0, Transform3D(Basis.from_scale(Vector3(0.66, 0.58, 0.66)), Vector3(0, 0.5, 0)))
	return st.commit()


# Bush: low and wide, cards plus a core, no trunk.
func _bush_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	for a in 3:
		_add_card(st, quad, Vector3(0, 0.45, 0), TAU * float(a) / 3.0, 0.1, 1.05, 0.85)
	var core := SphereMesh.new()
	core.radial_segments = 6
	core.rings = 4
	core.radius = 0.5
	core.height = 1.0
	st.append_from(core, 0, Transform3D(Basis.from_scale(Vector3(0.8, 0.62, 0.8)), Vector3(0, 0.45, 0)))
	return st.commit()


func _leaf_tex() -> ImageTexture:
	var n := 256
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	# twigs with leaves along them, so the card reads as foliage rather than
	# a blob when the player is ten metres away
	for br in 8:
		var ang := rng.randf() * TAU
		var rad := pow(rng.randf(), 0.6) * 78.0
		var cx := 128.0 + cos(ang) * rad
		var cy := 128.0 + sin(ang) * rad
		var dir := rng.randf() * TAU
		var steps := 20
		for si in steps:
			var t := float(si) / float(steps)
			var px := cx + cos(dir) * t * 58.0 + sin(t * 9.0) * 7.0
			var py := cy + sin(dir) * t * 58.0 + cos(t * 7.0) * 7.0
			for k in 3:
				var la := rng.randf() * TAU
				var lx := px + cos(la) * (2.0 + rng.randf() * 5.0)
				var ly := py + sin(la) * (2.0 + rng.randf() * 5.0)
				var rx := 3.0 + rng.randf() * 4.0
				var ry := rx * (0.42 + rng.randf() * 0.3)
				var rot := rng.randf() * TAU
				var ca := cos(rot)
				var sa := sin(rot)
				var g := 0.60 + rng.randf() * 0.40
				var col := Color(0.32 * g, 0.64 * g, 0.34 * g, 1.0)
				for y in range(int(ly - rx), int(ly + rx) + 1):
					if y < 0 or y >= n:
						continue
					for x in range(int(lx - rx), int(lx + rx) + 1):
						if x < 0 or x >= n:
							continue
						var dx := float(x) - lx
						var dy := float(y) - ly
						var u := (dx * ca + dy * sa) / rx
						var v := (-dx * sa + dy * ca) / ry
						if u * u + v * v * (1.0 + 1.6 * u * u) <= 1.0:
							img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


func _crown_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	for k in 3:
		st.append_from(quad, 0, Transform3D(Basis(Vector3.UP, TAU * float(k) / 3.0), Vector3(0, 0.5, 0)))
	return st.commit()


func _trunk_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.35
	cyl.bottom_radius = 0.75
	cyl.height = 1.0
	cyl.radial_segments = 5
	st.append_from(cyl, 0, Transform3D(Basis(), Vector3(0, 0.5, 0)))
	return st.commit()


func _chevron_tex() -> ImageTexture:
	var img := Image.create(64, 32, false, Image.FORMAT_RGB8)
	for y in 32:
		for x in 64:
			var band := int((x + y) / 8) % 2
			img.set_pixel(x, y, Color(0.95, 0.76, 0.06) if band == 0 else Color(0.06, 0.06, 0.06))
	return ImageTexture.create_from_image(img)


# Trunk plus three stacked tiers, so a forest is not a field of identical cones.
func _tree_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.05
	trunk.bottom_radius = 0.09
	trunk.height = 0.42
	trunk.radial_segments = 5
	st.append_from(trunk, 0, Transform3D(Basis(), Vector3(0, 0.21, 0)))
	var tiers := [[0.40, 0.34, 0.30], [0.30, 0.40, 0.55], [0.20, 0.34, 0.78]]
	for t in tiers:
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = t[0]
		c.height = t[1]
		c.radial_segments = 7
		st.append_from(c, 0, Transform3D(Basis(), Vector3(0, t[2], 0)))
	return st.commit()


# A jagged rock face: the same ribbon, but the lat and height wobble along the
# track so it breaks into planes instead of reading as a smooth slope.
func _rock_face(lat_a: float, lat_b: float, y0: float, y1: float, col: Color, tex: ImageTexture, amp: float, freq: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in track.count:
		var i2 := (i + 1) % track.count
		var s0: float = track.ss[i]
		var s1: float = track.ss[i2]
		var na := sin(s0 * freq) * amp + sin(s0 * freq * 2.7 + 1.3) * amp * 0.5 + sin(s0 * freq * 6.1 + 0.4) * amp * 0.25
		var nb := sin(s1 * freq) * amp + sin(s1 * freq * 2.7 + 1.3) * amp * 0.5 + sin(s1 * freq * 6.1 + 0.4) * amp * 0.25
		var a0: float = lat_a + na * 0.7
		var b0: float = lat_b + na * 0.45
		var pa: Vector3 = track.pts[i] + track.nors[i] * a0 + Vector3(0, y0 + na * 0.55, 0)
		var pb: Vector3 = track.pts[i] + track.nors[i] * b0 + Vector3(0, y1 + na, 0)
		var pc: Vector3 = track.pts[i2] + track.nors[i2] * a0 + Vector3(0, y0 + nb * 0.55, 0)
		var pd: Vector3 = track.pts[i2] + track.nors[i2] * b0 + Vector3(0, y1 + nb, 0)
		for v in [pa, pb, pc, pb, pd, pc]:
			st.add_vertex(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.albedo_texture = tex
	m.uv1_scale = Vector3(0.35, 0.35, 0.35)
	m.uv1_triplanar = true
	m.roughness = 1.0
	m.metallic_specular = 0.15
	mi.material_override = m
	return mi


# Boulders and outcrops scattered on the mountain side, so the slope reads as
# rock rather than a painted plane.
func _build_outcrops(rock_tex: ImageTexture) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31415
	var xs: Array = []
	var cols: Array = []
	for i in 260:
		var sf := rng.randf()
		var idx: int = track.sample_at_s(sf)
		var lat := 14.0 + pow(rng.randf(), 0.7) * 200.0
		var p: Vector3 = track.pts[idx] + track.nors[idx] * lat
		var sz := 1.2 + pow(rng.randf(), 1.6) * 7.0
		var b := Basis(Vector3(rng.randf() - 0.5, rng.randf() - 0.5, rng.randf() - 0.5).normalized(), rng.randf() * TAU)
		b = b.scaled(Vector3(sz * (0.7 + rng.randf() * 0.8), sz * (0.5 + rng.randf() * 0.7), sz * (0.7 + rng.randf() * 0.8)))
		xs.append(Transform3D(b, Vector3(p.x, p.y + _mountain_h(lat) + sz * 0.15, p.z)))
		var g := 0.20 + rng.randf() * 0.14
		cols.append(Color(g * 1.02, g * 0.99, g * 0.94))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var rock := SphereMesh.new()
	rock.radial_segments = 6
	rock.rings = 3
	rock.radius = 0.5
	rock.height = 1.0
	mm.mesh = rock
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
		mm.set_instance_color(i, cols[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = rock_tex
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.6, 0.6, 0.6)
	m.roughness = 1.0
	m.metallic_specular = 0.1
	mmi.material_override = m
	add_child(mmi)


# Three rings of distant ranges that close the horizon, each further away and
# hazier than the one in front. Pure scenery: no collision, no effect on racing.
func _build_ranges() -> void:
	var c := Vector3.ZERO
	for p in track.pts:
		c += p
	c /= float(track.count)
	var layers := [
		[1250.0, 250.0, Color(0.26, 0.30, 0.38), 0.0],
		[2300.0, 430.0, Color(0.23, 0.27, 0.35), 1.9],
		[3900.0, 660.0, Color(0.20, 0.23, 0.32), 3.7],
	]
	for L in layers:
		var r: float = L[0]
		var base_h: float = L[1]
		var col: Color = L[2]
		var ph: float = L[3]
		var seg := 240
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var hs := PackedFloat32Array()
		var rs := PackedFloat32Array()
		for i in seg + 1:
			var th := TAU * float(i) / float(seg)
			var n := 0.55 * sin(th * 3.0 + 0.7 + ph) + 0.30 * sin(th * 7.0 + 2.1 + ph) + 0.15 * sin(th * 13.0 + 4.4 + ph)
			var h := base_h * (1.0 + 0.85 * n)
			if h < base_h * 0.30:
				h = base_h * 0.30
			hs.append(h)
			rs.append(r * (1.0 + 0.07 * sin(th * 5.0 + 1.1 + ph)))
		for i in seg:
			var t0 := TAU * float(i) / float(seg)
			var t1 := TAU * float(i + 1) / float(seg)
			var a := c + Vector3(cos(t0) * rs[i], -420.0, sin(t0) * rs[i])
			var b := c + Vector3(cos(t0) * rs[i], hs[i], sin(t0) * rs[i])
			var d := c + Vector3(cos(t1) * rs[i + 1], -420.0, sin(t1) * rs[i + 1])
			var e := c + Vector3(cos(t1) * rs[i + 1], hs[i + 1], sin(t1) * rs[i + 1])
			for v in [a, b, d, b, e, d]:
				st.add_vertex(v)
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = 1.0
		m.metallic_specular = 0.0
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = m
		add_child(mi)


func _rail_band(lat: float, y0: float, y1: float, col: Color) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in track.count:
		var i2 := (i + 1) % track.count
		var p0: Vector3 = track.pts[i] + track.nors[i] * lat
		var p1: Vector3 = track.pts[i2] + track.nors[i2] * lat
		var a := p0 + Vector3(0, y0, 0)
		var b := p0 + Vector3(0, y1, 0)
		var c := p1 + Vector3(0, y0, 0)
		var d := p1 + Vector3(0, y1, 0)
		for v in [a, b, c, b, d, c]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.45
	m.metallic = 0.6
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	return mi


func _build_mountain() -> void:
	var up_side := 1.0
	# rock face on one side, valley on the other, both riding the road profile
	var rock_tex := GameTextures.concrete()
	add_child(_terrain_ribbon(18.0, 45.0, 0.0, _mountain_h(45.0) * up_side, Color(0.17, 0.21, 0.14), rock_tex, true))
	add_child(_terrain_ribbon(45.0, 95.0, _mountain_h(45.0) * up_side, _mountain_h(95.0) * up_side, Color(0.20, 0.23, 0.18), rock_tex, true))
	add_child(_terrain_ribbon(95.0, 280.0, _mountain_h(95.0) * up_side, _mountain_h(280.0) * up_side, Color(0.24, 0.26, 0.25), rock_tex, true))
	add_child(_terrain_ribbon(-18.0, -45.0, 0.0, _valley_h(45.0), Color(0.17, 0.21, 0.18)))
	add_child(_terrain_ribbon(-45.0, -140.0, _valley_h(45.0), _valley_h(140.0), Color(0.15, 0.19, 0.18)))
	add_child(_terrain_ribbon(-140.0, -420.0, _valley_h(140.0), _valley_h(420.0), Color(0.17, 0.21, 0.22)))
	# a ridge on the far side of the valley, so the horizon is mountain, not sky
	add_child(_terrain_ribbon(-420.0, -900.0, _valley_h(420.0), 75.0, Color(0.26, 0.30, 0.31)))
	add_child(_terrain_ribbon(-900.0, -1600.0, 75.0, 40.0, Color(0.32, 0.36, 0.37)))

	# guardrails: a steel beam on posts, both sides, following the climb
	for side in [-1.0, 1.0]:
		var lat: float = (Track.ROAD_HALF + 2.6) * side
		add_child(_rail_band(lat, 0.55, 0.92, Color(0.62, 0.64, 0.66)))
		add_child(_rail_band(lat, 0.20, 0.55, Color(0.42, 0.44, 0.46)))
	var posts: Array = []
	var post_basis := Basis.from_scale(Vector3(0.14, 1.0, 0.14))
	for i in range(0, track.count, 5):
		for side in [-1.0, 1.0]:
			var p: Vector3 = track.pts[i] + track.nors[i] * (Track.ROAD_HALF + 2.6) * side
			posts.append(Transform3D(post_basis, Vector3(p.x, p.y + 0.46, p.z)))
	var pm := MultiMesh.new()
	pm.transform_format = MultiMesh.TRANSFORM_3D
	var pbox := BoxMesh.new()
	pbox.size = Vector3(1, 1, 1)
	pm.mesh = pbox
	pm.instance_count = posts.size()
	for i in posts.size():
		pm.set_instance_transform(i, posts[i])
	var pmi := MultiMeshInstance3D.new()
	pmi.multimesh = pm
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.38, 0.40, 0.42)
	pmat.roughness = 0.6
	pmat.metallic = 0.5
	pmi.material_override = pmat
	add_child(pmi)

	_build_forest(up_side)

	# rock cutting on the mountain side: a jagged face the road was carved into
	add_child(_rock_face(12.4, 16.8, 0.0, 4.6, Color(0.34, 0.32, 0.29), rock_tex, 0.85, 0.09))
	add_child(_rock_face(16.8, 24.0, 4.6, 10.5, Color(0.29, 0.28, 0.26), rock_tex, 1.35, 0.06))
	_build_outcrops(rock_tex)
	_build_ranges()

	# yellow/black chevron boards on the guardrails, like the reference clip
	var boards: Array = []
	for i in range(0, track.count, 9):
		for side in [-1.0, 1.0]:
			var bp: Vector3 = track.pts[i] + track.nors[i] * (Track.ROAD_HALF + 2.6) * side
			var bz: Vector3 = -track.tans[i]
			var bb := Basis(track.nors[i], Vector3.UP, bz)
			boards.append(Transform3D(bb.scaled(Vector3(1.7, 0.62, 1.0)), Vector3(bp.x, bp.y + 1.24, bp.z)))
	var bm := MultiMesh.new()
	bm.transform_format = MultiMesh.TRANSFORM_3D
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	bm.mesh = quad
	bm.instance_count = boards.size()
	for i in boards.size():
		bm.set_instance_transform(i, boards[i])
	var bmi := MultiMeshInstance3D.new()
	bmi.multimesh = bm
	var bmat := StandardMaterial3D.new()
	bmat.albedo_texture = _chevron_tex()
	bmat.roughness = 0.55
	bmat.metallic_specular = 0.4
	bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	bmi.material_override = bmat
	add_child(bmi)

	# a small village on the valley slope
	var vrng := RandomNumberGenerator.new()
	vrng.seed = 5150
	var houses: Array = []
	var hcols: Array = []
	var wins: Array = []
	for i in 24:
		var sf := 0.05 + vrng.randf() * 0.9
		var idx: int = track.sample_at_s(sf)
		var lat := -(62.0 + vrng.randf() * 72.0)
		var hp: Vector3 = track.pts[idx] + track.nors[idx] * lat
		var w := 6.0 + vrng.randf() * 6.0
		var hh := 4.0 + vrng.randf() * 5.0
		var dp := 5.0 + vrng.randf() * 5.0
		var gy: float = _valley_h(abs(lat))
		var hb := Basis(Vector3.UP, vrng.randf() * TAU).scaled(Vector3(w, hh, dp))
		houses.append(Transform3D(hb, Vector3(hp.x, hp.y + gy + hh * 0.5, hp.z)))
		hcols.append(Color(0.60 + vrng.randf() * 0.14, 0.56 + vrng.randf() * 0.12, 0.50 + vrng.randf() * 0.10))
		var wb := Basis(track.nors[idx], Vector3.UP, track.tans[idx])
		wins.append(Transform3D(wb.scaled(Vector3(1.5, 1.1, 1.0)), Vector3(hp.x, hp.y + gy + hh * 0.55, hp.z) + track.nors[idx] * (dp * 0.5 + 0.15)))
	var hm := MultiMesh.new()
	hm.transform_format = MultiMesh.TRANSFORM_3D
	hm.use_colors = true
	var hbox := BoxMesh.new()
	hbox.size = Vector3(1, 1, 1)
	hm.mesh = hbox
	hm.instance_count = houses.size()
	for i in houses.size():
		hm.set_instance_transform(i, houses[i])
		hm.set_instance_color(i, hcols[i])
	var hmi := MultiMeshInstance3D.new()
	hmi.multimesh = hm
	var hmat := StandardMaterial3D.new()
	hmat.vertex_color_use_as_albedo = true
	hmat.roughness = 0.85
	hmi.material_override = hmat
	add_child(hmi)
	var wm := MultiMesh.new()
	wm.transform_format = MultiMesh.TRANSFORM_3D
	var wquad := QuadMesh.new()
	wquad.size = Vector2(1, 1)
	wm.mesh = wquad
	wm.instance_count = wins.size()
	for i in wins.size():
		wm.set_instance_transform(i, wins[i])
	var wmi := MultiMeshInstance3D.new()
	wmi.multimesh = wm
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(1.0, 0.74, 0.40)
	wmat.emission_enabled = true
	wmat.emission = Color(1.0, 0.66, 0.32)
	wmat.emission_energy_multiplier = 1.6
	wmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	wmi.material_override = wmat
	add_child(wmi)

	_build_tunnel(0.56, 0.64)
	# roadside density (plan item 6): markers outside the guardrail on the climb
	_build_delineators(12.0, Track.WALL_OFF + 0.60, Color(0.88, 0.88, 0.86))
	print("MOUNTAIN: rails+forest built, posts=%d" % posts.size())


# --- tunnel ---------------------------------------------------------------
# A concrete arch over a stretch of road, with a mound over it so the road
# disappears into the hillside, like the reference clip.
func _build_tunnel(s0: float, s1: float) -> void:
	var span := s1 - s0
	if span <= 0.0:
		return
	var rings := int(track.total * span / 4.0)
	var seg := 10
	var radius := 13.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev: Array = []
	for r in rings + 1:
		var sf := s0 + span * float(r) / float(rings)
		var idx: int = track.sample_at_s(sf)
		var c: Vector3 = track.pts[idx]
		var n: Vector3 = track.nors[idx]
		var ring: Array = []
		for k in seg + 1:
			var ang := -PI * 0.5 + PI * float(k) / float(seg)
			var p := c + n * (sin(ang) * radius) + Vector3(0, cos(ang) * radius + 0.1, 0)
			ring.append(p)
		if not prev.is_empty():
			for k in seg:
				var a: Vector3 = prev[k]
				var b: Vector3 = prev[k + 1]
				var cc: Vector3 = ring[k]
				var d: Vector3 = ring[k + 1]
				for v in [a, cc, b, b, cc, d]:
					st.set_normal(Vector3.UP)
					st.add_vertex(v)
		prev = ring
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.36, 0.36, 0.37)
	m.roughness = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	add_child(mi)

	# hill over the tunnel so the road runs into the mountain
	var st2 := SurfaceTool.new()
	st2.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev2: Array = []
	for r in rings + 1:
		var sf := s0 + span * float(r) / float(rings)
		var idx: int = track.sample_at_s(sf)
		var c: Vector3 = track.pts[idx]
		var n: Vector3 = track.nors[idx]
		var ring2: Array = []
		for k in 3:
			var lat: float = [-46.0, 0.0, 46.0][k]
			var hgt: float = [2.0, 26.0, 2.0][k]
			ring2.append(c + n * lat + Vector3(0, hgt, 0))
		if not prev2.is_empty():
			for k in 2:
				var a: Vector3 = prev2[k]
				var b: Vector3 = prev2[k + 1]
				var cc: Vector3 = ring2[k]
				var d: Vector3 = ring2[k + 1]
				for v in [a, b, cc, b, d, cc]:
					st2.set_normal(Vector3.UP)
					st2.add_vertex(v)
		prev2 = ring2
	var mi2 := MeshInstance3D.new()
	mi2.mesh = st2.commit()
	var m2 := StandardMaterial3D.new()
	m2.albedo_color = Color(0.22, 0.27, 0.20)
	m2.roughness = 1.0
	m2.metallic_specular = 0.0
	mi2.material_override = m2
	add_child(mi2)

	# interior lamps
	var nl := 8
	for i in nl:
		var sf := s0 + span * (float(i) + 0.5) / float(nl)
		var idx: int = track.sample_at_s(sf)
		var p: Vector3 = track.pts[idx] + Vector3(0, 7.6, 0)
		var lamp := OmniLight3D.new()
		lamp.position = p
		lamp.light_color = Color(1.0, 0.86, 0.62)
		lamp.light_energy = 2.2
		lamp.omni_range = 22.0
		add_child(lamp)
	print("TUNNEL: rings=%d lamps=%d" % [rings, nl])

# Which way is away from the loop centre: that side gets the corniche and the
# sea, the other side keeps the residential blocks.
func _compute_sea_side() -> void:
	var c := Vector3.ZERO
	for i in track.count:
		c += track.pts[i]
	c /= float(track.count)
	var mid: int = track.sample_at_s(0.0)
	sea_side = 1.0 if track.nors[mid].dot(track.pts[mid] - c) > 0.0 else -1.0
	print("GEO: sea_side=%.0f" % sea_side)


# Sea in polar coordinates around the loop centre: for every angle the water
# starts a fixed distance outside the track's own radius, so it can never fold
# back over the road (an offset ribbon wide enough to reach the horizon does).
func _sea_polar(shore_gap: float, r_max: float, y: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var inner: Array[Vector3] = []
	var outer: Array[Vector3] = []
	for i in track.count:
		var p: Vector3 = track.pts[i]
		var flat := Vector2(p.x, p.z)
		var d := flat.normalized()
		var r := flat.length() + shore_gap
		inner.append(Vector3(d.x * r, y, d.y * r))
		outer.append(Vector3(d.x * r_max, y, d.y * r_max))
	for i in track.count:
		var i2 := (i + 1) % track.count
		for v in [inner[i], inner[i2], outer[i], inner[i2], outer[i2], outer[i]]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	return st.commit()


const AWNING_COLS := [
	Color(0.55, 0.10, 0.12), Color(0.10, 0.32, 0.22), Color(0.10, 0.20, 0.42),
	Color(0.62, 0.34, 0.10), Color(0.30, 0.12, 0.30), Color(0.12, 0.36, 0.40),
]

const SHOP_WORDS := [
	"بقالة الإبراهيمية", "كافيه البحر", "صيدلية النور", "فرن الأسمر",
	"محل عصام", "بيتزا روميو", "سوبر ماركت", "حلاق الأسطى",
]


func _build_shop_signs(slots: Array) -> void:
	if slots.is_empty():
		return
	var font: Font = null
	if ResourceLoader.exists("res://assets/fonts/cairo-arabic.woff2"):
		font = load("res://assets/fonts/cairo-arabic.woff2")
	var vps: Array = []
	for i in SHOP_WORDS.size():
		var vp := SubViewport.new()
		vp.size = Vector2i(512, 128)
		vp.disable_3d = true
		vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var bg := ColorRect.new()
		bg.color = Color(0, 0, 0, 0)
		bg.size = Vector2(512, 128)
		vp.add_child(bg)
		var lbl := Label.new()
		lbl.text = SHOP_WORDS[i]
		lbl.size = Vector2(512, 128)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 62)
		lbl.add_theme_color_override("font_color", Color(1, 1, 1))
		if font != null:
			lbl.add_theme_font_override("font", font)
		vp.add_child(lbl)
		add_child(vp)
		vps.append(vp)
	await get_tree().process_frame
	await get_tree().process_frame
	var tex: Array = []
	for vp in vps:
		var img: Image = vp.get_texture().get_image() if vp.get_texture() != null else null
		if img != null:
			tex.append(ImageTexture.create_from_image(img))
		vp.queue_free()
	if tex.is_empty():
		print("SIGNS: no textures")
		return
	print("SIGNS: slots=%d textures=%d" % [slots.size(), tex.size()])
	for i in slots.size():
		var slot: Dictionary = slots[i]
		var q := QuadMesh.new()
		q.size = Vector2(float(slot["w"]), 1.20)
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.transform = slot["t"]
		var m := StandardMaterial3D.new()
		m.albedo_texture = tex[i % tex.size()]
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = m
		add_child(mi)


# a ground band on one side of the road: side -1 is the corniche, +1 inland
func _band(a: float, b: float, y: float, uv: float) -> ArrayMesh:
	var la: float = sea_side * a
	var lb: float = sea_side * b
	return track._ribbon(minf(la, lb), maxf(la, lb), y, uv)


func _build_props() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345

	# which side of the loop faces the sea: the outward normal, so the water,
	# the corniche palms and the open view all sit on one side for the whole lap
	var centroid := Vector3.ZERO
	for i in track.count:
		centroid += track.pts[i]
	centroid /= float(track.count)
	var mid: int = track.sample_at_s(0.0)
	var outward := 1.0
	if track.nors[mid].dot(track.pts[mid] - centroid) < 0.0:
		outward = -1.0
	var inland := -outward

	# --- sea, beach, corniche ---
	var out_dir := Vector3(track.nors[mid].x, 0, track.nors[mid].z).normalized() * outward
	var max_r := 0.0
	for i in track.count:
		max_r = maxf(max_r, Vector2(track.pts[i].x - centroid.x, track.pts[i].z - centroid.z).length())
	var proj_max := 0.0
	for i in track.count:
		proj_max = maxf(proj_max, (track.pts[i] - centroid).dot(out_dir))
	var shore_r := proj_max + 45.0
	# --- sidewalk on both sides ---
	var walk_mat := StandardMaterial3D.new()
	walk_mat.albedo_texture = GameTextures.pavement()
	walk_mat.uv1_triplanar = true
	walk_mat.uv1_scale = Vector3(0.6, 0.6, 0.6)
	walk_mat.roughness = 0.95
	for side in [-1.0, 1.0]:
		var walk := MeshInstance3D.new()
		walk.mesh = track._ribbon(side * (Track.ROAD_HALF + Track.KERB_W), side * (Track.ROAD_HALF + Track.KERB_W + 6.0), 0.13, 3.0)
		walk.material_override = walk_mat
		add_child(walk)

	# --- residential blocks, four facade variants ---
	var bodies: Array = []
	var roofs: Array = []
	var tanks: Array = []
	var signs: Array = []
	var sign_cols: Array = []
	var balconies: Array = []
	var awnings: Array = []
	var awning_cols: Array = []
	for v in 4:
		bodies.append([])
	var box := BoxMesh.new()
	box.size = Vector3(1, 1, 1)
	# Two rows: a continuous street wall right behind the sidewalk, and a
	# taller back row for depth. Every block gets its own width, depth, floor
	# count and facade variant, so the street is not a repeated box.
	var placed := 0
	# Front row: a continuous street wall behind the sidewalk on the inland
	# side (the long face runs along the street). Back row: taller blocks for
	# depth. A few blocks sit behind the palms on the sea side so that view is
	# not empty either.
	var row_step := 15.0
	var n_row := int(track.total / row_step)
	for i in n_row:
		var sf := fmod(float(i) * row_step / track.total + rng.randf() * 0.002, 1.0)
		var idx: int = track.sample_at_s(sf)
		var yaw := atan2(track.tans[idx].x, track.tans[idx].z)
		var basis := Basis(Vector3.UP, yaw)
		for side_i in 1:
			var side_dir := -sea_side
			for row in 2:
				if row == 1 and i % 2 == 1:
					continue
				var lat := 0.0
				var floors := 4
				var depth := 13.0
				var front := 18.0
				if row == 0:
					lat = side_dir * (Track.WALL_OFF + 17.5 + rng.randf() * 3.0)
					floors = 3 + int(rng.randf() * 4.0)
					depth = 11.0 + rng.randf() * 5.0
					front = 12.0 + rng.randf() * 5.0
				else:
					lat = side_dir * (Track.WALL_OFF + 30.0 + rng.randf() * 24.0)
					floors = 4 + int(rng.randf() * 3.0)
					depth = 14.0 + rng.randf() * 6.0
					front = 17.0 + rng.randf() * 7.0
				var p := track.point_at(sf, lat)
				var h := floors * 3.1
				var v := int(rng.randf() * 4.0) % 4
				(bodies[v] as Array).append(Transform3D(basis.scaled(Vector3(depth, h, front)), Vector3(p.x, h * 0.5, p.z)))
				roofs.append(Transform3D(basis.scaled(Vector3(depth + 0.6, 0.6, front + 0.6)), Vector3(p.x, h + 0.3, p.z)))
				for t in 1 + int(rng.randf() * 2.0):
					var off := basis * Vector3((rng.randf() - 0.5) * depth * 0.5, 0.0, (rng.randf() - 0.5) * front * 0.5)
					tanks.append(Transform3D(basis, Vector3(p.x + off.x, h + 1.15, p.z + off.z)))
				if row == 0:
					# a real balcony slab sticking out of the street face, one per
					# floor: the facade texture alone reads flat from the chase cam
					var face_b := 1.0 if side_dir > 0.0 else -1.0
					var bofs := basis * Vector3(face_b * (depth * 0.5 + 0.45), 0.0, 0.0)
					var nfl := maxi(1, int(h / 3.1))
					for fl in range(1, nfl):
						balconies.append(Transform3D(basis.scaled(Vector3(1.5, 0.16, front * 0.62)), Vector3(p.x + bofs.x, float(fl) * 3.1 + 0.05, p.z + bofs.z)))
				if row == 0 and rng.randf() > 0.4:
					var face := 1.0 if side_dir > 0.0 else -1.0
					var soff := basis * Vector3(face * (depth * 0.5 + 0.4), 0.0, 0.0)
					signs.append(Transform3D(basis.scaled(Vector3(0.35, 1.2, front * 0.55)), Vector3(p.x + soff.x, 3.7, p.z + soff.z)))
					sign_cols.append(Color(0.10, 0.11, 0.13))
					var aw_out := basis * Vector3(face * 0.62, 0.0, 0.0)
					var aw_b := basis * Basis(Vector3(0, 0, 1), -face * 0.30) * Basis.from_scale(Vector3(1.35, 0.09, front * 0.42))
					awnings.append(Transform3D(aw_b, Vector3(p.x + soff.x + aw_out.x, 2.78, p.z + soff.z + aw_out.z)))
					awning_cols.append(AWNING_COLS[int(rng.randf() * float(AWNING_COLS.size())) % AWNING_COLS.size()])
					if true:
						var lab_out := basis * Vector3(face * 0.30, 0.0, 0.0)
						_sign_slots.append({
							"t": Transform3D(basis * Basis(Vector3.UP, face * PI / 2.0), Vector3(p.x + soff.x + lab_out.x, 3.70, p.z + soff.z + lab_out.z)),
							"w": front * 0.55,
						})
				placed += 1

	var aw_mm := MultiMesh.new()
	aw_mm.transform_format = MultiMesh.TRANSFORM_3D
	aw_mm.use_colors = true
	var aw_box := BoxMesh.new()
	aw_box.size = Vector3(1, 1, 1)
	aw_mm.mesh = aw_box
	aw_mm.instance_count = awnings.size()
	for i in awnings.size():
		aw_mm.set_instance_transform(i, awnings[i])
		aw_mm.set_instance_color(i, awning_cols[i])
	var aw_mi := MultiMeshInstance3D.new()
	aw_mi.multimesh = aw_mm
	var aw_mat := StandardMaterial3D.new()
	aw_mat.vertex_color_use_as_albedo = true
	aw_mat.roughness = 0.85
	aw_mi.material_override = aw_mat
	add_child(aw_mi)

	if not balconies.is_empty():
		var bal_mm := MultiMesh.new()
		bal_mm.transform_format = MultiMesh.TRANSFORM_3D
		var bal_box := BoxMesh.new()
		bal_box.size = Vector3(1, 1, 1)
		bal_mm.mesh = bal_box
		bal_mm.instance_count = balconies.size()
		for i in balconies.size():
			bal_mm.set_instance_transform(i, balconies[i])
		var bal_mi := MultiMeshInstance3D.new()
		bal_mi.multimesh = bal_mm
		var bal_mat := StandardMaterial3D.new()
		bal_mat.albedo_color = Color(0.84, 0.82, 0.77)
		bal_mat.roughness = 0.9
		bal_mi.material_override = bal_mat
		add_child(bal_mi)
		print("BALCONIES: %d" % balconies.size())

	print("BLDCOUNT v0=%d v1=%d v2=%d v3=%d roofs=%d tanks=%d signs=%d" % [bodies[0].size(), bodies[1].size(), bodies[2].size(), bodies[3].size(), roofs.size(), tanks.size(), signs.size()])
	for v in 4:
		var list: Array = bodies[v]
		if list.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = box
		mm.instance_count = list.size()
		var trng := RandomNumberGenerator.new()
		trng.seed = 4200 + v
		for i in list.size():
			mm.set_instance_transform(i, list[i])
			var k := 0.90 + trng.randf() * 0.18
			mm.set_instance_color(i, Color(k, k * (0.98 + trng.randf() * 0.04), k * (0.96 + trng.randf() * 0.05)))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = GameTextures.facade(v)
		# world-space mapping: one tile is four floors (12.4 m), so the window
		# rows line up whatever the block's height and width are
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3(0.081, 0.081, 0.081)
		mat.roughness = 0.72
		mat.metallic_specular = 0.35
		mat.vertex_color_use_as_albedo = true
		mmi.material_override = mat
		add_child(mmi)

	var roof_mm := MultiMesh.new()
	roof_mm.transform_format = MultiMesh.TRANSFORM_3D
	roof_mm.mesh = box
	roof_mm.instance_count = roofs.size()
	for i in roofs.size():
		roof_mm.set_instance_transform(i, roofs[i])
	var roof_node := MultiMeshInstance3D.new()
	roof_node.multimesh = roof_mm
	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = Color(0.80, 0.78, 0.72)
	roof_mat.roughness = 0.9
	roof_node.material_override = roof_mat
	add_child(roof_node)

	var tank_mesh := CylinderMesh.new()
	tank_mesh.top_radius = 0.9
	tank_mesh.bottom_radius = 0.9
	tank_mesh.height = 1.8
	var tank_mm := MultiMesh.new()
	tank_mm.transform_format = MultiMesh.TRANSFORM_3D
	tank_mm.mesh = tank_mesh
	tank_mm.instance_count = maxi(1, tanks.size())
	for i in tanks.size():
		tank_mm.set_instance_transform(i, tanks[i])
	var tank_node := MultiMeshInstance3D.new()
	tank_node.multimesh = tank_mm
	var tank_mat := StandardMaterial3D.new()
	tank_mat.albedo_color = Color(0.85, 0.86, 0.88)
	tank_mat.metallic = 0.3
	tank_mat.roughness = 0.5
	tank_node.material_override = tank_mat
	add_child(tank_node)

	var sign_box := BoxMesh.new()
	sign_box.size = Vector3(1, 1, 1)
	var sign_mm := MultiMesh.new()
	sign_mm.transform_format = MultiMesh.TRANSFORM_3D
	sign_mm.use_colors = true
	sign_mm.mesh = sign_box
	sign_mm.instance_count = maxi(1, signs.size())
	for i in signs.size():
		sign_mm.set_instance_transform(i, signs[i])
		sign_mm.set_instance_color(i, sign_cols[i])
	var sign_node := MultiMeshInstance3D.new()
	sign_node.multimesh = sign_mm
	var sign_mat := StandardMaterial3D.new()
	sign_mat.vertex_color_use_as_albedo = true
	sign_mat.roughness = 0.6
	sign_node.material_override = sign_mat
	add_child(sign_node)

	# --- palms along the corniche ---
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.16
	trunk_mesh.bottom_radius = 0.30
	trunk_mesh.height = 7.5
	var trunks: Array = []
	var palm_bases: Array = []
	var np := int(track.total / 8.5)
	for i in np:
		var idx: int = track.sample_at_s(float(i) * 8.5 / track.total)
		var lat_p: float = 19.5 + float(i % 3) * 2.6
		if i % 2 == 1:
			lat_p = 26.0
		if i % 3 == 2:
			lat_p = 15.5
		var base: Vector3 = track.pts[idx] + track.nors[idx] * sea_side * lat_p
		var h_k := 0.9 + float(i % 3) * 0.1
		trunks.append(Transform3D(Basis().scaled(Vector3(1.0, h_k, 1.0)), base + Vector3(0, 3.75 * h_k, 0)))
		palm_bases.append([base, 7.4 * h_k, i])
	var trunk_mm := MultiMesh.new()
	trunk_mm.transform_format = MultiMesh.TRANSFORM_3D
	trunk_mm.mesh = trunk_mesh
	trunk_mm.instance_count = trunks.size()
	for i in trunks.size():
		trunk_mm.set_instance_transform(i, trunks[i])
	var trunk_node := MultiMeshInstance3D.new()
	trunk_node.multimesh = trunk_mm
	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.34, 0.28, 0.20)
	trunk_mat.roughness = 0.98
	trunk_node.material_override = trunk_mat
	add_child(trunk_node)

	# Fronds: two bent cards per frond, all baked into one mesh and textured with
	# a leaf texture under alpha scissor. The green sphere crown is gone, so the
	# palm no longer reads as a lollipop.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e in palm_bases:
		var base: Vector3 = e[0]
		var top: Vector3 = base + Vector3(0, float(e[1]), 0)
		var pi: int = e[2]
		var nfr := 7
		for k in nfr:
			var a := TAU * float(k) / float(nfr) + float(pi) * 0.61
			var droop := deg_to_rad(-12.0 - 15.0 * float(k % 3))
			var dir := Vector3(sin(a), 0.0, cos(a))
			var len_f := 3.3 + float((pi + k) % 3) * 0.35
			var wid := 2.75
			var side := Vector3(-dir.z, 0.0, dir.x)
			var root := top + dir * 0.18
			var fmid := root + dir * (len_f * 0.5 * cos(droop)) + Vector3(0, len_f * 0.5 * sin(droop) + 0.18, 0)
			var tip := fmid + dir * (len_f * 0.5 * cos(droop)) + Vector3(0, len_f * 0.5 * sin(droop) - 0.12, 0)
			var shade := 0.78 + 0.22 * float((pi * 3 + k) % 4) / 3.0
			for sg in [[root, fmid, 0.0, 0.5], [fmid, tip, 0.5, 1.0]]:
				var p0: Vector3 = sg[0]
				var p1: Vector3 = sg[1]
				var u0: float = sg[2]
				var u1: float = sg[3]
				var w0 := wid * (1.0 if u0 < 0.01 else 0.86)
				var w1 := wid * (0.86 if u1 < 0.9 else 0.22)
				var col := Color(0.52 * shade, 0.92 * shade, 0.50 * shade)
				var q := [
					[p0 - side * w0 * 0.5, Vector2(u0, 0.0)],
					[p0 + side * w0 * 0.5, Vector2(u0, 1.0)],
					[p1 + side * w1 * 0.5, Vector2(u1, 1.0)],
					[p1 - side * w1 * 0.5, Vector2(u1, 0.0)],
				]
				for t in [0, 1, 2, 0, 2, 3]:
					st.set_color(col)
					st.set_uv(q[t][1])
					st.set_normal(Vector3.UP)
					st.add_vertex(q[t][0])
	var frond_mesh := st.commit()
	var frond_mat := StandardMaterial3D.new()
	frond_mat.albedo_texture = GameTextures.frond()
	frond_mat.albedo_color = Color(0.72, 1.0, 0.70)
	frond_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	frond_mat.alpha_scissor_threshold = 0.35
	frond_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	frond_mat.vertex_color_use_as_albedo = true
	frond_mat.roughness = 1.0
	frond_mat.metallic_specular = 0.0
	frond_mat.backlight_enabled = GS.quality != "low"
	frond_mat.backlight = Color(0.30, 0.42, 0.16)
	var frond_node := MeshInstance3D.new()
	frond_node.mesh = frond_mesh
	frond_node.material_override = frond_mat
	add_child(frond_node)

	# --- white balustrade along the corniche edge ---
	var post_box := BoxMesh.new()
	post_box.size = Vector3(0.16, 1.1, 0.16)
	var rail_box := BoxMesh.new()
	rail_box.size = Vector3(1, 1, 1)
	var post_list: Array = []
	var rail_list: Array = []
	var rstep := 2.2
	var nr := int(track.total / rstep)
	for i in nr:
		var idx: int = track.sample_at_s(float(i) * rstep / track.total)
		var p: Vector3 = track.pts[idx] + track.nors[idx] * sea_side * 27.4
		var yaw := atan2(track.tans[idx].x, track.tans[idx].z)
		var b := Basis(Vector3.UP, yaw)
		post_list.append(Transform3D(Basis(), p + Vector3(0, 0.71, 0)))
		rail_list.append(Transform3D(b.scaled(Vector3(0.10, 0.10, rstep + 0.35)), p + Vector3(0, 1.18, 0)))
	var rail_mat := StandardMaterial3D.new()
	rail_mat.albedo_color = Color(0.94, 0.94, 0.92)
	rail_mat.roughness = 0.7
	for pair in [[post_box, post_list], [rail_box, rail_list]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = pair[0]
		var lst: Array = pair[1]
		mm.instance_count = lst.size()
		for i in lst.size():
			mm.set_instance_transform(i, lst[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = rail_mat
		add_child(mmi)

	# --- street lamps (unchanged geometry, fewer of them on the sea side) ---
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
	var n := int(track.total / 30.0)
	for i in n:
		for side in [-1.0, 1.0]:
			var idx := track.sample_at_s((i * 30.0 + (15.0 if side > 0.0 else 0.0)) / track.total)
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
	# parapet cap: a lighter stone band on top of the wall, so the barrier reads
	# as built rather than as a plain slab
	var cap_mat := StandardMaterial3D.new()
	cap_mat.albedo_color = Color(0.99, 0.98, 0.94)
	cap_mat.roughness = 0.65
	for side in [-1.0, 1.0]:
		var cap := MeshInstance3D.new()
		cap.mesh = track._ribbon(side * (Track.WALL_OFF - 0.22), side * (Track.WALL_OFF + 0.22), Track.WALL_H + 0.04, 2.0)
		cap.material_override = cap_mat
		add_child(cap)
	# roadside density (plan item 6): reflector posts just outside the wall
	_build_delineators(9.0, Track.WALL_OFF + 0.55, Color(0.92, 0.92, 0.90))


## Short reflector posts just outside the wall on both sides. MultiMesh, so the
## whole lap costs two draw calls. Placed from the track frame, never hand-set.
func _build_delineators(step: float, lat_off: float, col: Color) -> void:
	if track == null:
		return
	var n := int(track.total / step)
	if n < 2:
		return
	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.09, 0.85, 0.09)
	var pm := MultiMesh.new()
	pm.transform_format = MultiMesh.TRANSFORM_3D
	pm.mesh = post_mesh
	pm.instance_count = n * 2
	var band_mesh := BoxMesh.new()
	band_mesh.size = Vector3(0.115, 0.16, 0.115)
	var bm := MultiMesh.new()
	bm.transform_format = MultiMesh.TRANSFORM_3D
	bm.mesh = band_mesh
	bm.instance_count = n * 2
	var k := 0
	for i in n:
		var idx: int = track.sample_at_s((float(i) * step) / track.total)
		for side in [-1.0, 1.0]:
			var base: Vector3 = track.pts[idx] + track.nors[idx] * side * lat_off
			pm.set_instance_transform(k, Transform3D(Basis(), base + Vector3(0, 0.42, 0)))
			bm.set_instance_transform(k, Transform3D(Basis(), base + Vector3(0, 0.74, 0)))
			k += 1
	var pmi := MultiMeshInstance3D.new()
	pmi.multimesh = pm
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = col
	pmat.roughness = 0.7
	pmi.material_override = pmat
	add_child(pmi)
	var bmi := MultiMeshInstance3D.new()
	bmi.multimesh = bm
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.85, 0.12, 0.10)
	bmat.emission_enabled = true
	bmat.emission = Color(0.55, 0.05, 0.04)
	bmat.emission_energy_multiplier = 0.6
	bmi.material_override = bmat
	add_child(bmi)
	print("DELIN: step=%.1f lat=%.2f count=%d" % [step, lat_off, n * 2])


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
		c.car_color = PLAYER_RED if i == local_index else COLORS[i]
		c.tint_index = i
		# full-detail model for the player, the lighter one for the AI cars
		c.detailed = (i == local_index) and not ("--nocarconcept" in OS.get_cmdline_user_args())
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
		car_input.append({})
		car_is_remote.append(false)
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


func _build_back_button() -> void:
	back_btn = Button.new()
	back_btn.text = "MENU"
	back_btn.position = Vector2(568, 14)
	back_btn.size = Vector2(144, 46)
	back_btn.add_theme_font_size_override("font_size", 20)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.45)
	sb.set_corner_radius_all(12)
	back_btn.add_theme_stylebox_override("normal", sb)
	var sbp := sb.duplicate()
	sbp.bg_color = Color(1, 1, 1, 0.25)
	back_btn.add_theme_stylebox_override("pressed", sbp)
	back_btn.add_theme_stylebox_override("hover", sb)
	back_btn.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	back_btn.visible = false
	back_btn.pressed.connect(_back_to_menu)
	ui.add_child(back_btn)


func _back_to_menu() -> void:
	if net != null:
		net.close()
	get_tree().reload_current_scene()




# --- street traffic: fixed lane, fixed speed, real collisions ---------------
# Nothing here is random, so a --test run stays reproducible.
func _build_traffic() -> void:
	var n := 6
	var traffic_mat := StandardMaterial3D.new()
	traffic_mat.vertex_color_use_as_albedo = true
	traffic_mat.metallic = 0.30
	traffic_mat.roughness = 0.34
	var traffic_cols := [
		Color(0.90, 0.90, 0.88), Color(0.74, 0.20, 0.17), Color(0.20, 0.34, 0.58),
		Color(0.24, 0.25, 0.27), Color(0.86, 0.73, 0.20), Color(0.33, 0.52, 0.40),
	]
	for i in n:
		var t := {}
		t["s"] = fmod(float(i) / float(n) + 0.07, 1.0)
		t["lane"] = 7.8 if i % 2 == 0 else -7.8
		t["speed"] = 24.0 + float(i % 3) * 2.0
		var root := Node3D.new()
		var body := MeshInstance3D.new()
		body.mesh = TrafficMesh.build(traffic_cols[i % traffic_cols.size()])
		body.material_override = traffic_mat
		root.add_child(body)
		add_child(root)
		t["node"] = root
		traffic.append(t)
	_update_traffic(0.0)


func _update_traffic(dt: float) -> void:
	for t in traffic:
		t["s"] = fmod(float(t["s"]) + float(t["speed"]) * dt / track.total, 1.0)
		var p := track.point_at(float(t["s"]), float(t["lane"]))
		var idx: int = track.sample_at_s(float(t["s"]))
		var node: Node3D = t["node"]
		node.position = Vector3(p.x, track.height_at(float(t["s"])), p.z)
		node.rotation.y = atan2(track.tans[idx].x, track.tans[idx].z)


func _build_camera() -> void:
	cam = Camera3D.new()
	cam.fov = 68.0
	cam.near = 0.3
	cam.far = 12000.0 if map_kind == "mountain" else 900.0
	add_child(cam)


func _snap_camera() -> void:
	var c := cars[local_index]
	cam_yaw = c.yaw
	cam_roll = 0.0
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
		if idx < car_is_remote.size() and car_is_remote[idx]:
			return car_input[idx] if idx < car_input.size() else {}
		if drivers[idx] != null:
			return drivers[idx].control(cars[idx], car_s[idx], FIXED)
		return {}
	if drivers[idx] != null:
		return drivers[idx].control(cars[idx], car_s[idx], FIXED)
	return _local_input()


func _local_input() -> Dictionary:
	if _net_test_client != "":
		return _test_autopilot_control()
	var throttle := 0.0
	var brake := 0.0
	var steer := 0.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or hud.touch["gas"]:
		throttle = 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or hud.touch["brake"]:
		brake = 1.0
	# +steer turns the car towards its own right axis in the physics (yaw
	# grows), which is the LEFT side of the screen for the chase camera, so the
	# left control sends +1 and the right control sends -1. This is the only
	# place the sign is set: the touch path, the keyboard and the network
	# client all go through here.
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or hud.touch["left"]:
		steer += 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or hud.touch["right"]:
		steer -= 1.0
	var nos: bool = hud.touch["nitro"] or Input.is_key_pressed(KEY_SHIFT) or Input.is_key_pressed(KEY_N)
	return {"throttle": throttle, "brake": brake, "steer": steer, "nitro": nos}


func _physics_process(delta: float) -> void:
	if state == 3:
		return
	if state == 0:
		countdown -= delta
		if countdown <= 0.0:
			state = 1
			sim_time = 0.0
			if _net_test_client != "":
				print("CLIENT: countdown done, racing")
			for i in cars.size():
				car_lap_start[i] = 0.0
		return

	if net != null and net.is_client():
		if state == 1:
			net.send_control(_local_input())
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
	# sim_time is the snapshot clock as well as the race clock, so it keeps
	# running after the local car finishes: otherwise every packet after the
	# finish carries the same timestamp and clients stop updating.
	sim_time += dt
	_update_traffic(dt)
	for i in cars.size():
		var c := cars[i]
		if drivers[i] != null and not traffic.is_empty():
			var pr0 := track.project(c.pos, car_hint[i])
			var gap := 1e9
			var pick: Dictionary = {}
			for t in traffic:
				var ahead: float = Track.delta_s(pr0["s"], float(t["s"])) * track.total
				var dl: float = float(pr0["lat"]) - float(t["lane"])
				if ahead > -4.0 and ahead < 46.0 and absf(dl) < 3.8 and ahead < gap:
					gap = ahead
					pick = t
			if pick.is_empty():
				drivers[i].avoid_lat = 0.0
				drivers[i].slow = false
			else:
				# pass on the inside: the side that points at the road centre
				var tl: float = float(pick["lane"])
				drivers[i].avoid_lat = (-1.0 if tl > 0.0 else 1.0) * 3.2
				drivers[i].slow = gap < 14.0
		var ctrl := _read_input(i)
		if car_done[i]:
			c.update_car(dt, 0.0, 0.4, 0.0, false, 1.0)
			continue
		var pr := track.project(c.pos, car_hint[i])
		car_hint[i] = pr["i"]
		c.slope = track.slope_at(pr["s"])
		var lat := absf(pr["lat"])
		var grip := 1.0
		if lat > Track.ROAD_HALF + Track.KERB_W:
			grip = 0.55
		elif lat > Track.ROAD_HALF:
			grip = 0.82
		c.update_car(dt, ctrl.get("throttle", 0.0), ctrl.get("brake", 0.0), ctrl.get("steer", 0.0), false, grip, ctrl.get("nitro", false))
		if _topspeed and i == local_index:
			c.v_long = 58.0
			c.nitro_t = 1.0
		if _crashtest != 0.0 and i == local_index:
			ctrl = {"throttle": 1.0, "brake": 0.0, "steer": _crashtest, "nitro": false}
		var pr2 := track.project(c.pos, car_hint[i])
		car_hint[i] = pr2["i"]
		c.pos.y = track.height_at(pr2["s"])
		var impact := c.hit_wall(pr2["lat"], Track.WALL_OFF - 1.6)
		if _traffictest and i == local_index and not traffic.is_empty() and sim_time > 0.6 and sim_time < 0.62:
			var tt: Dictionary = traffic[0]
			var tp := track.point_at(float(tt["s"]), float(tt["lane"]))
			c.pos = Vector3(tp.x, 0.0, tp.z)
			c.v_long = float(tt["speed"])
			pr2 = track.project(c.pos, car_hint[i])
			car_hint[i] = pr2["i"]
			print("TT: placed player behind traffic lane=%.1f s=%.3f ts=%.3f" % [float(tt["lane"]), float(pr2["s"]), float(tt["s"])])
		# street traffic: circle-vs-circle in the track frame. Only the human
		# car for now: the AI has no overtaking yet, so a collision for it just
		# turns the race into a demolition derby.
		# street traffic: a real hit, measured in world space so it does not
		# depend on the track projection. Only the human car for now: the AI
		# has no overtaking yet, so collisions for it turn the race into a
		# demolition derby.
		if not test_mode:
			for t in traffic:
				var tnode: Node3D = t["node"]
				var rel := Vector3(c.pos.x - tnode.position.x, 0.0, c.pos.z - tnode.position.z)
				if rel.length() < 3.4:
					var right := Vector3(cos(c.yaw), 0.0, -sin(c.yaw))
					var d := signf(rel.dot(right))
					var was: float = c.crash_t
					c.trigger_crash(d if d != 0.0 else 1.0)
					if c.crash_t > was:
						if i < _crash_n.size():
							_crash_n[i] = int(_crash_n[i]) + 1
						if _traffictest:
							print("TT: traffic crash triggered crash_t=%.2f dir=%.0f dist=%.2f" % [c.crash_t, c.crash_dir, rel.length()])
					break
		if impact > 0.4 and i == local_index:
			shake = minf(1.0, shake + impact * 0.06)
		car_s[i] = pr2["s"]
		if drivers[i] != null:
			var v := absf(c.v_long)
			stuck_t[i] = stuck_t[i] + (dt if v < 2.0 else -dt * 0.5)
			if stuck_t[i] > 2.2:
				_reset_car(i)
				stuck_t[i] = 0.0
		# checkpoints: still counted after the local car finishes, so the rest of
		# the field (other peers included) can complete their own races
		if state == 1 or state == 2:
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
	if net != null and net.is_host() and net.started:
		_net_steps += 1
		if _net_steps % 6 == 0:
			var packet := _build_packet()
			net.broadcast_snapshot(packet)
			if _net_test_host:
				print(_packet_line("SYNC", packet))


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
	if test_mode:
		print("RESULT: place=%d best=%.2f total=%.2f times=%s" % [car_place[local_index], car_best[local_index], car_total[local_index], str(car_times[local_index])])
		print("TEST: done")
		get_tree().quit(0)
		return
	if _net_test_host:
		print("HOST RESULT: place=%d best=%.2f total=%.2f" % [car_place[local_index], car_best[local_index], car_total[local_index]])
	_show_results()


func _show_results() -> void:
	var place: int = car_place[local_index]
	var txt := "RACE COMPLETE\n%d%s PLACE\nBEST LAP %s\nTOTAL %s\n\nTAP TO RACE AGAIN" % [
		place, _suffix(place), hud.fmt_time(car_best[local_index] * 1000.0), hud.fmt_time(car_total[local_index] * 1000.0)]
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
	var online := net != null and net.is_online()
	if state == 2 and not online and event is InputEventScreenTouch and event.pressed:
		get_tree().reload_current_scene()
	if state == 2 and not online and event is InputEventKey and event.pressed and event.keycode == KEY_ENTER:
		get_tree().reload_current_scene()
	if event is InputEventKey and event.pressed and event.keycode == KEY_R:
		_reset_car(local_index)
	if event is InputEventKey and event.pressed and event.keycode == KEY_C:
		cycle_camera()


func _process(delta: float) -> void:
	_perf_frames += 1
	if shot_mode:
		_max_roll = maxf(_max_roll, absf(cam_roll))
	if shot_mode and not _perf_done and _perf_frames == 35:
		_perf_done = true
		print("CAMDBG: max_roll_deg=%.2f cam_dist=%.2f fov=%.1f steer=%.2f yawrate=%.3f" % [rad_to_deg(_max_roll), cam.position.distance_to(cars[local_index].pos), cam.fov, cars[local_index].steer_angle, cars[local_index].yaw_rate])
		print("PERF: map=%s draw_calls=%d objects=%d prims=%d" % [map_kind,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	if cars.is_empty():
		return
	if _aerial:
		return
	if _net_test_host or _net_test_client != "":
		_net_tick(delta)
	if net != null and net.is_client():
		interp.tick(delta)
		_apply_client_snapshot()
	for i in cars.size():
		cars[i].apply_visual(delta)
	if _touchtest:
		_touchtest_tick(delta)
	if state == 3:
		menu_t += delta
		var c0 := cars[local_index]
		var ang := menu_t * 0.22
		var r := 11.0
		cam.position = Vector3(c0.pos.x + sin(ang) * r, 3.4 + sin(menu_t * 0.5) * 0.5, c0.pos.z + cos(ang) * r)
		cam.look_at(Vector3(c0.pos.x, 1.1, c0.pos.z), Vector3.UP)
		Audio.active = false
		return

	if cam_locked:
		return
	var c := cars[local_index]
	var f := Vector3(sin(c.yaw), 0, cos(c.yaw))
	if cam_mode == 2:
		cam.position = Vector3(c.pos.x, 1.18, c.pos.z) + f * 1.35
		cam_yaw = c.yaw
	else:
		# speed pulls the camera back and up a little: the car gets smaller in
		# frame and the road rushes at you (plan item 1)
		var speed_t := clampf(c.kmh() / 160.0, 0.0, 1.15)
		var back := (7.6 if cam_mode == 1 else 4.30) + 0.55 * speed_t
		var up := (2.55 if cam_mode == 1 else 1.86) + 0.22 * speed_t
		# The camera yaw lags the car a little and catches up: the car rotates
		# in frame through the corner, then the camera swings in behind it.
		cam_yaw = lerp_angle(cam_yaw, c.yaw, 1.0 - exp(-delta * 9.0))
		var cf := Vector3(sin(cam_yaw), 0, cos(cam_yaw))
		var desired := Vector3(c.pos.x, up, c.pos.z) - cf * back
		# drift: the camera hangs off to the outside a little, so the slide reads
		var drift_want := Vector3.ZERO
		if c.drifting:
			var r := Vector3(cos(c.yaw), 0, -sin(c.yaw))
			drift_want = r * clampf(-c.v_lat * 0.10, -1.6, 1.6)
		_drift_off = _drift_off.lerp(drift_want, 1.0 - exp(-delta * 4.0))
		# The camera is bolted to the car: smoothing the whole position used to
		# leave it v/6.5 metres behind (8.5 m at 200 km/h), so the car looked
		# like it was driving away when the throttle went down.
		# ~0.1 s of lag when the throttle goes down: the car pulls away first
		var acc := (c.v_long - _prev_vlong) / maxf(delta, 0.0001)
		_prev_vlong = c.v_long
		var lag_t := clampf(acc * 0.012, 0.0, 0.55)
		_cam_lag = lerpf(_cam_lag, lag_t, 1.0 - exp(-delta * (6.0 if lag_t > _cam_lag else 3.0)))
		desired -= cf * _cam_lag
		cam.position = desired + _drift_off + Vector3(0, c.pos.y, 0)
	if sign_cam and not _sign_slots.is_empty():
		var st: Transform3D = _sign_slots[0]["t"]
		cam.global_position = st.origin + st.basis.z * 9.0 + Vector3(0, 1.2, 0)
		cam.look_at(st.origin, Vector3.UP)
		cam.fov = 52.0
		return
	if shake > 0.001:
		cam.position.x += randf_range(-1, 1) * shake * 0.3
		cam.position.y += randf_range(-1, 1) * shake * 0.2
		shake *= exp(-delta * 6.0)
	var look_dir := Vector3(sin(cam_yaw), 0, cos(cam_yaw))
	var look := Vector3(c.pos.x, 0.95 + c.pos.y, c.pos.z) + look_dir * (24.0 if cam_mode == 2 else 5.2)
	cam_look = cam_look.lerp(look, 1.0 - exp(-delta * (40.0 if cam_mode == 2 else 26.0)))
	cam.look_at(cam_look, Vector3.UP)
	# bank into the corner like the reference footage: the horizon tilts, the
	# car stays put. Cosmetic, capped at five degrees.
	var roll_t := 0.0
	if cam_mode != 2:
		roll_t = clampf(-c.steer_angle * 0.115 - c.v_lat * 0.010, -0.09, 0.09)
	cam_roll = lerpf(cam_roll, roll_t, 1.0 - exp(-delta * 5.0))
	if absf(cam_roll) > 0.0005:
		cam.rotate_object_local(Vector3(0, 0, 1), cam_roll)
	# 62 deg parked -> 82 deg at 160 km/h, with a curve so the low end stays calm
	# Camera shake (plan item 5): a low-frequency wobble that grows with speed,
	# a rumble on nitro and a short pulse on impact. Kept slow on purpose so it
	# reads as the car working, not as motion sickness.
	if cam_mode != 2:
		var spd := clampf(c.kmh() / 180.0, 0.0, 1.15)
		var shake_amt := deg_to_rad(lerpf(0.02, 0.25, spd)) + shake * deg_to_rad(1.2)
		if c.nitro_t > 0.0:
			shake_amt *= 1.6
		_shake_t += delta * 16.0
		var nx := sin(_shake_t * 1.7) * 0.6 + sin(_shake_t * 3.1) * 0.4
		var ny := cos(_shake_t * 2.3) * 0.6 + sin(_shake_t * 4.7) * 0.4
		cam.rotate_object_local(Vector3.RIGHT, nx * shake_amt)
		cam.rotate_object_local(Vector3.UP, ny * shake_amt)
	var fov_t := 50.0 + 19.0 * pow(clampf(c.kmh() / 160.0, 0.0, 1.15), 0.85)
	if c.drifting:
		fov_t += 3.0
	if c.nitro_t > 0.0:
		fov_t += 4.0
	cam.fov = lerpf(cam.fov, fov_t, 1.0 - exp(-delta * 3.0))
	if _topspeed:
		_dbg_n += 1
		if _dbg_n % 15 == 0:
			var pa := cam.unproject_position(c.pos + Vector3(0, 0.2, 0))
			var pb := cam.unproject_position(c.pos + Vector3(0, 1.6, 0))
			print("CAMDBG kmh=%.0f dist=%.2f fov=%.1f car_px=%.1f" % [c.kmh(), cam.position.distance_to(c.pos), cam.fov, pa.distance_to(pb)])
	if _crashtest != 0.0:
		_dbg_n += 1
		if _dbg_n % 10 == 0:
			print("CRASHDBG t=%.2f kmh=%.0f vlat=%.2f crash_t=%.2f roll=%.2f" % [sim_time, c.kmh(), c.v_lat, c.crash_t, c.roll])
	if _fx_mat != null:
		var kmh := c.kmh()
		var low := GS.quality == "low"
		var lt := clampf((kmh - 100.0) / 80.0, 0.0, 1.0)
		var bt := clampf((kmh - 120.0) / 60.0, 0.0, 1.0)
		_fx_mat.set_shader_parameter("lines", 0.0 if low else lt * 0.9)
		_fx_mat.set_shader_parameter("blur", 0.0 if low else bt * 6.0)
		var vs := get_viewport().get_visible_rect().size
		_fx_mat.set_shader_parameter("aspect", vs.x / maxf(1.0, vs.y))
		_fx_rect.visible = (not low) and state == 1 and lt > 0.001
	if _probe != null and quality != "low":
		_probe.position = c.pos + Vector3(0, 1.0, 0)
		_probe_t += delta
		if _probe_t > 1.0:
			_probe_t = 0.0
			_probe.update_mode = ReflectionProbe.UPDATE_ONCE
	# --- item 7: rpm strip + drift score ---
	var kmh_now := c.kmh()
	if kmh_now < 1.0 or c.v_long < -0.6:
		hud.show_rpm(clampf(absf(c.v_long) / 20.0, 0.0, 1.0))
	else:
		hud.show_rpm(0.12 + clampf(fmod(kmh_now, 42.0) / 42.0, 0.0, 1.0) * 0.88)
	if c.drifting and kmh_now > 35.0:
		drift_mult = clampf(1.0 + absf(c.slip) * 2.2, 1.0, 5.0)
		drift_score += kmh_now * delta * 1.6 * drift_mult
		drift_idle = 0.0
	else:
		drift_idle += delta
		if drift_idle > 1.4:
			drift_score = 0.0
			drift_mult = 1.0
	hud.show_drift(drift_score, drift_idle < 0.25, drift_mult)
	hud.show_nitro(c.nitro, c.drifting)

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

	var kmh_a := c.kmh()
	var gear_a := clampi(1 + int(kmh_a / 42.0), 1, 6)
	var lo_a := float(gear_a - 1) * 42.0
	Audio.gear = gear_a
	Audio.rpm = clampf(0.16 + (kmh_a - lo_a) / 42.0 * 0.84, 0.0, 1.0)
	var thr_a: float = _read_input(local_index).get("throttle", 0.0)
	if _prev_thr > 0.45 and thr_a < 0.1 and Audio.rpm > 0.62:
		Audio.pop()
	_prev_thr = thr_a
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
			# frame capture is done by --write-movie; get_viewport().get_texture()
			# .get_image() never returns on this headless setup.
			print("SHOT window done t=%.2f" % shot_t)
			get_tree().quit(0)


## --touchtest: proves the touch path end to end without a device. Starts the
## race, then injects real InputEventScreenTouch events on the on-screen pedals
## and prints what the HUD dict, the physics and the nitro tank actually did.
func _touchtest_tick(delta: float) -> void:
	_tt_t += delta
	match _tt_phase:
		0:
			if state != 1:
				return
			print("TT: racing. hud.visible=%s local=%d drivers0=%s" % [str(hud.visible), local_index, str(drivers[0])])
			_tt_touch("gas", true, 0)
			_tt_phase = 1
			_tt_t = 0.0
		1:
			if int(_tt_t * 2.0) != int((_tt_t - delta) * 2.0):
				var right := Vector3(cos(cars[0].yaw), 0, -sin(cars[0].yaw))
				var pc := cam.unproject_position(cars[0].pos)
				var pr2 := cam.unproject_position(cars[0].pos + right * 6.0)
				print("SCREEN car_x=%.0f right_axis_x=%.0f width=%.0f -> car's own right axis is on the %s of the screen" % [pc.x, pr2.x, get_viewport().get_visible_rect().size.x, "LEFT" if pr2.x < pc.x else "RIGHT"])
				var pr := track.project(cars[0].pos, car_hint[0])
				print("TTS: t=%.1f s=%.1f lat=%.2f v_long=%.2f v_lat=%.2f yaw=%.2f" % [_tt_t, pr["s"], pr["lat"], cars[0].v_long, cars[0].v_lat, cars[0].yaw])
			if _tt_t > 3.0:
				print("TT: gas 3s  v_long=%.2f kmh=%d touch=%s" % [cars[0].v_long, int(cars[0].kmh()), str(hud.touch)])
				_tt_touch("left", true, 1)
				_tt_touch("brake", true, 2)
				_tt_phase = 2
				_tt_t = 0.0
		2:
			if int(_tt_t * 2.0) != int((_tt_t - delta) * 2.0):
				print("TT: drift t=%.1f drifting=%s slip=%.3f v_lat=%.2f yaw_rate=%.2f nitro=%.2f" % [_tt_t, str(cars[0].drifting), cars[0].slip, cars[0].v_lat, cars[0].yaw_rate, cars[0].nitro])
			if _tt_t > 2.0:
				print("TT: drift end nitro=%.2f" % cars[0].nitro)
				_tt_touch("left", false, 1)
				_tt_touch("brake", false, 2)
				var before := cars[0].v_long
				_tt_touch("nitro", true, 3)
				print("TT: NOS pressed  v_long_before=%.2f nitro=%.2f" % [before, cars[0].nitro])
				_tt_phase = 3
				_tt_t = 0.0
		3:
			if int(_tt_t * 2.0) != int((_tt_t - delta) * 2.0):
				print("TT: boost t=%.1f nitro_t=%.2f v_long=%.2f fov=%.1f" % [_tt_t, cars[0].nitro_t, cars[0].v_long, cam.fov])
			if _tt_t > 1.6:
				_tt_touch("nitro", false, 3)
				_tt_touch("gas", false, 0)
				print("TT: done v_long=%.2f nitro=%.2f touch=%s" % [cars[0].v_long, cars[0].nitro, str(hud.touch)])
				get_tree().quit(0)


func _tt_touch(key: String, pressed: bool, index: int) -> void:
	var label: String = {"gas": "GAS", "brake": "BRK", "nitro": "NOS", "left": "\u25C0", "right": "\u25B6"}[key]
	for n in hud.find_children("*", "Button", true, false):
		if n.text == label:
			var ev := InputEventScreenTouch.new()
			ev.index = index
			ev.position = n.get_global_rect().get_center()
			ev.pressed = pressed
			Input.parse_input_event(ev)
			return


func _on_pick_map(mi: int) -> void:
	if GS.selected_map == mi:
		return
	GS.selected_map = mi
	GS.save()
	get_tree().reload_current_scene()


func _on_pick_car(ci: int) -> void:
	if GS.selected_car == ci:
		return
	GS.selected_car = ci
	GS.save()
	get_tree().reload_current_scene()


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

	var lan := Button.new()
	lan.text = "LAN RACE"
	lan.position = Vector2(400, 330)
	lan.size = Vector2(220, 74)
	lan.add_theme_font_size_override("font_size", 26)
	var lsb := StyleBoxFlat.new()
	lsb.bg_color = Color(1, 1, 1, 0.12)
	lsb.set_corner_radius_all(14)
	lan.add_theme_stylebox_override("normal", lsb)
	var lsp := lsb.duplicate()
	lsp.bg_color = Color(1, 1, 1, 0.24)
	lan.add_theme_stylebox_override("pressed", lsp)
	lan.add_theme_stylebox_override("hover", lsb)
	lan.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	lan.pressed.connect(_open_lobby)
	menu.add_child(lan)

	# --- map picker ---
	var mlab := Label.new()
	mlab.text = "MAP"
	mlab.add_theme_font_size_override("font_size", 16)
	mlab.add_theme_color_override("font_color", Color(1, 1, 1, 0.55))
	mlab.position = Vector2(566, 484)
	menu.add_child(mlab)
	var map_names := ["CORNICHE", "MOUNTAIN ROAD"]
	for mi in 2:
		var mb := Button.new()
		mb.text = map_names[mi]
		mb.position = Vector2(566 + mi * 214, 506)
		mb.size = Vector2(200, 46)
		mb.add_theme_font_size_override("font_size", 17)
		var msb := StyleBoxFlat.new()
		var sel := GS.selected_map == mi
		msb.bg_color = Color(1.0, 0.68, 0.18) if sel else Color(1, 1, 1, 0.12)
		msb.set_corner_radius_all(12)
		mb.add_theme_stylebox_override("normal", msb)
		var msbp := msb.duplicate()
		msbp.bg_color = Color(1.0, 0.82, 0.45) if sel else Color(1, 1, 1, 0.24)
		mb.add_theme_stylebox_override("pressed", msbp)
		mb.add_theme_stylebox_override("hover", msbp)
		mb.add_theme_color_override("font_color", Color(0.12, 0.08, 0.03) if sel else Color(1, 1, 1, 0.9))
		mb.pressed.connect(_on_pick_map.bind(mi))
		menu.add_child(mb)

	# --- garage: pick the car ---
	var clab := Label.new()
	clab.text = "GARAGE"
	clab.add_theme_font_size_override("font_size", 16)
	clab.add_theme_color_override("font_color", Color(1, 1, 1, 0.55))
	clab.position = Vector2(84, 508)
	menu.add_child(clab)
	var car_names := ["FERRARI 458"]
	for ci in car_names.size():
		var cb := Button.new()
		cb.text = car_names[ci]
		cb.position = Vector2(84 + ci * 214, 530)
		cb.size = Vector2(200, 46)
		cb.add_theme_font_size_override("font_size", 17)
		var csb := StyleBoxFlat.new()
		var csel := int(GS.selected_car) == ci
		csb.bg_color = Color(1.0, 0.68, 0.18) if csel else Color(1, 1, 1, 0.12)
		csb.set_corner_radius_all(12)
		cb.add_theme_stylebox_override("normal", csb)
		var csbp := csb.duplicate()
		csbp.bg_color = Color(1.0, 0.82, 0.45) if csel else Color(1, 1, 1, 0.24)
		cb.add_theme_stylebox_override("pressed", csbp)
		cb.add_theme_stylebox_override("hover", csbp)
		cb.add_theme_color_override("font_color", Color(0.12, 0.08, 0.03) if csel else Color(1, 1, 1, 0.9))
		cb.pressed.connect(_on_pick_car.bind(ci))
		menu.add_child(cb)

	var free := Button.new()
	free.text = "FREE DRIVE"
	free.position = Vector2(640, 330)
	free.size = Vector2(220, 74)
	free.add_theme_font_size_override("font_size", 24)
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(1, 1, 1, 0.12)
	fsb.set_corner_radius_all(14)
	free.add_theme_stylebox_override("normal", fsb)
	var fsp := fsb.duplicate()
	fsp.bg_color = Color(1, 1, 1, 0.24)
	free.add_theme_stylebox_override("pressed", fsp)
	free.add_theme_stylebox_override("hover", fsb)
	free.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	free.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/World.tscn"))
	menu.add_child(free)

	var rec := Label.new()
	rec.name = "Record"
	var best := GS.best_lap
	rec.text = "BEST LAP  " + (fmt_time(best) if best > 0.0 else "--:--.---")
	rec.add_theme_font_size_override("font_size", 20)
	rec.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	rec.position = Vector2(84, 430)
	menu.add_child(rec)

	var qrow := HBoxContainer.new()
	qrow.position = Vector2(84, 468)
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
	hint.position = Vector2(84, 592)
	menu.add_child(hint)

	var ver := Label.new()
	ver.text = "v" + GS.version
	ver.add_theme_font_size_override("font_size", 12)
	ver.add_theme_color_override("font_color", Color(1, 1, 1, 0.25))
	ver.position = Vector2(1180, 690)
	menu.add_child(ver)

	ui.add_child(menu)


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
	if lobby:
		lobby.visible = false
	if net != null and net.is_client():
		# A client never simulates: every car is driven by the host's snapshots,
		# so no local AI is allowed to touch them.
		for i in cars.size():
			drivers[i] = null
		interp.reset()
	for i in car_input.size():
		car_input[i] = {}
	if net != null:
		for i in cars.size():
			var ci := i
			for p in net.players:
				if int(p["car"]) == i:
					ci = int(p["color"])
			cars[i].set_tint(ci)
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
	hud.clear_touch()
	hud.visible = true
	if back_btn == null:
		_build_back_button()
	back_btn.visible = true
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
			if sun:
				sun.shadow_enabled = false
				sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		"med":
			vp.msaa_3d = Viewport.MSAA_2X
			if sun:
				sun.shadow_enabled = true
				sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		_:
			vp.msaa_3d = Viewport.MSAA_4X
			if sun:
				sun.shadow_enabled = true
				sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	if sun:
		# four cascades spend their resolution close to the camera, so the far
		# plane can reach further without the near shadows going soft
		sun.directional_shadow_max_distance = 160.0 if q == "high" else (90.0 if q == "med" else 60.0)
		sun.directional_shadow_blend_splits = q == "high"
		sun.shadow_blur = 1.6 if q == "high" else 1.0
	if _sea_mat != null:
		_sea_mat.set_shader_parameter("detail", 1.0 if q != "low" else 0.0)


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
	print("TEST: steps=%d sim=%.4f cars=%d traffic_crashes=%s" % [steps, sim_time, cars.size(), str(_crash_n)])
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

# ---------------------------------------------------------------------------
# LAN session wiring. The race loop above knows only local_index and
# peer_to_car; everything about peers lives in NetSession (net/session.gd).
# ---------------------------------------------------------------------------

func _read_net_args() -> void:
	var args := OS.get_cmdline_user_args()
	_net_test_host = "--test-net-host" in args
	for i in args.size():
		if args[i] == "--test-net-client" and i + 1 < args.size():
			_net_test_client = args[i + 1]
		elif args[i] == "--net-speed" and i + 1 < args.size():
			_net_speed = maxf(1.0, float(args[i + 1]))
	if _net_speed > 1.0:
		Engine.time_scale = _net_speed
	_net_start_ms = Time.get_ticks_msec()


func _setup_net() -> void:
	net = NetSession.new()
	add_child(net)                 # same node path on both peers, so rpcs resolve
	net.lobby_changed.connect(_on_lobby_changed)
	net.joined.connect(_on_joined)
	net.join_failed.connect(_on_join_failed)
	net.race_started.connect(_on_race_started)
	net.snapshot_received.connect(_on_snapshot)
	net.peer_control.connect(_on_peer_control)
	net.peer_left.connect(_on_peer_left)
	net.closed.connect(_on_net_closed)


func _setup_lobby() -> void:
	lobby = NetLobby.new()
	lobby.build()
	lobby.visible = false
	ui.add_child(lobby)
	lobby.host_pressed.connect(_on_lobby_host)
	lobby.join_pressed.connect(_on_lobby_join)
	lobby.ready_pressed.connect(func(r: bool) -> void: net.set_ready(r))
	lobby.start_pressed.connect(func() -> void: net.start_race())
	lobby.back_pressed.connect(_on_lobby_back)


func _open_lobby() -> void:
	if lobby == null:
		return
	if menu:
		menu.visible = false
	lobby.visible = true
	lobby.set_status("host a room, or paste the code the host gives you")


func _on_lobby_back() -> void:
	if net != null:
		net.close()
	if lobby:
		lobby.visible = false
	if menu:
		menu.visible = true


func _on_lobby_host(player_name: String, color: int) -> void:
	net.create_server(NetSession.DEFAULT_PORT, player_name if player_name != "" else "HOST", color)
	if net.code != "":
		lobby.set_code(net.code, "%s:%d" % [net.host_ip, net.host_port])
	else:
		lobby.set_status("could not host: " + net.last_error)


func _on_lobby_join(target: String, player_name: String, color: int) -> void:
	if target == "":
		lobby.set_status("paste the host's code first")
		return
	lobby.set_status("joining %s ..." % target)
	net.join(target, player_name if player_name != "" else "PLAYER", color)


func _on_lobby_changed(players: Array, started: bool) -> void:
	peer_to_car.clear()
	var me := multiplayer.get_unique_id()
	for i in car_is_remote.size():
		car_is_remote[i] = false
	for p in players:
		var car := int(p["car"])
		peer_to_car[int(p["id"])] = car
		if int(p["id"]) == me:
			local_index = car
		elif car < car_is_remote.size():
			car_is_remote[car] = true
	if lobby != null:
		lobby.refresh(players, started, me, net.is_host())


func _on_joined(index: int) -> void:
	local_index = index
	if _net_test_client != "":
		print("CLIENT: joined as car %d (local_index=%d)" % [index + 1, index])
	if lobby != null:
		lobby.set_status("joined as car %d" % (index + 1))
	if net != null and net.is_client():
		net.set_ready(true)


func _on_join_failed(reason: String) -> void:
	if lobby != null:
		lobby.set_status("join failed: " + reason)


func _on_race_started() -> void:
	if _net_test_client != "":
		print("CLIENT: host started the race")
	if lobby:
		lobby.visible = false
	_start_race()


func _on_net_closed(reason: String) -> void:
	if _net_failed:
		return
	if _net_test_client != "" and state != 2:
		_net_failed = true
		printerr("CLIENT FAIL: connection closed before the finish (%s)" % reason)
		get_tree().quit(1)
		return
	if lobby != null:
		lobby.visible = true
		lobby.set_status(reason)


func _on_snapshot(server_time: float, packet: PackedFloat32Array) -> void:
	interp.push(server_time, packet)
	_snap_count += 1
	if _net_test_client != "":
		print(_packet_line("SYNC", packet))


func _on_peer_control(peer_id: int, control: Dictionary) -> void:
	var car := car_index_for_peer(peer_id)
	if car >= 0 and car < car_input.size():
		car_input[car] = control


func _on_peer_left(peer_id: int) -> void:
	var car := car_index_for_peer(peer_id)
	if net != null and net.is_host() and car >= 0 and car != local_index:
		if car < car_is_remote.size():
			car_is_remote[car] = false
		drivers[car] = AIDriver.new(track, 0.9, 0.0)
		print("NET: peer %d left, car %d handed to the AI" % [peer_id, car])


# --- packets ----------------------------------------------------------------

func _build_packet() -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(NetProtocol.PACKET_FIELDS)
	a[0] = float(NetProtocol.VERSION)
	a[1] = sim_time
	for i in cars.size():
		var packed := NetProtocol.pack_car(cars[i], car_lap[i], car_cp[i], car_place[i], car_best[i], car_lap_start[i], car_total[i], car_done[i])
		var off := NetProtocol.HEADER_FIELDS + i * NetProtocol.CAR_FIELDS
		for k in NetProtocol.CAR_FIELDS:
			a[off + k] = packed[k]
	return a


## One line per packet, identical on the host that sends it and the client that
## receives it, so the two process logs can be diffed directly.
func _packet_line(tag: String, packet: PackedFloat32Array) -> String:
	var parts := PackedStringArray()
	parts.append("%s t=%.4f" % [tag, packet[1]])
	for i in cars.size():
		var off := NetProtocol.HEADER_FIELDS + i * NetProtocol.CAR_FIELDS
		parts.append("c%d=%.4f,%.4f:L%dP%d" % [i, packet[off], packet[off + 1], int(packet[off + 7]), int(packet[off + 9])])
	return " ".join(parts)


# --- client side ------------------------------------------------------------

## The client does not simulate. It plays the host's stream back 100 ms late and
## copies the race state (lap, checkpoint, place, best, totals) out of the same
## packet, so every array the HUD reads keeps its meaning.
func _apply_client_snapshot() -> void:
	var packet := interp.sample()
	if packet.size() < NetProtocol.PACKET_FIELDS:
		return
	sim_time = interp.render_time()
	for i in cars.size():
		var st := NetProtocol.unpack_car(packet, NetProtocol.HEADER_FIELDS + i * NetProtocol.CAR_FIELDS)
		cars[i].apply_snapshot(st)
		car_lap[i] = st["lap"]
		car_cp[i] = st["cp"]
		car_place[i] = st["place"]
		car_best[i] = st["best"]
		car_lap_start[i] = st["lap_start"]
		car_total[i] = st["total"]
		car_done[i] = st["done"]
	if _net_test_client != "":
		_render_log += 1
		if _render_log % 30 == 0:
			print("RENDER t=%.4f c%d=%.4f,%.4f" % [sim_time, local_index, cars[local_index].pos.x, cars[local_index].pos.z])
		# Guard: race state must arrive as a step, never blended. A fractional
		# done flag is what a misaligned interpolation looks like.
		var raw_done: float = packet[NetProtocol.HEADER_FIELDS + local_index * NetProtocol.CAR_FIELDS + 13]
		if raw_done > 0.001 and raw_done < 0.999:
			printerr("CLIENT FAIL: done flag arrived interpolated (%.3f)" % raw_done)
			get_tree().quit(1)
			return
	if state == 1 and car_done[local_index]:
		_finish_client()


func _finish_client() -> void:
	state = 2
	finished_at = sim_time
	if _net_test_client != "":
		print("CLIENT RESULT: place=%d best=%.2f total=%.2f" % [car_place[local_index], car_best[local_index], car_total[local_index]])
	_show_results()


# --- two-process test drivers ----------------------------------------------
#   host:   --test-net-host
#   client: --test-net-client 127.0.0.1:47810
# Both accept --net-speed N, which scales Engine.time_scale so a three lap race
# fits in a test run. Both print SYNC lines in the same format.

func _net_tick(delta: float) -> void:
	# Wall clock for the connection timeouts: Engine.time_scale would otherwise
	# make a 25 second timeout expire in four seconds.
	_net_t = (Time.get_ticks_msec() - _net_start_ms) / 1000.0
	if _net_test_host:
		if not _net_booted:
			_net_booted = true
			net.create_server(NetSession.DEFAULT_PORT, "HOST", 0)
			drivers[local_index] = AIDriver.new(track, 0.95, 0.0)
			print("HOST: room open code=%s at %s:%d" % [net.code, net.host_ip, net.host_port])
			return
		if not net.is_online():
			return
		if not net.started:
			if net.can_start() and net.players.size() >= 2:
				print("HOST: %d player(s) ready, starting" % net.players.size())
				net.start_race()
			elif _net_t > 40.0:
				printerr("HOST FAIL: nobody joined and readied in %.0f s wall" % _net_t)
				get_tree().quit(1)
			return
		if state == 2:
			# Linger a few seconds of wall clock after the last car finishes, so
			# the client renders the final snapshot before the host disappears.
			if _all_done():
				if _net_all_done_ms == 0:
					_net_all_done_ms = Time.get_ticks_msec()
					print("HOST: every car finished")
				elif Time.get_ticks_msec() - _net_all_done_ms > 3000:
					print("HOST PASS: race finished, done=%s laps=%s places=%s bests=%s totals=%s snapshots=%d" % [str(car_done), str(car_lap), str(car_place), str(car_best), str(car_total), _net_steps / 6])
					get_tree().quit(0)
			elif _net_t > 120.0:
				printerr("HOST FAIL: grace expired, done=%s laps=%s" % [str(car_done), str(car_lap)])
				get_tree().quit(1)
	elif _net_test_client != "":
		if not _net_booted:
			_net_booted = true
			print("CLIENT: joining %s" % _net_test_client)
			net.join(_net_test_client, "CLIENT", 1)
			return
		if not net.is_online():
			return
		if not _disc_reported and _net_t > 4.0:
			_disc_reported = true
			print("CLIENT: discovery found %d room(s) %s" % [net.discovered.size(), str(net.discovered)])
		if not net.started:
			if _net_t > 40.0:
				printerr("CLIENT FAIL: never reached a started race (%.0f s wall, online=%s)" % [_net_t, str(net.is_online())])
				get_tree().quit(1)
			return
		if state == 2:
			if _net_all_done_ms == 0:
				_net_all_done_ms = Time.get_ticks_msec()
			elif Time.get_ticks_msec() - _net_all_done_ms > 500:
				print("CLIENT PASS: finished as car %d, snapshots=%d" % [local_index + 1, _snap_count])
				get_tree().quit(0)


func _all_done() -> bool:
	for d in car_done:
		if not d:
			return false
	return true


## Test only: the client has no human, so it drives its own car with the same AI
## the opponents use and sends that control over the wire. That exercises the
## whole path: client input -> host sim -> snapshot -> client HUD.
func _test_autopilot_control() -> Dictionary:
	if _test_autopilot == null:
		_test_autopilot = AIDriver.new(track, 0.95, 0.0)
	var pr := track.project(cars[local_index].pos, _test_hint)
	_test_hint = pr["i"]
	return _test_autopilot.control(cars[local_index], pr["s"], FIXED)
