extends Node3D
class_name World
## Procedural open world: desert dunes, rock mountains, city, race track and coast
## in one continuous 4x4 km map. Terrain is a height function sampled analytically
## for driving, so there are no collision meshes for the ground.

const SIZE := 4000.0
const HALF := SIZE * 0.5
const CHUNKS := 4                 # 4x4 chunks of 1000 m -> few draw calls
const CHUNK := SIZE / CHUNKS
const GRID_N := 288               # road shelf grid resolution
const CELL := SIZE / GRID_N

const SEA_LEVEL := 0.0
const DESERT_C := Vector2(-1250.0, -700.0)
const MOUNT_C := Vector2(-350.0, -1450.0)
const CITY_C := Vector2(1050.0, -450.0)
const TRACK_C := Vector2(500.0, 200.0)
const COAST_C := Vector2(150.0, 1250.0)

var dunes := FastNoiseLite.new()
var rocks := FastNoiseLite.new()
var detail_n := FastNoiseLite.new()

var road_paths: Array = []        # Array[PackedVector2Array]
var road_widths: Array = []       # Array[float]
var road_infl := PackedFloat32Array()
var road_base := PackedFloat32Array()
var road_core := PackedFloat32Array()
var track_idx := -1

var _prop_root: Node3D
var _built := false
var build_ms := 0

var stats := {"chunks": 0, "tris": 0, "props": 0, "roads": 0}


func _init() -> void:
	dunes.seed = 7
	dunes.frequency = 0.01
	dunes.fractal_octaves = 3
	rocks.seed = 21
	rocks.frequency = 0.01
	rocks.fractal_octaves = 4
	detail_n.seed = 33
	detail_n.frequency = 0.04
	road_infl.resize(GRID_N * GRID_N)
	road_base.resize(GRID_N * GRID_N)
	road_core.resize(GRID_N * GRID_N)


# ---------------- region shaping ----------------
func _mask(d: float, r: float) -> float:
	var t := clampf(1.0 - d / r, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func _dune(x: float, z: float) -> float:
	# long wind ridges: noise stretched along x, plus a broad swell
	var r1 := 1.0 - absf(dunes.get_noise_2d(x * 0.30, z * 0.85))
	var r2 := 1.0 - absf(dunes.get_noise_2d(x * 0.9, z * 2.2))
	var swell := dunes.get_noise_2d(x * 0.11, z * 0.17)
	return 12.0 + pow(r1, 2.0) * 46.0 + r2 * 7.0 + swell * 26.0


func _mount(x: float, z: float) -> float:
	var r1 := 1.0 - absf(rocks.get_noise_2d(x * 0.8, z * 0.8))
	var r2 := 1.0 - absf(rocks.get_noise_2d(x * 1.9, z * 1.9))
	var r3 := rocks.get_noise_2d(x * 4.0, z * 4.0)
	return 40.0 + pow(r1, 1.7) * 300.0 + pow(r2, 2.2) * 95.0 + r3 * 12.0


func _city_h(x: float, z: float) -> float:
	return 10.0 + dunes.get_noise_2d(x * 0.6, z * 0.6) * 2.5


func _track_h(_x: float, _z: float) -> float:
	return 12.0


func _coast_h(x: float, z: float) -> float:
	var t := clampf((z - 830.0) / 300.0, 0.0, 1.0)
	t = t * t * (3.0 - 2.0 * t)
	var land := 4.0 + dunes.get_noise_2d(x * 0.9, z * 0.9) * 7.0
	return lerpf(land, -26.0, t)


func base_height(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var h := _dune(x, z)
	var mm := _mask(p.distance_to(MOUNT_C), 1300.0)
	if mm > 0.0:
		h = lerpf(h, _mount(x, z), mm)
	var mc := _mask(p.distance_to(CITY_C), 780.0)
	if mc > 0.0:
		h = lerpf(h, _city_h(x, z), mc)
	var mt := _mask(p.distance_to(TRACK_C), 430.0)
	if mt > 0.0:
		h = lerpf(h, _track_h(x, z), mt)
	var wc := clampf((z - 700.0) / 380.0, 0.0, 1.0)
	if wc > 0.0:
		h = lerpf(h, _coast_h(x, z), wc * wc * (3.0 - 2.0 * wc))
	return h


func detail_height(x: float, z: float) -> float:
	return detail_n.get_noise_2d(x, z) * 1.6 + rocks.get_noise_2d(x * 2.0, z * 2.0) * 3.5


func height_at(x: float, z: float) -> float:
	var b := base_height(x, z)
	var infl := road_influence(x, z)
	var h := b + detail_height(x, z) * (1.0 - infl)
	if infl > 0.002:
		h = lerpf(h, road_height(x, z), infl)
	# on the road itself the driving surface is the asphalt, not the shelf
	return h + 1.2 * clampf(_grid_sample(road_core, x, z), 0.0, 1.0)


func terrain_height(x: float, z: float) -> float:
	# the terrain mesh is pushed down under the asphalt so no terrain triangle
	# can ever poke through the road surface
	return height_at(x, z) - 3.5 * clampf(_grid_sample(road_core, x, z), 0.0, 1.0)


func region_at(x: float, z: float) -> String:
	var p := Vector2(x, z)
	if p.distance_to(TRACK_C) < 430.0:
		return "RACE TRACK"
	if p.distance_to(CITY_C) < 780.0:
		return "CITY"
	if z > 760.0:
		return "COAST"
	if p.distance_to(MOUNT_C) < 1300.0:
		return "MOUNTAINS"
	if p.distance_to(DESERT_C) < 1400.0:
		return "DESERT DUNES"
	return "HIGHWAY"


# ---------------- roads ----------------
func _make_curve(pts2: Array, smooth := 0.22, closed := false) -> Curve3D:
	var c := Curve3D.new()
	var n := pts2.size()
	for i in n:
		var p := Vector3(pts2[i].x, 0.0, pts2[i].y)
		var prev: Vector2 = pts2[(i - 1 + n) % n] if closed else pts2[maxi(0, i - 1)]
		var nxt: Vector2 = pts2[(i + 1) % n] if closed else pts2[mini(n - 1, i + 1)]
		var dir := (nxt - prev) * smooth
		c.add_point(p, Vector3(-dir.x, 0, -dir.y), Vector3(dir.x, 0, dir.y))
	return c


func build_road_network() -> void:
	# 0 highway: desert -> city -> coast
	_add_path(_make_curve([Vector2(-1750, -1500), Vector2(-1400, -1150), Vector2(-1000, -880),
			Vector2(-600, -700), Vector2(-150, -560), Vector2(350, -500), Vector2(800, -520),
			Vector2(1050, -450), Vector2(1250, -150), Vector2(1300, 250), Vector2(1150, 600),
			Vector2(900, 780), Vector2(600, 860), Vector2(250, 850)]), 15.0)

	# 1 desert trail loop through the dunes
	_add_path(_make_curve([Vector2(-1000, -880), Vector2(-1450, -600), Vector2(-1650, -200),
			Vector2(-1450, 300), Vector2(-1000, 500), Vector2(-450, 420), Vector2(-150, -100),
			Vector2(-350, -600)], 0.2, true), 9.0)

	# 2 mountain pass with switchbacks
	_add_path(_make_curve([Vector2(-600, -700), Vector2(-750, -950), Vector2(-450, -1100),
			Vector2(-720, -1250), Vector2(-350, -1400), Vector2(-620, -1560), Vector2(-200, -1700),
			Vector2(150, -1600), Vector2(400, -1350), Vector2(250, -1150), Vector2(500, -950),
			Vector2(350, -750), Vector2(420, -580)], 0.16), 9.0)

	# 3 coast road along the beach
	_add_path(_make_curve([Vector2(-1600, 900), Vector2(-1200, 850), Vector2(-800, 880),
			Vector2(-400, 830), Vector2(0, 870), Vector2(400, 830), Vector2(800, 880),
			Vector2(1200, 840), Vector2(1600, 900)]), 12.0)

	# 4-5 city rings
	var ring_a: Array = []
	for i in 12:
		var a := TAU * float(i) / 12.0
		ring_a.append(Vector2(CITY_C.x + cos(a) * 250.0 * 1.15, CITY_C.y + sin(a) * 250.0))
	_add_path(_make_curve(ring_a, 0.12, true), 12.0)
	var ring_b: Array = []
	for i in 16:
		var a := TAU * float(i) / 16.0
		var r := 470.0 + sin(a * 3.0) * 55.0
		ring_b.append(Vector2(CITY_C.x + cos(a) * r * 1.1, CITY_C.y + sin(a) * r))
	_add_path(_make_curve(ring_b, 0.1, true), 13.0)

	# 6-13 radial avenues out of the city
	for k in 8:
		var a := TAU * float(k) / 8.0 + 0.19
		var p0 := Vector2(CITY_C.x + cos(a) * 250.0 * 1.15, CITY_C.y + sin(a) * 250.0)
		var p1 := Vector2(CITY_C.x + cos(a + 0.22) * 360.0, CITY_C.y + sin(a + 0.22) * 360.0)
		var p2 := Vector2(CITY_C.x + cos(a) * 470.0 * 1.1, CITY_C.y + sin(a) * 470.0)
		var p3 := Vector2(CITY_C.x + cos(a - 0.1) * 640.0 * 1.1, CITY_C.y + sin(a - 0.1) * 640.0)
		_add_path(_make_curve([p0, p1, p2, p3], 0.18), 11.0)

	# 14 spur from highway to the race track
	_add_path(_make_curve([Vector2(900, 780), Vector2(800, 600), Vector2(700, 420), Vector2(620, 300)]), 10.0)

	# 15 the race circuit itself
	var tp: Array = []
	for i in 24:
		var a := TAU * float(i) / 24.0
		var r := 265.0 + sin(a * 3.0) * 68.0 + cos(a * 2.0) * 42.0
		tp.append(Vector2(TRACK_C.x + cos(a) * r * 1.25, TRACK_C.y + sin(a) * r))
	track_idx = road_paths.size()
	_add_path(_make_curve(tp, 0.1, true), 18.0)

	_rasterize_roads()
	_smooth_base(3)


func _add_path(curve: Curve3D, width: float) -> void:
	var poly := PackedVector2Array()
	var steps := maxi(24, int(curve.get_baked_length() / 6.0))
	var L := curve.get_baked_length()
	for i in steps + 1:
		var p := curve.sample_baked(float(i) / float(steps) * L)
		poly.append(Vector2(p.x, p.z))
	road_paths.append(poly)
	road_widths.append(width)


func _rasterize_roads() -> void:
	for i in road_infl.size():
		road_infl[i] = 0.0
		road_core[i] = 0.0
	for gz in GRID_N:
		for gx in GRID_N:
			road_base[gz * GRID_N + gx] = base_height(gx * CELL - HALF + CELL * 0.5, gz * CELL - HALF + CELL * 0.5)
	for k in road_paths.size():
		var poly: PackedVector2Array = road_paths[k]
		var w: float = road_widths[k]
		var half_w := w * 0.5 + 36.0
		for i in range(0, poly.size() - 1):
			var a := poly[i]
			var b := poly[i + 1]
			var gx0 := clampi(int((minf(a.x, b.x) - half_w + HALF) / CELL), 0, GRID_N - 1)
			var gx1 := clampi(int((maxf(a.x, b.x) + half_w + HALF) / CELL), 0, GRID_N - 1)
			var gz0 := clampi(int((minf(a.y, b.y) - half_w + HALF) / CELL), 0, GRID_N - 1)
			var gz1 := clampi(int((maxf(a.y, b.y) + half_w + HALF) / CELL), 0, GRID_N - 1)
			var ab := b - a
			var ab_len2 := maxf(0.0001, ab.dot(ab))
			for gz in range(gz0, gz1 + 1):
				for gx in range(gx0, gx1 + 1):
					var p := Vector2(gx * CELL - HALF + CELL * 0.5, gz * CELL - HALF + CELL * 0.5)
					var t := clampf((p - a).dot(ab) / ab_len2, 0.0, 1.0)
					var proj := a + ab * t
					var d := p.distance_to(proj)
					var infl := clampf(1.0 - maxf(0.0, d - w * 0.5 - 18.0) / 18.0, 0.0, 1.0)
					var idx := gz * GRID_N + gx
					var core := clampf(1.0 - (d - w * 0.5) / 6.0, 0.0, 1.0)
					if core > road_core[idx]:
						road_core[idx] = core
					if infl > road_infl[idx]:
						road_infl[idx] = infl
						road_base[idx] = base_height(proj.x, proj.y)


func _smooth_base(passes: int) -> void:
	var tmp := PackedFloat32Array()
	tmp.resize(road_base.size())
	for _p in passes:
		for gz in GRID_N:
			for gx in GRID_N:
				var acc := 0.0
				var n := 0
				for dz in range(-1, 2):
					for dx in range(-1, 2):
						var xx := clampi(gx + dx, 0, GRID_N - 1)
						var zz := clampi(gz + dz, 0, GRID_N - 1)
						acc += road_base[zz * GRID_N + xx]
						n += 1
				tmp[gz * GRID_N + gx] = acc / float(n)
		road_base = tmp.duplicate()


func _grid_sample(arr: PackedFloat32Array, x: float, z: float) -> float:
	var fx := clampf((x + HALF) / CELL - 0.5, 0.0, GRID_N - 1.001)
	var fz := clampf((z + HALF) / CELL - 0.5, 0.0, GRID_N - 1.001)
	var x0 := int(fx)
	var z0 := int(fz)
	var tx := fx - x0
	var tz := fz - z0
	var i00 := z0 * GRID_N + x0
	var i10 := z0 * GRID_N + mini(x0 + 1, GRID_N - 1)
	var i01 := mini(z0 + 1, GRID_N - 1) * GRID_N + x0
	var i11 := mini(z0 + 1, GRID_N - 1) * GRID_N + mini(x0 + 1, GRID_N - 1)
	return lerpf(lerpf(arr[i00], arr[i10], tx), lerpf(arr[i01], arr[i11], tx), tz)


func road_influence(x: float, z: float) -> float:
	return _grid_sample(road_infl, x, z)


func road_height(x: float, z: float) -> float:
	return _grid_sample(road_base, x, z)


func _road_y(x: float, z: float) -> float:
	return maxf(road_height(x, z), height_at(x, z) - 1.5)


# ---------------- build ----------------
func build(quality := "med") -> void:
	if _built:
		return
	var t0 := Time.get_ticks_msec()
	build_road_network()
	_build_terrain(quality)
	_build_roads()
	_build_water()
	_build_props(quality)
	_built = true
	build_ms = Time.get_ticks_msec() - t0


func _build_terrain(quality: String) -> void:
	var root := Node3D.new()
	root.name = "Terrain"
	add_child(root)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.96
	mat.metallic = 0.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	Assets.pbr(mat, "aerial_sand", true, 0.085)
	var q := 80 if quality != "low" else 40
	var step := CHUNK / float(q)
	var tris := 0
	for cz in CHUNKS:
		for cx in CHUNKS:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var ox := -HALF + cx * CHUNK
			var oz := -HALF + cz * CHUNK
			var hs := PackedFloat32Array()
			hs.resize((q + 1) * (q + 1))
			for j in q + 1:
				for i in q + 1:
					var x := ox + i * step
					var z := oz + j * step
					var h := terrain_height(x, z)
					hs[j * (q + 1) + i] = h
					st.set_color(_terrain_color(x, z, h))
					st.set_normal(Vector3.UP)
					st.set_uv(Vector2(float(i) / q * 8.0, float(j) / q * 8.0))
					st.add_vertex(Vector3(x, h, z))
			for j in q:
				for i in q:
					var i0 := j * (q + 1) + i
					var i1 := i0 + 1
					var i2 := i0 + (q + 1)
					var i3 := i2 + 1
					st.add_index(i0); st.add_index(i2); st.add_index(i1)
					st.add_index(i1); st.add_index(i2); st.add_index(i3)
					tris += 2
			st.generate_normals()
			var mi := MeshInstance3D.new()
			mi.mesh = st.commit()
			mi.material_override = mat
			mi.name = "Chunk_%d_%d" % [cx, cz]
			root.add_child(mi)
	stats["chunks"] = CHUNKS * CHUNKS
	stats["tris"] = tris


func _terrain_color(x: float, z: float, h: float) -> Color:
	var infl := road_influence(x, z)
	var p := Vector2(x, z)
	var sand := Color(0.68, 0.51, 0.28)
	var sand_deep := Color(0.54, 0.38, 0.20)
	var city := Color(0.30, 0.30, 0.29)
	var beach := Color(0.74, 0.66, 0.48)
	var rock := Color(0.33, 0.29, 0.26)
	var rock_hi := Color(0.52, 0.48, 0.45)
	var col := sand
	if p.distance_to(CITY_C) < 700.0:
		col = city
	elif z > 760.0:
		col = beach
	var dune_t := clampf((_dune(x, z) - 20.0) / 60.0, 0.0, 1.0)
	col = col.lerp(sand_deep, dune_t * 0.5)
	var mm := _mask(p.distance_to(MOUNT_C), 1250.0)
	if mm > 0.0:
		var rocky := rock.lerp(rock_hi, clampf((h - 120.0) / 220.0, 0.0, 1.0))
		col = col.lerp(rocky, mm)
	if h < SEA_LEVEL + 2.0:
		col = col.lerp(Color(0.62, 0.58, 0.47), 0.55)
	col = col.lerp(Color(0.17, 0.17, 0.18), infl * 0.85)
	var n := detail_n.get_noise_2d(x * 2.0, z * 2.0) * 0.05
	# the PBR texture multiplies this tint, so lift it back up
	return Color(clampf((col.r + n) * 1.62, 0, 1), clampf((col.g + n) * 1.58, 0, 1), clampf((col.b + n) * 1.5, 0, 1))


# ---------------- roads mesh ----------------
func _build_roads() -> void:
	var asphalt := StandardMaterial3D.new()
	asphalt.albedo_color = Color(0.85, 0.85, 0.85)
	asphalt.roughness = 0.78
	Assets.pbr(asphalt, "clean_asphalt")
	asphalt.uv1_scale = Vector3(2.0, 0.35, 1.0)
	asphalt.cull_mode = BaseMaterial3D.CULL_DISABLED
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in road_paths.size():
		_ribbon(st, road_paths[k], road_widths[k], 1.2, 0.0)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = asphalt
	mi.name = "Asphalt"
	add_child(mi)
	_build_kerbs()
	_build_start_line()
	_build_markings()


func _ribbon(st: SurfaceTool, poly: PackedVector2Array, w: float, lift: float, offset: float) -> void:
	var n := poly.size()
	if n < 2:
		return
	for i in n - 1:
		var a := poly[i]
		var b := poly[i + 1]
		var dir := (b - a).normalized()
		var nrm := Vector2(-dir.y, dir.x)
		var al := a + nrm * (offset + w * 0.5)
		var ar := a + nrm * (offset - w * 0.5)
		var bl := b + nrm * (offset + w * 0.5)
		var br := b + nrm * (offset - w * 0.5)
		var v0 := Vector3(al.x, _road_y(al.x, al.y) + lift, al.y)
		var v1 := Vector3(ar.x, _road_y(ar.x, ar.y) + lift, ar.y)
		var v2 := Vector3(bl.x, _road_y(bl.x, bl.y) + lift, bl.y)
		var v3 := Vector3(br.x, _road_y(br.x, br.y) + lift, br.y)
		var uv0 := Vector2(0, float(i) / 2.0)
		var uv1 := Vector2(1, float(i) / 2.0)
		var uv2 := Vector2(0, float(i + 1) / 2.0)
		var uv3 := Vector2(1, float(i + 1) / 2.0)
		for t in [[v0, uv0], [v3, uv3], [v2, uv2], [v0, uv0], [v1, uv1], [v3, uv3]]:
			st.set_normal(Vector3.UP)
			st.set_uv(t[1])
			st.add_vertex(t[0])


func _build_markings() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in road_paths.size():
		var poly: PackedVector2Array = road_paths[k]
		var w: float = road_widths[k]
		if w < 8.0:
			continue
		var centre := Color(0.92, 0.78, 0.24) if k == 0 else Color(0.92, 0.92, 0.90)
		for i in poly.size() - 1:
			var a := poly[i]
			var b := poly[i + 1]
			var dir := (b - a).normalized()
			var nrm := Vector2(-dir.y, dir.x)
			if i % 4 < 2:
				_line_quad(st, a, b, nrm, 0.0, 0.09, centre)
			_line_quad(st, a, b, nrm, w * 0.5 - 0.55, 0.07, Color(0.9, 0.9, 0.88))
			_line_quad(st, a, b, nrm, -(w * 0.5 - 0.55), 0.07, Color(0.9, 0.9, 0.88))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.5
	m.emission_enabled = true
	m.emission = Color(0.25, 0.25, 0.25)
	mi.material_override = m
	mi.name = "Markings"
	add_child(mi)


func _line_quad(st: SurfaceTool, a: Vector2, b: Vector2, nrm: Vector2, off: float, half: float, col: Color) -> void:
	var v0 := Vector3((a + nrm * (off + half)).x, 0.0, (a + nrm * (off + half)).y)
	var v1 := Vector3((a + nrm * (off - half)).x, 0.0, (a + nrm * (off - half)).y)
	var v2 := Vector3((b + nrm * (off + half)).x, 0.0, (b + nrm * (off + half)).y)
	var v3 := Vector3((b + nrm * (off - half)).x, 0.0, (b + nrm * (off - half)).y)
	v0.y = _road_y(v0.x, v0.z) + 1.24
	v1.y = _road_y(v1.x, v1.z) + 1.24
	v2.y = _road_y(v2.x, v2.z) + 1.24
	v3.y = _road_y(v3.x, v3.z) + 1.24
	for t in [[v0, Vector2(0, 0)], [v3, Vector2(1, 1)], [v2, Vector2(0, 1)],
			[v0, Vector2(0, 0)], [v1, Vector2(1, 0)], [v3, Vector2(1, 1)]]:
		st.set_normal(Vector3.UP)
		st.set_color(col)
		st.set_uv(t[1])
		st.add_vertex(t[0])


func _build_kerbs() -> void:
	if track_idx < 0:
		return
	var poly: PackedVector2Array = road_paths[track_idx]
	var w: float = road_widths[track_idx]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		for i in poly.size() - 1:
			var col := Color(0.85, 0.16, 0.14) if int(i / 2.0) % 2 == 0 else Color(0.92, 0.92, 0.92)
			var prev: Vector2 = poly[maxi(0, i - 1)]
			var nxt: Vector2 = poly[mini(poly.size() - 1, i + 2)]
			var dir := (nxt - prev).normalized()
			var nrm := Vector2(-dir.y, dir.x)
			var a := poly[i] + nrm * side * (w * 0.5 + 0.7)
			var b := poly[i + 1] + nrm * side * (w * 0.5 + 0.7)
			var a2 := poly[i] + nrm * side * (w * 0.5 - 0.6)
			var b2 := poly[i + 1] + nrm * side * (w * 0.5 - 0.6)
			_flat_quad(st, a, b, b2, a2, col, 0.32)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.8
	mi.material_override = m
	mi.name = "Kerbs"
	add_child(mi)


func _flat_quad(st: SurfaceTool, a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color, lift: float) -> void:
	var va := Vector3(a.x, _road_y(a.x, a.y) + lift, a.y)
	var vb := Vector3(b.x, _road_y(b.x, b.y) + lift, b.y)
	var vc := Vector3(c.x, _road_y(c.x, c.y) + lift, c.y)
	var vd := Vector3(d.x, _road_y(d.x, d.y) + lift, d.y)
	st.set_normal(Vector3.UP); st.set_color(col); st.set_uv(Vector2(0, 0)); st.add_vertex(va)
	st.set_normal(Vector3.UP); st.set_color(col); st.set_uv(Vector2(0, 0)); st.add_vertex(vb)
	st.set_normal(Vector3.UP); st.set_color(col); st.set_uv(Vector2(0, 0)); st.add_vertex(vc)
	st.set_normal(Vector3.UP); st.set_color(col); st.set_uv(Vector2(0, 0)); st.add_vertex(va)
	st.set_normal(Vector3.UP); st.set_color(col); st.set_uv(Vector2(0, 0)); st.add_vertex(vc)
	st.set_normal(Vector3.UP); st.set_color(col); st.set_uv(Vector2(0, 0)); st.add_vertex(vd)


func _build_start_line() -> void:
	if track_idx < 0:
		return
	var p := find_road_point(track_idx, 0.0)
	var d := road_direction(track_idx, 0.0)
	var side := Vector3(d.z, 0, -d.x)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := 18.0
	var pts := [p + side * (w * 0.5), p - side * (w * 0.5), p - side * (w * 0.5) + d * 3.0, p + side * (w * 0.5) + d * 3.0]
	for v in [pts[0], pts[1], pts[2], pts[0], pts[2], pts[3]]:
		st.set_normal(Vector3.UP); st.set_uv(Vector2(0, 0)); st.add_vertex(v + Vector3(0, 0.05, 0))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.95, 0.95, 0.95)
	m.emission_enabled = true
	m.emission = Color(0.3, 0.3, 0.3)
	mi.material_override = m
	mi.name = "StartLine"
	add_child(mi)


func _build_water() -> void:
	var water := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(SIZE * 2.4, SIZE * 2.4)
	water.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.045, 0.20, 0.34)
	m.metallic = 0.2
	m.roughness = 0.06
	m.specular = 0.9
	water.material_override = m
	water.position.y = SEA_LEVEL
	water.name = "Sea"
	add_child(water)


# ---------------- primitive helpers ----------------
func _box(st: SurfaceTool, c: Vector3, s: Vector3, uvs := 6.0, col := Color(1, 1, 1)) -> void:
	var hx := s.x * 0.5
	var hy := s.y * 0.5
	var hz := s.z * 0.5
	var faces := [
		[Vector3(0, 0, 1), Vector3(-hx, -hy, hz), Vector3(hx, -hy, hz), Vector3(hx, hy, hz), Vector3(-hx, hy, hz)],
		[Vector3(0, 0, -1), Vector3(hx, -hy, -hz), Vector3(-hx, -hy, -hz), Vector3(-hx, hy, -hz), Vector3(hx, hy, -hz)],
		[Vector3(1, 0, 0), Vector3(hx, -hy, hz), Vector3(hx, -hy, -hz), Vector3(hx, hy, -hz), Vector3(hx, hy, hz)],
		[Vector3(-1, 0, 0), Vector3(-hx, -hy, -hz), Vector3(-hx, -hy, hz), Vector3(-hx, hy, hz), Vector3(-hx, hy, -hz)],
		[Vector3(0, 1, 0), Vector3(-hx, hy, hz), Vector3(hx, hy, hz), Vector3(hx, hy, -hz), Vector3(-hx, hy, -hz)],
		[Vector3(0, -1, 0), Vector3(-hx, -hy, -hz), Vector3(hx, -hy, -hz), Vector3(hx, -hy, hz), Vector3(-hx, -hy, hz)],
	]
	for f in faces:
		var n: Vector3 = f[0]
		var p0: Vector3 = f[1]
		var p1: Vector3 = f[2]
		var p2: Vector3 = f[3]
		var p3: Vector3 = f[4]
		var uw := maxf(0.1, (p1 - p0).length()) / uvs
		var uh := maxf(0.1, (p3 - p0).length()) / uvs
		for tri in [[p0, Vector2(0, 0)], [p1, Vector2(uw, 0)], [p2, Vector2(uw, uh)],
				[p0, Vector2(0, 0)], [p2, Vector2(uw, uh)], [p3, Vector2(0, uh)]]:
			st.set_normal(n)
			st.set_color(col)
			st.set_uv(tri[1])
			st.add_vertex(c + tri[0])


func _cyl(st: SurfaceTool, c: Vector3, radius: float, height: float, segs := 12, col := Color(1, 1, 1)) -> void:
	var y0 := -height * 0.5
	var y1 := height * 0.5
	for i in segs:
		var a0 := TAU * float(i) / segs
		var a1 := TAU * float(i + 1) / segs
		var p0 := Vector3(cos(a0) * radius, y0, sin(a0) * radius)
		var p1 := Vector3(cos(a1) * radius, y0, sin(a1) * radius)
		var p2 := Vector3(cos(a1) * radius, y1, sin(a1) * radius)
		var p3 := Vector3(cos(a0) * radius, y1, sin(a0) * radius)
		var n0 := Vector3(cos(a0), 0, sin(a0))
		var n1 := Vector3(cos(a1), 0, sin(a1))
		for tri in [[p0, n0], [p1, n1], [p2, n1], [p0, n0], [p2, n1], [p3, n0]]:
			st.set_normal(tri[1])
			st.set_color(col)
			st.set_uv(Vector2(float(i) / segs * 3.0, 0.0))
			st.add_vertex(c + tri[0])


func _cone(st: SurfaceTool, c: Vector3, radius: float, height: float, segs := 8, col := Color(1, 1, 1)) -> void:
	var apex := c + Vector3(0, height, 0)
	for i in segs:
		var a0 := TAU * float(i) / segs
		var a1 := TAU * float(i + 1) / segs
		var p0 := c + Vector3(cos(a0) * radius, 0, sin(a0) * radius)
		var p1 := c + Vector3(cos(a1) * radius, 0, sin(a1) * radius)
		var n0 := Vector3(cos(a0), 0.4, sin(a0)).normalized()
		var n1 := Vector3(cos(a1), 0.4, sin(a1)).normalized()
		for tri in [[p0, n0], [p1, n1], [apex, Vector3.UP]]:
			st.set_normal(tri[1])
			st.set_color(col)
			st.set_uv(Vector2(0, 0))
			st.add_vertex(tri[0])
		for tri in [[p0, Vector3.UP], [p1, Vector3.UP], [c, Vector3.DOWN]]:
			st.set_normal(tri[1])
			st.set_color(col)
			st.set_uv(Vector2(0, 0))
			st.add_vertex(tri[0])


func _mesh_from(fn: Callable) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	fn.call(st)
	return st.commit()


func _add_mm(mesh: Mesh, mat: Material, xfs: Array, cols: Array, name := "MM") -> void:
	if xfs.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
		mm.set_instance_color(i, cols[i] if i < cols.size() else Color.WHITE)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.name = name
	mmi.visibility_range_end = 1400.0 if name.begins_with("City") else 900.0
	mmi.visibility_range_end_margin = 120.0
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	_prop_root.add_child(mmi)


# ---------------- props ----------------
func _build_props(quality: String) -> void:
	_prop_root = Node3D.new()
	_prop_root.name = "Props"
	add_child(_prop_root)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261227
	_build_city(rng, quality)
	_build_lights(rng)
	_build_rocks(rng, quality)
	_build_trees(rng, quality)
	_build_stations(rng)
	_build_models(rng, quality)
	_build_track_side(rng)


func _facade_mat(tex: Texture2D, col: Color, emission: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.albedo_texture = tex
	m.roughness = 0.55
	m.metallic = 0.25
	if emission > 0.0:
		m.emission_enabled = true
		m.emission_texture = tex
		m.emission_energy_multiplier = emission
	return m


func _bld_setback() -> ArrayMesh:
	return _mesh_from(func(st: SurfaceTool) -> void:
		_box(st, Vector3(0, 0.275, 0), Vector3(1.0, 0.55, 1.0), 6.0)
		_box(st, Vector3(0, 0.70, 0), Vector3(0.72, 0.30, 0.72), 6.0)
		_box(st, Vector3(0, 0.885, 0), Vector3(0.42, 0.07, 0.42), 6.0))


func _bld_tiers() -> ArrayMesh:
	return _mesh_from(func(st: SurfaceTool) -> void:
		_box(st, Vector3(0, 0.20, 0), Vector3(1.0, 0.40, 1.0), 6.0)
		_box(st, Vector3(0, 0.50, 0), Vector3(0.80, 0.20, 0.80), 6.0)
		_box(st, Vector3(0, 0.72, 0), Vector3(0.58, 0.24, 0.58), 6.0)
		_box(st, Vector3(0.0, 0.87, 0.0), Vector3(0.20, 0.06, 0.20), 6.0))


func _bld_lshape() -> ArrayMesh:
	return _mesh_from(func(st: SurfaceTool) -> void:
		_box(st, Vector3(-0.25, 0.35, 0), Vector3(0.5, 0.70, 1.0), 6.0)
		_box(st, Vector3(0.25, 0.25, 0.25), Vector3(0.5, 0.50, 0.5), 6.0))


func _bld_slab() -> ArrayMesh:
	return _mesh_from(func(st: SurfaceTool) -> void:
		_box(st, Vector3(0, 0.5, 0), Vector3(1.0, 1.0, 1.0), 5.0))


func _bld_round() -> ArrayMesh:
	return _mesh_from(func(st: SurfaceTool) -> void:
		_cyl(st, Vector3(0, 0.5, 0), 0.5, 1.0, 14)
		_cyl(st, Vector3(0, 1.03, 0), 0.28, 0.06, 10))


func _bld_tower() -> ArrayMesh:
	return _mesh_from(func(st: SurfaceTool) -> void:
		_box(st, Vector3(0, 0.42, 0), Vector3(0.85, 0.84, 0.85), 6.0)
		_box(st, Vector3(0, 0.90, 0), Vector3(0.60, 0.12, 0.60), 6.0)
		_box(st, Vector3(0, 1.04, 0), Vector3(0.18, 0.16, 0.18), 4.0))


func _build_city(rng: RandomNumberGenerator, quality: String) -> void:
	var glass := _facade_mat(GameTextures.windows(), Color(0.62, 0.66, 0.72), 1.1)
	var glass2 := _facade_mat(GameTextures.windows(), Color(0.42, 0.48, 0.58), 0.8)
	var conc := _facade_mat(GameTextures.concrete(), Color(0.85, 0.84, 0.80), 0.0)
	Assets.pbr(conc, "concrete_floor_02", true, 0.35)
	var meshes := [_bld_slab(), _bld_setback(), _bld_tiers(), _bld_lshape(), _bld_round(), _bld_tower()]
	var mats := [conc, glass, glass2, conc, glass2, glass]
	var xfs: Array = []
	var cols: Array = []
	for m in 6:
		xfs.append([])
		cols.append([])
	var taken := {}
	var budget := 300 if quality != "low" else 150
	var placed := 0
	var guard := 0
	while placed < budget and guard < budget * 40:
		guard += 1
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 720.0
		var x := CITY_C.x + cos(a) * r * 1.12
		var z := CITY_C.y + sin(a) * r
		if absf(x) > HALF - 120 or absf(z) > HALF - 120:
			continue
		if road_influence(x, z) > 0.03:
			continue
		var key := Vector2i(int(x / 42.0), int(z / 42.0))
		var ok := true
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var k := Vector2i(key.x + dx, key.y + dz)
				if taken.has(k):
					for o in taken[k]:
						if Vector2(x, z).distance_to(o) < 38.0:
							ok = false
							break
				if not ok:
					break
			if not ok:
				break
		if not ok:
			continue
		if not taken.has(key):
			taken[key] = []
		taken[key].append(Vector2(x, z))
		var v := rng.randi_range(0, 5)
		var w := rng.randf_range(16.0, 34.0)
		var d := rng.randf_range(16.0, 34.0)
		var hh := rng.randf_range(12.0, 34.0) + (1.0 - r / 760.0) * rng.randf_range(20.0, 78.0)
		if v == 4:
			w = rng.randf_range(14.0, 24.0)
			d = w
		if v == 5:
			hh *= 1.25
		var y := height_at(x, z) - 1.0
		var basis := Basis(Vector3.UP, rng.randf_range(-0.35, 0.35)).scaled(Vector3(w, hh, d))
		xfs[v].append(Transform3D(basis, Vector3(x, y, z)))
		var pal: Array = [Color(0.88, 0.86, 0.82), Color(0.66, 0.58, 0.48), Color(0.46, 0.50, 0.56),
				Color(0.52, 0.34, 0.26), Color(0.30, 0.34, 0.40), Color(0.72, 0.68, 0.60),
				Color(0.40, 0.46, 0.44)]
		var pc: Color = pal[rng.randi_range(0, pal.size() - 1)]
		var jitter := rng.randf_range(0.85, 1.12)
		cols[v].append(Color(clampf(pc.r * jitter, 0, 1), clampf(pc.g * jitter, 0, 1), clampf(pc.b * jitter, 0, 1)))
		placed += 1
	for i in 6:
		_add_mm(meshes[i], mats[i], xfs[i], cols[i], "City_%d" % i)
	stats["props"] += placed


func _build_lights(rng: RandomNumberGenerator) -> void:
	var pole := _mesh_from(func(st: SurfaceTool) -> void:
		_cyl(st, Vector3(0, 4.5, 0), 0.16, 9.0, 6)
		_box(st, Vector3(0.6, 8.9, 0), Vector3(1.4, 0.22, 0.5), 2.0))
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.22, 0.23, 0.25)
	pm.roughness = 0.7
	var xfs: Array = []
	var cols: Array = []
	for k: int in [4, 5, 6, 7, 8, 9, 10, 11, 12, 13]:
		var poly: PackedVector2Array = road_paths[k]
		var rw: float = road_widths[k]
		var step := maxi(1, int(poly.size() / 14))
		for i in range(0, poly.size() - 1, step):
			var p := poly[i]
			var nxt := poly[mini(poly.size() - 1, i + 2)]
			var dir := (nxt - p).normalized()
			var nrm := Vector2(-dir.y, dir.x)
			for side: float in [-1.0, 1.0]:
				var q := p + nrm * side * (rw * 0.5 + 3.5)
				var y := road_height(q.x, q.y)
				xfs.append(Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.y)), Vector3(q.x, y, q.y)))
				cols.append(Color(1, 1, 1))
	_add_mm(pole, pm, xfs, cols, "StreetLights")
	stats["props"] += xfs.size()


func _build_rocks(rng: RandomNumberGenerator, quality: String) -> void:
	var rock := SphereMesh.new()
	rock.radius = 1.0
	rock.height = 2.0
	rock.radial_segments = 7
	rock.rings = 4
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(0.95, 0.92, 0.88)
	rm.roughness = 0.95
	Assets.pbr(rm, "aerial_rocks_02", true, 0.18)
	var xfs: Array = []
	var cols: Array = []
	var count := 1400 if quality != "low" else 600
	var guard := 0
	while xfs.size() < count and guard < count * 12:
		guard += 1
		var x := rng.randf_range(-HALF + 80, HALF - 80)
		var z := rng.randf_range(-HALF + 80, HALF - 80)
		var p := Vector2(x, z)
		var in_mount := p.distance_to(MOUNT_C) < 1250.0
		var in_desert := p.distance_to(DESERT_C) < 1500.0
		if not in_mount and not in_desert:
			continue
		if road_influence(x, z) > 0.02:
			continue
		var h := height_at(x, z)
		if h < SEA_LEVEL + 1.0:
			continue
		var s := rng.randf_range(1.4, 6.0)
		if in_mount:
			s = rng.randf_range(2.5, 14.0)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.5, 1.5), s * rng.randf_range(0.7, 1.3)))
		xfs.append(Transform3D(basis, Vector3(x, h - s * 0.3, z)))
		cols.append(Color.from_hsv(0.08, rng.randf_range(0.05, 0.2), rng.randf_range(0.6, 1.0)))
	_add_mm(rock, rm, xfs, cols, "Rocks")
	stats["props"] += xfs.size()


func _build_trees(rng: RandomNumberGenerator, quality: String) -> void:
	var trunk := _mesh_from(func(st: SurfaceTool) -> void:
		_cyl(st, Vector3(0, 3.0, 0), 0.42, 6.0, 6))
	var leaves := _mesh_from(func(st: SurfaceTool) -> void:
		_cone(st, Vector3(0, 0.2, 0), 3.1, 4.2, 7, Color(0.13, 0.34, 0.16))
		_cone(st, Vector3(0, 2.4, 0), 2.4, 3.6, 7, Color(0.18, 0.44, 0.20))
		_cone(st, Vector3(0, 4.4, 0), 1.6, 3.0, 7, Color(0.22, 0.52, 0.24)))
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color(0.27, 0.21, 0.14)
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color(1, 1, 1)
	lm.vertex_color_use_as_albedo = true
	lm.roughness = 0.9
	var tx: Array = []
	var lx: Array = []
	var lc: Array = []
	var count := 260 if quality != "low" else 110
	var guard := 0
	while tx.size() < count and guard < count * 25:
		guard += 1
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 900.0
		var x := COAST_C.x + cos(a) * r
		var z := COAST_C.y + sin(a) * r * 0.9
		if absf(x) > HALF - 60 or absf(z) > HALF - 60:
			continue
		if road_influence(x, z) > 0.02:
			continue
		var h := height_at(x, z)
		if h < SEA_LEVEL + 1.2 or h > 45.0:
			continue
		var s := rng.randf_range(0.8, 1.6)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s))
		tx.append(Transform3D(b, Vector3(x, h, z)))
		lx.append(Transform3D(b, Vector3(x, h + 6.2 * s, z)))
		lc.append(Color(1, 1, 1))
	_add_mm(trunk, tm, tx, [], "Trunks")
	_add_mm(leaves, lm, lx, lc, "Leaves")
	stats["props"] += tx.size() * 2


func _load_model(name: String) -> Mesh:
	var ps: PackedScene = load("res://models/%s/%s_1k.gltf" % [name, name])
	if ps == null:
		return null
	var inst := ps.instantiate()
	var found: Mesh = null
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh:
			found = mi.mesh
			break
	inst.free()
	return found


func _build_models(rng: RandomNumberGenerator, quality: String) -> void:
	var hero := _load_model("namaqualand_rocks_01")
	var boulder := _load_model("moon_rock_04")
	var spots := 0
	if hero:
		for i in (2 if quality != "low" else 1):
			var p := _pick_ground(rng, MOUNT_C, 1100.0)
			if p == Vector3.ZERO:
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = hero
			mi.position = p
			mi.rotation.y = rng.randf() * TAU
			mi.scale = Vector3.ONE * rng.randf_range(22.0, 34.0)
			mi.visibility_range_end = 1600.0
			_prop_root.add_child(mi)
			spots += 1
	if boulder:
		var n := 8 if quality != "low" else 4
		for i in n:
			var p := _pick_ground(rng, DESERT_C, 1300.0)
			if p == Vector3.ZERO:
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = boulder
			mi.position = p
			mi.rotation.y = rng.randf() * TAU
			mi.scale = Vector3.ONE * rng.randf_range(9.0, 16.0)
			mi.visibility_range_end = 700.0
			mi.visibility_range_end_margin = 80.0
			_prop_root.add_child(mi)
			spots += 1
	stats["props"] += spots


func _pick_ground(rng: RandomNumberGenerator, centre: Vector2, radius: float) -> Vector3:
	for attempt in 40:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * radius
		var x := centre.x + cos(a) * r
		var z := centre.y + sin(a) * r
		if absf(x) > HALF - 150 or absf(z) > HALF - 150:
			continue
		if road_influence(x, z) > 0.02:
			continue
		var h := height_at(x, z)
		if h < SEA_LEVEL + 2.0:
			continue
		return Vector3(x, h - 0.6, z)
	return Vector3.ZERO


func _build_stations(_rng: RandomNumberGenerator) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var spots := [[0, 0.30], [0, 0.72], [3, 0.45]]
	for s in spots:
		var p := find_road_point(s[0], s[1])
		var d := road_direction(s[0], s[1])
		var side := Vector3(d.z, 0, -d.x)
		var o: Vector3 = p + side * (road_widths[s[0]] * 0.5 + 12.0)
		var rot := Basis(Vector3.UP, atan2(d.x, d.z))
		var col := Color(0.85, 0.85, 0.86)
		_box(st, o + rot * Vector3(0, 6.0, 0), Vector3(22.0, 0.8, 14.0), 4.0, Color(0.9, 0.88, 0.85))
		for c in [Vector3(-9, 3, -5), Vector3(9, 3, -5), Vector3(-9, 3, 5), Vector3(9, 3, 5)]:
			_box(st, o + rot * c, Vector3(0.6, 6.0, 0.6), 2.0, col)
		_box(st, o + rot * Vector3(-4, 1.0, 0), Vector3(1.4, 2.0, 0.9), 2.0, Color(0.82, 0.2, 0.18))
		_box(st, o + rot * Vector3(4, 1.0, 0), Vector3(1.4, 2.0, 0.9), 2.0, Color(0.82, 0.2, 0.18))
		_box(st, o + rot * Vector3(0, 1.6, -8), Vector3(6.0, 3.2, 0.6), 2.0, Color(0.15, 0.55, 0.75))
		_box(st, o + rot * Vector3(0, 3.6, -8), Vector3(7.0, 1.2, 0.9), 2.0, Color(0.95, 0.95, 0.95))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.6
	mi.material_override = m
	mi.name = "FuelStations"
	_prop_root.add_child(mi)
	stats["props"] += 3


func _build_track_side(_rng: RandomNumberGenerator) -> void:
	if track_idx < 0:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var t := 0.0
	while t < 1.0:
		var p := find_road_point(track_idx, t)
		var d := road_direction(track_idx, t)
		var side := Vector3(d.z, 0, -d.x)
		var rot := Basis(Vector3.UP, atan2(d.x, d.z))
		var base: Vector3 = p + side * 22.0
		# stepped grandstand with roof
		for step in 5:
			_box(st, base + rot * Vector3(0, 0.6 + step * 1.2, -step * 2.6),
					Vector3(26.0, 1.2, 2.6), 4.0, Color(0.72, 0.72, 0.74))
		for c in [Vector3(-12, 4.0, -6), Vector3(12, 4.0, -6), Vector3(-12, 4.0, -16), Vector3(12, 4.0, -16)]:
			_box(st, base + rot * c, Vector3(0.7, 8.0, 0.7), 2.0, Color(0.4, 0.4, 0.42))
		_box(st, base + rot * Vector3(0, 8.4, -11), Vector3(28.0, 0.6, 22.0), 4.0, Color(0.55, 0.56, 0.6))
		t += 0.24
	# pit building on the main straight
	var pp := find_road_point(track_idx, 0.0)
	var pd := road_direction(track_idx, 0.0)
	var pside := Vector3(pd.z, 0, -pd.x)
	var prot := Basis(Vector3.UP, atan2(pd.x, pd.z))
	var pb: Vector3 = pp - pside * 24.0
	_box(st, pb + prot * Vector3(0, 5.0, 0), Vector3(60.0, 10.0, 14.0), 6.0, Color(0.8, 0.8, 0.82))
	_box(st, pb + prot * Vector3(0, 10.6, 0), Vector3(62.0, 1.2, 16.0), 4.0, Color(0.3, 0.32, 0.36))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.7
	mi.material_override = m
	mi.name = "TrackSide"
	_prop_root.add_child(mi)
	stats["props"] += 5


# ---------------- queries ----------------
func is_water(x: float, z: float) -> bool:
	return height_at(x, z) < SEA_LEVEL + 0.3


func find_road_point(idx: int, t: float) -> Vector3:
	var poly: PackedVector2Array = road_paths[idx]
	var i := clampi(int(t * (poly.size() - 1)), 0, poly.size() - 1)
	var p := poly[i]
	return Vector3(p.x, road_height(p.x, p.y) + 0.5, p.y)


func road_direction(idx: int, t: float) -> Vector3:
	var poly: PackedVector2Array = road_paths[idx]
	var i := clampi(int(t * (poly.size() - 1)), 0, poly.size() - 2)
	var a := poly[i]
	var b := poly[i + 1]
	return Vector3(b.x - a.x, 0, b.y - a.y).normalized()


func stats_line() -> String:
	return "chunks=%d tris=%d props=%d roads=%d build_ms=%d" % [
		stats["chunks"], stats["tris"], stats["props"], road_paths.size(), build_ms]
