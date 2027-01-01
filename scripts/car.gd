extends Node3D
class_name Car

# --- state ---
var pos := Vector3.ZERO
var yaw := 0.0
var v_long := 0.0
var v_lat := 0.0
var yaw_rate := 0.0
var steer_angle := 0.0
var wheel_spin := 0.0
const CRASH_TIME := 1.7
var roll := 0.0
var crash_t := 0.0
var crash_dir := 1.0
var pitch := 0.0
var slope := 0.0           # road gradient under the car (dh/ds), 0 on the coast
var susp_y := 0.0          # body height, sprung towards pos.y (visual only)
var susp_v := 0.0

# --- nitro / drift (simulated state: they change how the car moves) ---
var nitro := 0.34          # 0..1 tank; starts with one boost, refilled by drifting and time
var nitro_t := 0.0         # seconds of boost left
var drifting := false      # brake + turn above a speed threshold
var drift_t := 0.0         # how long the slide stays alive after the brake
var slip := 0.0            # signed slip angle in radians (HUD / camera)
const NITRO_BOOST_T := 1.2     # one press burns this long
const NITRO_COST := 0.34       # of a full tank per press
const NITRO_PUSH := 14.0       # m/s^2 extra while boosting
const NITRO_TOP := 1.22        # speed ceiling multiplier while boosting

# --- tuning (arcade) ---
var wheelbase := 2.72
var max_steer := 0.60
var max_lat_accel := 15.0
var power_accel := 10.6
var max_speed := 68.0
var brake_accel := 19.0
var reverse_accel := 6.5
var reverse_max := 13.0
var grip_damp := 11.0
var drag_k := 0.00105
var roll_k := 0.055

# --- visuals ---
var body: Node3D
var wheels: Array[Node3D] = []
var brake_mat: StandardMaterial3D
var car_color := Color(1.0, 0.54, 0.12)


## The car body is a real CC0 model (mint.gg, glTF 2.0, 1.9 MB, ~19k tris).
## If the file is missing the old box car is built instead, so the game still runs.
const CAR_GLB := "res://models/red-sports-car.glb"
# Car Concept by Eric Chadwick, from the Khronos glTF sample assets,
# CC BY 4.0 - see models/car_concept/LICENSE.md
const CAR_CONCEPT := "res://assets/car_merged.res"
const CAR_LENGTH := 4.4
## the paint is baked into the model's diffuse map, so a colour is a texture
## variant rather than a tint: red is the original, the other three are hue
## shifted copies of it (see models/red-sports-car_diffuse_*.jpg)
const TINT_NAMES := ["orange", "blue", "red", "yellow"]

var tint_index := -1
var detailed := true   # the player car carries the full-detail model


func build_visual() -> void:
	if _build_model():
		return
	_build_box_car()


func _build_model() -> bool:
	# full-resolution Car Concept (213k tris), merged by material so the car
	# costs 23 draw calls instead of 109
	var concept: Resource = load(CAR_CONCEPT) if detailed else null
	if concept is ArrayMesh:
		body = Node3D.new()
		add_child(body)
		var cm := MeshInstance3D.new()
		cm.name = "ConceptBody"
		cm.mesh = concept
		body.add_child(cm)
		var cbox: AABB = (concept as ArrayMesh).get_aabb()
		if cbox.size.z > 0.01:
			var cs := CAR_LENGTH / cbox.size.z
			cm.scale = Vector3.ONE * cs
			print("CONCEPT: aabb=%s cs=%.3f surfs=%d" % [cbox.size, cs, (concept as ArrayMesh).get_surface_count()])
		# the merged mesh is already centred on x/z and sits on y=0
		_build_lamps()
		_setup_paint()
		return true
	var ps := load(CAR_GLB)
	if not (ps is PackedScene):
		push_warning("car model missing, using boxes")
		return false
	var model := (ps as PackedScene).instantiate() as Node3D
	if model == null:
		return false
	body = Node3D.new()
	add_child(body)
	body.add_child(model)
	var box := _visual_aabb(model)
	if box.size.z < 0.01:
		return false
	var s := CAR_LENGTH / box.size.z
	model.scale = Vector3.ONE * s
	box = _visual_aabb(model)
	var c := box.get_center()
	model.position.x -= c.x
	model.position.z -= c.z
	model.position.y -= box.position.y
	_face_forward(model)
	_build_lamps()
	_setup_paint()
	return true


func set_tint(idx: int) -> void:
	tint_index = idx
	if body != null:
		_setup_paint()


## Clear coat is what makes car paint read as paint instead of plastic: a thin
## glossy layer over the base colour. The whole car shares one material, so the
## wheels and glass get a little of it too.
func _setup_paint() -> void:
	if body == null:
		return
	var tex: Texture2D = null
	if tint_index >= 0 and tint_index < TINT_NAMES.size():
		tex = load("res://models/red-sports-car_diffuse_%s.jpg" % TINT_NAMES[tint_index]) as Texture2D
	var q: String = GS.quality if GS != null else "med"
	for mi in _find_meshes(body):
		var mm := mi.mesh
		if mm != null and mm.get_surface_count() > 1:
			# multi-material model: repaint only the body panels, leave glass,
			# rims, brakes, lights and interior alone
			for si in mm.get_surface_count():
				var sm0 := mm.surface_get_material(si)
				if sm0 == null:
					continue
				var nm := sm0.resource_name
				if nm.find("Glass") >= 0 and sm0 is StandardMaterial3D:
					var g2 := (sm0 as StandardMaterial3D).duplicate() as StandardMaterial3D
					g2.albedo_color = Color(0.03, 0.04, 0.05)
					g2.albedo_texture = null
					g2.metallic = 0.9
					g2.roughness = 0.07
					g2.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
					g2.cull_mode = BaseMaterial3D.CULL_DISABLED
					g2.grow = 0.006
					mi.set_surface_override_material(si, g2)
					continue
				if nm.find("Paint") < 0 and nm.find("Panel Sides") < 0:
					continue
				var pm := ShaderMaterial.new()
				pm.shader = load("res://shaders/car_paint.gdshader")
				if sm0 is StandardMaterial3D and (sm0 as StandardMaterial3D).albedo_texture != null:
					pm.set_shader_parameter("albedo_tex", (sm0 as StandardMaterial3D).albedo_texture)
					pm.set_shader_parameter("tint", car_color)
				else:
					pm.set_shader_parameter("tint", car_color)
				pm.set_shader_parameter("flake_strength", 0.10 if q == "high" else (0.05 if q == "med" else 0.0))
				pm.set_shader_parameter("flake_scale", 320.0)
				pm.set_shader_parameter("clearcoat_amt", 0.95 if q == "high" else 0.8)
				pm.set_shader_parameter("rough", 0.26)
				mi.set_surface_override_material(si, pm)
			continue
		var mat := mi.get_active_material(0)
		if not (mat is StandardMaterial3D):
			continue
		if q != "low":
			# clearcoat paint with metal flakes, in one shader so the flakes do
			# not need a second UV set
			var sm := ShaderMaterial.new()
			sm.shader = load("res://shaders/car_paint.gdshader")
			var src := (mat as StandardMaterial3D)
			var atex: Texture2D = tex if tex != null else src.albedo_texture
			if atex != null:
				sm.set_shader_parameter("albedo_tex", atex)
			sm.set_shader_parameter("tint", car_color if tex == null else Color(1, 1, 1))
			sm.set_shader_parameter("flake_strength", 0.10 if q == "high" else 0.05)
			sm.set_shader_parameter("flake_scale", 320.0)
			sm.set_shader_parameter("clearcoat_amt", 0.95 if q == "high" else 0.8)
			sm.set_shader_parameter("rough", 0.28)
			mi.set_surface_override_material(0, sm)
			continue
		var m2 := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
		if tex != null:
			m2.albedo_texture = tex
		m2.clearcoat_enabled = true
		m2.clearcoat = 0.75
		m2.clearcoat_roughness = 0.12
		m2.roughness = minf(m2.roughness, 0.42)
		mi.set_surface_override_material(0, m2)


func _apply_tint(idx: int) -> void:
	if idx < 0 or idx >= TINT_NAMES.size():
		return
	var tex := load("res://models/red-sports-car_diffuse_%s.jpg" % TINT_NAMES[idx]) as Texture2D
	if tex == null:
		push_warning("missing tint texture for " + TINT_NAMES[idx])
		return
	for mi in _find_meshes(body):
		var mat := mi.get_active_material(0)
		if mat is ShaderMaterial:
			(mat as ShaderMaterial).set_shader_parameter("albedo_tex", tex)
			(mat as ShaderMaterial).set_shader_parameter("tint", Color(1, 1, 1))
		elif mat is StandardMaterial3D:
			var m2 := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
			m2.albedo_texture = tex
			mi.set_surface_override_material(0, m2)


func _find_meshes(root: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			out.append(n as MeshInstance3D)
		for ch in n.get_children():
			stack.append(ch)
	return out


## The GLB's nose points -Z; the game drives along +Z, so flip it once here.
func _face_forward(model: Node3D) -> void:
	model.rotation.y = 0.0


func _visual_aabb(root: Node3D) -> AABB:
	var box := AABB()
	var first := true
	# the car is not in the scene tree yet, so global_transform is unusable:
	# walk the node chain and accumulate the local transforms by hand
	var stack: Array = [[root, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var e: Array = stack.pop_back()
		var n: Node = e[0]
		var xf: Transform3D = (e[1] as Transform3D) * (n as Node3D).transform
		if n is MeshInstance3D:
			var b: AABB = xf * (n as MeshInstance3D).get_aabb()
			box = b if first else box.merge(b)
			first = false
		for ch in n.get_children():
			if ch is Node3D:
				stack.append([ch, xf])
	return box


func _build_lamps() -> void:
	var head := StandardMaterial3D.new()
	head.albedo_color = Color(1, 0.98, 0.9)
	head.emission_enabled = true
	head.emission = Color(1, 0.95, 0.82)
	head.emission_energy_multiplier = 3.2
	brake_mat = StandardMaterial3D.new()
	brake_mat.albedo_color = Color(0.32, 0.02, 0.0)
	brake_mat.emission_enabled = true
	brake_mat.emission = Color(1, 0.1, 0.05)
	brake_mat.emission_energy_multiplier = 2.4
	for s in [-1.0, 1.0]:
		_box(body, Vector3(0.42, 0.10, 0.05), Vector3(s * 0.60, 0.62, 2.16), head)
		_box(body, Vector3(0.50, 0.09, 0.05), Vector3(s * 0.58, 0.70, -2.14), brake_mat)


func _build_box_car() -> void:
	body = Node3D.new()
	add_child(body)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = car_color
	paint.metallic = 0.55
	paint.roughness = 0.3
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.08, 0.09, 0.1)
	dark.metallic = 0.4
	dark.roughness = 0.5
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.05, 0.07, 0.1)
	glass.metallic = 0.9
	glass.roughness = 0.1

	_box(body, Vector3(1.88, 0.44, 4.4), Vector3(0, 0.56, 0), paint)
	_box(body, Vector3(1.80, 0.20, 4.15), Vector3(0, 0.32, 0), dark)
	_box(body, Vector3(1.72, 0.16, 1.45), Vector3(0, 0.79, 1.30), paint)
	_box(body, Vector3(1.72, 0.16, 1.05), Vector3(0, 0.80, -1.55), paint)
	_box(body, Vector3(1.58, 0.50, 1.95), Vector3(0, 1.02, -0.22), paint)
	_box(body, Vector3(1.60, 0.42, 1.80), Vector3(0, 1.06, -0.24), glass)
	_box(body, Vector3(1.42, 0.10, 1.30), Vector3(0, 1.28, -0.30), paint)
	_box(body, Vector3(1.84, 0.30, 0.34), Vector3(0, 0.50, 2.15), paint)
	_box(body, Vector3(1.92, 0.07, 0.42), Vector3(0, 0.32, 2.22), dark)
	_box(body, Vector3(1.84, 0.32, 0.32), Vector3(0, 0.52, -2.12), paint)
	_box(body, Vector3(1.62, 0.06, 0.42), Vector3(0, 1.06, -2.02), dark)
	for s in [-1.0, 1.0]:
		_box(body, Vector3(0.10, 0.16, 2.4), Vector3(s * 0.94, 0.30, 0), dark)
		_box(body, Vector3(0.26, 0.10, 0.16), Vector3(s * 1.02, 0.94, 0.62), dark)
		_box(body, Vector3(0.07, 0.26, 0.12), Vector3(s * 0.62, 0.92, -2.02), dark)

	var head := StandardMaterial3D.new()
	head.albedo_color = Color(1, 0.98, 0.85)
	head.emission_enabled = true
	head.emission = Color(1, 0.95, 0.8)
	head.emission_energy_multiplier = 2.5
	brake_mat = StandardMaterial3D.new()
	brake_mat.albedo_color = Color(0.35, 0.02, 0.0)
	brake_mat.emission_enabled = true
	brake_mat.emission = Color(1, 0.1, 0.05)
	brake_mat.emission_energy_multiplier = 1.4
	for s in [-1.0, 1.0]:
		_box(body, Vector3(0.44, 0.13, 0.06), Vector3(s * 0.62, 0.72, 2.28), head)
		_box(body, Vector3(0.52, 0.11, 0.06), Vector3(s * 0.58, 0.78, -2.26), brake_mat)

	var tire := StandardMaterial3D.new()
	tire.albedo_color = Color(0.06, 0.06, 0.07)
	tire.roughness = 0.95
	var rim := StandardMaterial3D.new()
	rim.albedo_color = Color(0.6, 0.64, 0.7)
	rim.metallic = 0.9
	rim.roughness = 0.25
	var spots := [[-0.92, 1.42], [0.92, 1.42], [-0.94, -1.44], [0.94, -1.44]]
	for sp in spots:
		var pivot := Node3D.new()
		pivot.position = Vector3(sp[0], 0.35, sp[1])
		add_child(pivot)
		var wheel := Node3D.new()
		pivot.add_child(wheel)
		var t := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.35
		cyl.bottom_radius = 0.35
		cyl.height = 0.27
		cyl.radial_segments = 16
		t.mesh = cyl
		t.rotation.z = PI / 2
		t.material_override = tire
		wheel.add_child(t)
		var r := MeshInstance3D.new()
		var cyl2 := CylinderMesh.new()
		cyl2.top_radius = 0.21
		cyl2.bottom_radius = 0.21
		cyl2.height = 0.28
		cyl2.radial_segments = 10
		r.mesh = cyl2
		r.rotation.z = PI / 2
		r.material_override = rim
		wheel.add_child(r)
		wheels.append(wheel)


func _box(parent: Node3D, size: Vector3, at: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = at
	mi.material_override = mat
	parent.add_child(mi)


func reset_at(p: Vector3, y: float) -> void:
	pos = p
	yaw = y
	v_long = 0.0
	v_lat = 0.0
	yaw_rate = 0.0
	steer_angle = 0.0
	roll = 0.0
	pitch = 0.0


func speed() -> float:
	return sqrt(v_long * v_long + v_lat * v_lat)


func kmh() -> float:
	return absf(v_long) * 3.6


## --- snapshot boundary -------------------------------------------------------
## The dynamic state of the car: every value update_car() reads or writes that
## changes where the car goes next. x/z + yaw + v_long + v_lat + yaw_rate are
## the five numbers that describe it. steer_angle is the sixth and is real
## state, not decoration: update_car() filters the steering input into it over
## time, so dropping it makes a replayed car steer differently (the replay test
## in main.gd measures that drift).
##
## wheel_spin, roll and pitch are cosmetic and stay local to each peer.
## pos.y is not simulated; it stays 0 and is not part of the snapshot.
func snapshot() -> Dictionary:
	return {
		"x": pos.x,
		"z": pos.z,
		"yaw": yaw,
		"v_long": v_long,
		"v_lat": v_lat,
		"yaw_rate": yaw_rate,
		"steer_angle": steer_angle,
		"nitro": nitro,
		"nitro_t": nitro_t,
		"drift_t": drift_t,
	}


func apply_snapshot(s: Dictionary) -> void:
	pos.x = s["x"]
	pos.z = s["z"]
	yaw = s["yaw"]
	v_long = s["v_long"]
	v_lat = s["v_lat"]
	yaw_rate = s["yaw_rate"]
	steer_angle = s.get("steer_angle", 0.0)
	nitro = s.get("nitro", 0.0)
	nitro_t = s.get("nitro_t", 0.0)
	drift_t = s.get("drift_t", 0.0)


func update_car(dt: float, throttle: float, brake: float, steer: float, handbrake: bool, grip: float, nitro_in := false) -> void:
	# after a hard hit the car is out of control for a moment: no throttle, no
	# steering, just the slide and the roll-over
	if crash_t > 0.0:
		crash_t = maxf(0.0, crash_t - dt)
		throttle = 0.0
		brake = 0.55
		steer = 0.0
		nitro_in = false
	var spd := absf(v_long)
	# Steering is already progressive and speed sensitive: the input is a
	# target angle that shrinks with speed, and the wheel turns towards it
	# instead of snapping (dt * 13).
	var steer_target := steer * max_steer / (1.0 + spd * 0.030)
	steer_angle += (steer_target - steer_angle) * minf(1.0, dt * 13.0)

	# Drift: holding the brake through a corner above 8 m/s lets the rear go.
	# The lateral budget drops, so the tail steps out and the car keeps
	# rotating; releasing the brake brings the grip straight back.
	# a stab of brake starts the slide, and it stays alive for a moment so the
	# car keeps rotating after the brake is released (that is what makes it
	# drivable rather than a single frame of lost grip)
	if brake > 0.25 and absf(steer) > 0.30 and spd > 8.0:
		drift_t = 0.8
	drifting = drift_t > 0.0 and spd > 6.0
	if drifting:
		drift_t = maxf(0.0, drift_t - dt)
	var lat_factor := 1.0
	var damp_factor := 1.0
	if drifting:
		lat_factor = 0.35
		damp_factor = 0.18
	elif handbrake:
		lat_factor = 0.62     # unchanged from before this change
		damp_factor = 0.34

	var needed := (v_long * v_long * tan(steer_angle)) / wheelbase
	var lat_max := max_lat_accel * grip * lat_factor
	var lat_used := clampf(needed, -lat_max, lat_max)
	var yaw_target := lat_used / maxf(3.2, spd) * (1.0 if v_long >= 0.0 else -1.0)
	if drifting:
		yaw_target *= 1.30
	elif handbrake:
		yaw_target *= 1.32
	yaw_rate += (yaw_target - yaw_rate) * minf(1.0, dt * 10.0)
	var old_yaw := yaw
	yaw += yaw_rate * dt

	var fo := Vector2(sin(old_yaw), cos(old_yaw))
	var ro := Vector2(cos(old_yaw), -sin(old_yaw))
	var vx := fo.x * v_long + ro.x * v_lat
	var vz := fo.y * v_long + ro.y * v_lat
	var fn := Vector2(sin(yaw), cos(yaw))
	var rn := Vector2(cos(yaw), -sin(yaw))
	v_long = fn.x * vx + fn.y * vz
	v_lat = rn.x * vx + rn.y * vz

	var a := 0.0
	var power_fade := 1.0 - pow(clampf(v_long / max_speed, 0.0, 1.0), 2.2)
	if throttle > 0.0:
		a += throttle * power_accel * maxf(0.0, power_fade) * grip
	if brake > 0.0:
		if v_long > 0.6:
			a -= brake * brake_accel
		else:
			a -= brake * reverse_accel * (1.0 - clampf(-v_long / reverse_max, 0.0, 1.0))
	a -= v_long * roll_k
	a -= signf(v_long) * v_long * v_long * drag_k
	if grip < 0.9:
		a -= signf(v_long) * 3.2
	# gravity along the road grade: uphill slows you down, downhill pulls you
	a -= 9.81 * sin(slope)
	v_long += a * dt
	if v_long < -reverse_max:
		v_long = -reverse_max

	var damp := 1.0 - exp(-grip_damp * grip * damp_factor * dt)
	var dv := -v_lat * damp
	var max_dv := max_lat_accel * grip * (0.5 if handbrake else 1.0) * dt
	v_lat += clampf(dv, -max_dv, max_dv)

	# --- nitro ---
	if nitro_in and nitro_t <= 0.0 and nitro >= NITRO_COST:
		nitro -= NITRO_COST
		nitro_t = NITRO_BOOST_T
	if nitro_t > 0.0:
		nitro_t = maxf(0.0, nitro_t - dt)
		var top := max_speed * NITRO_TOP
		if v_long < top:
			v_long = minf(top, v_long + NITRO_PUSH * grip * dt)
	# --- drift charge: sliding fast fills the tank, and so does clean driving ---
	slip = atan2(v_lat, maxf(3.0, absf(v_long)))
	var gain := 0.010 * dt
	if drifting and spd > 12.0:
		gain += clampf(absf(slip), 0.0, 0.9) * 0.34 * dt
	nitro = clampf(nitro + gain, 0.0, 1.0)

	pos.x += (fn.x * v_long + rn.x * v_lat) * dt
	pos.z += (fn.y * v_long + rn.y * v_lat) * dt

	wheel_spin += (v_long / 0.35) * dt
	var roll_t := clampf(-v_lat * 0.010, -0.09, 0.09)
	var pitch_t := clampf(a * 0.004, -0.05, 0.05) - slope
	if crash_t > 0.0:
		# tipped onto its side by the hit, then settling back on the wheels
		var k := 1.0 - crash_t / CRASH_TIME
		roll_t = crash_dir * 1.30 * minf(1.0, k * 4.0)
		pitch_t = 0.07 * minf(1.0, k * 3.0)
		roll += (roll_t - roll) * minf(1.0, dt * 11.0)
		pitch += (pitch_t - pitch) * minf(1.0, dt * 11.0)
	else:
		roll += (roll_t - roll) * minf(1.0, dt * 6.0)
		pitch += (pitch_t - pitch) * minf(1.0, dt * 5.0)


func trigger_crash(dir: float) -> void:
	if crash_t > 0.0:
		return
	crash_t = CRASH_TIME
	crash_dir = dir
	v_long *= 0.45
	v_lat *= -0.3
	yaw_rate += dir * 2.2


func hit_wall(lat: float, limit: float) -> float:
	if absf(lat) <= limit:
		return 0.0
	var s := signf(lat)
	var push := absf(lat) - limit
	var nx := cos(yaw) * s
	var nz := -sin(yaw) * s
	pos.x -= nx * push
	pos.z -= nz * push
	var impact := absf(v_lat)
	v_lat *= -0.25
	v_long *= 0.965
	yaw_rate *= 0.5
	# a real hit (not a graze) wrecks the run: the car is thrown onto its side
	# and loses most of its speed
	var hard := impact > 5.5 or (impact > 2.5 and absf(v_long) > 25.0)
	if hard and crash_t <= 0.0:
		crash_t = CRASH_TIME
		crash_dir = -s
		v_long *= 0.45
		v_lat *= -0.3
		yaw_rate += crash_dir * 2.2
	return impact


func apply_visual(delta := 1.0 / 60.0) -> void:
	# suspension: the body chases the ground height through a spring instead of
	# snapping to it, so bumps and crests are absorbed. Cosmetic only: the
	# simulated position is still pos, untouched.
	if susp_y == 0.0:
		susp_y = pos.y
	var acc := (pos.y - susp_y) * 90.0 - susp_v * 13.0
	susp_v += acc * delta
	susp_y += susp_v * delta
	position = Vector3(pos.x, susp_y, pos.z)
	rotation.y = yaw
	if body:
		body.rotation.z = roll
		body.rotation.x = pitch
	for i in wheels.size():
		wheels[i].rotation.x = wheel_spin
		if i < 2:
			wheels[i].get_parent().rotation.y = steer_angle
