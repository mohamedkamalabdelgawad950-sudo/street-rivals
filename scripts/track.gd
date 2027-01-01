extends RefCounted
class_name Track

const ROAD_HALF := 10.5          # three lanes, like the reference
const KERB_W := 1.5
const WALL_OFF := 7.2 + 1.5 + 1.2
const WALL_H := 0.95

var count := 1000
var pts: Array[Vector3] = []
var tans: Array[Vector3] = []
var nors: Array[Vector3] = []
var ds: PackedFloat32Array = []
var ss: PackedFloat32Array = []
var curvs: PackedFloat32Array = []
var total := 0.0
var kind := "coast"
var hs := PackedFloat32Array()   # road height per point (metres)
var slopes := PackedFloat32Array()  # dh/ds along travel, + is uphill


func _init(n: int = 1000, kind_in := "coast") -> void:
	count = n
	kind = kind_in
	if kind == "mountain":
		# long sweeping mountain bends: same closed-loop style as the coast, so
		# the layout is deterministic (no RNG) and the tests stay repeatable.
		for i in count:
			var th := float(i) / float(count) * TAU
			var r := 260.0 + 40.0 * sin(2.0 * th + 0.4) + 20.0 * sin(5.0 * th + 0.8) + 6.0 * sin(9.0 * th)
			pts.append(Vector3(cos(th) * r, 0.0, sin(th) * r))
	else:
		for i in count:
			var th := float(i) / float(count) * TAU
			var r := 176.0 + 34.0 * sin(3.0 * th) + 26.0 * cos(2.0 * th) + 10.0 * sin(5.0 * th + 0.9)
			pts.append(Vector3(cos(th) * r, 0.0, sin(th) * r))
	for i in count:
		var a := pts[(i - 1 + count) % count]
		var b := pts[(i + 1) % count]
		tans.append((b - a).normalized())
		nors.append(Vector3(tans[i].z, 0.0, -tans[i].x))
	var d := 0.0
	ds.resize(count)
	ss.resize(count)
	curvs.resize(count)
	for i in count:
		ds[i] = d
		var nxt := pts[(i + 1) % count]
		d += pts[i].distance_to(nxt)
	total = d
	for i in count:
		ss[i] = ds[i] / total
		var t2 := tans[(i + 1) % count]
		var ang := acos(clampf(tans[i].dot(t2), -1.0, 1.0))
		curvs[i] = ang / maxf(0.0001, total / float(count))
	hs.resize(count)
	slopes.resize(count)
	for i in count:
		var h := 0.0
		if kind == "mountain":
			h = 16.0 * sin(TAU * ss[i]) + 5.0 * sin(TAU * 2.0 * ss[i] + 1.1)
		hs[i] = h
		pts[i].y = h
	for i in count:
		var i2 := (i + 1) % count
		var run: float = maxf(0.0001, pts[i].distance_to(pts[i2]))
		slopes[i] = (hs[i2] - hs[i]) / run


func project(p: Vector3, hint: int) -> Dictionary:
	var best := -1
	var bestd := INF
	var win := 45
	for k in range(-win, win + 1):
		var i := ((hint + k) % count + count) % count
		var dx := p.x - pts[i].x
		var dz := p.z - pts[i].z
		var dd := dx * dx + dz * dz
		if dd < bestd:
			bestd = dd
			best = i
	var lat := (p.x - pts[best].x) * nors[best].x + (p.z - pts[best].z) * nors[best].z
	return {"i": best, "lat": lat, "s": ss[best]}


func project_global(p: Vector3) -> Dictionary:
	var best := 0
	var bestd := INF
	for i in count:
		var dx := p.x - pts[i].x
		var dz := p.z - pts[i].z
		var dd := dx * dx + dz * dz
		if dd < bestd:
			bestd = dd
			best = i
	var lat := (p.x - pts[best].x) * nors[best].x + (p.z - pts[best].z) * nors[best].z
	return {"i": best, "lat": lat, "s": ss[best]}


func sample_at_s(s: float) -> int:
	var idx := int(round(fposmod(s, 1.0) * count)) % count
	return idx


## Road surface height at a lap position, interpolated between samples.
func height_at(s: float) -> float:
	var f := fposmod(s, 1.0) * float(count)
	var i := int(f) % count
	var i2 := (i + 1) % count
	return lerpf(hs[i], hs[i2], f - float(int(f)))


## Uphill gradient (dh/ds) at a lap position; 0.0 on the coast map.
func slope_at(s: float) -> float:
	var i := sample_at_s(s)
	return slopes[i]


func point_at(s: float, lat: float) -> Vector3:
	var i := sample_at_s(s)
	return pts[i] + nors[i] * lat


static func delta_s(a: float, b: float) -> float:
	var d := b - a
	if d > 0.5:
		d -= 1.0
	if d < -0.5:
		d += 1.0
	return d


func grid_pose(slot: int, row_gap := 9.0, col_gap := 4.4) -> Dictionary:
	var row := slot / 2
	var col := -1.0 if slot % 2 == 0 else 1.0
	var d_back := 12.0 + row * row_gap
	var i := sample_at_s(1.0 - d_back / total)
	var lat := col * col_gap
	return {
		"pos": pts[i] + nors[i] * lat,
		"yaw": atan2(tans[i].x, tans[i].z),
		"s": ss[i],
	}


func _ribbon(lat_a: float, lat_b: float, y: float, uv_scale: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		var i2 := (i + 1) % count
		var a := pts[i] + nors[i] * lat_a + Vector3(0, y, 0)
		var b := pts[i] + nors[i] * lat_b + Vector3(0, y, 0)
		var c := pts[i2] + nors[i2] * lat_a + Vector3(0, y, 0)
		var d := pts[i2] + nors[i2] * lat_b + Vector3(0, y, 0)
		var v0 := ds[i] / uv_scale
		var v1 := ds[i2] / uv_scale
		# winding: counter-clockwise seen from above, so the surface faces up
		_tri(st, a, b, c, Vector2(0, v0), Vector2(1, v0), Vector2(0, v1))
		_tri(st, b, d, c, Vector2(1, v0), Vector2(1, v1), Vector2(0, v1))
	return st.commit()


func _tri(st: SurfaceTool, p1: Vector3, p2: Vector3, p3: Vector3, u1: Vector2, u2: Vector2, u3: Vector2) -> void:
	st.set_normal(Vector3.UP)
	st.set_uv(u1)
	st.add_vertex(p1)
	st.set_normal(Vector3.UP)
	st.set_uv(u2)
	st.add_vertex(p2)
	st.set_normal(Vector3.UP)
	st.set_uv(u3)
	st.add_vertex(p3)


func _wall(lat: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		var i2 := (i + 1) % count
		var a := pts[i] + nors[i] * lat
		var b := pts[i2] + nors[i2] * lat
		var a2 := a + Vector3(0, WALL_H, 0)
		var b2 := b + Vector3(0, WALL_H, 0)
		var n := -nors[i] * signf(lat)
		for v in [[a, n, Vector2(0, 0)], [b, n, Vector2(1, 0)], [b2, n, Vector2(1, 1)], [a, n, Vector2(0, 0)], [b2, n, Vector2(1, 1)], [a2, n, Vector2(0, 1)]]:
			st.set_normal(v[1])
			st.set_uv(v[2])
			st.add_vertex(v[0])
	return st.commit()


func build_road() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Road"
	mi.mesh = _ribbon(-ROAD_HALF, ROAD_HALF, 0.0, 9.0)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.60, 0.60, 0.62)
	m.albedo_texture = GameTextures.asphalt()
	m.uv1_scale = Vector3(3.0, 40.0, 1.0)
	m.roughness = 0.95
	m.metallic = 0.0
	mi.material_override = m
	return mi


func build_kerbs() -> Node3D:
	var root := Node3D.new()
	root.name = "Kerbs"
	for side in [-1.0, 1.0]:
		var mi := MeshInstance3D.new()
		mi.mesh = _ribbon(side * ROAD_HALF, side * (ROAD_HALF + KERB_W), 0.06, 4.0)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.85, 0.2, 0.16)
		m.roughness = 0.7
		mi.material_override = m
		root.add_child(mi)
	return root


func build_walls() -> Node3D:
	var root := Node3D.new()
	root.name = "Walls"
	for side in [-1.0, 1.0]:
		var mi := MeshInstance3D.new()
		mi.mesh = _wall(side * WALL_OFF)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.96, 0.94, 0.89)
		m.albedo_texture = GameTextures.concrete()
		m.uv1_scale = Vector3(1.0, 34.0, 1.0)
		m.roughness = 0.8
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = m
		root.add_child(mi)
	return root


func build_dashes() -> Node3D:
	var root := Node3D.new()
	root.name = "Markings"
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.92, 0.92, 0.88)
	m.roughness = 0.7
	# two dashed dividers -> three lanes
	var box := BoxMesh.new()
	box.size = Vector3(0.20, 0.02, 3.0)
	for lane in [-1.0, 1.0]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = box
		var n := int(total / 10.0)
		mm.instance_count = n
		for i in n:
			var idx := sample_at_s(float(i) * 10.0 / total)
			var off: Vector3 = nors[idx] * (lane * ROAD_HALF / 3.0)
			var xf := Transform3D(Basis(Vector3.UP, atan2(tans[idx].x, tans[idx].z)), pts[idx] + off + Vector3(0, 0.015, 0))
			mm.set_instance_transform(i, xf)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = m
		root.add_child(mmi)
	# solid white edge lines
	for side in [-1.0, 1.0]:
		var edge := MeshInstance3D.new()
		edge.mesh = _ribbon(side * (ROAD_HALF - 0.45), side * (ROAD_HALF - 0.15), 0.017, 4.0)
		edge.material_override = m
		root.add_child(edge)
	return root
