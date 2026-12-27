p = 'scripts/world.gd'
s = open(p).read()

old_start = s.index("func build_road_network() -> void:")
old_end = s.index("func _add_path(")
new_fn = '''func _make_curve(pts2: Array, smooth := 0.22) -> Curve3D:
	var c := Curve3D.new()
	var n := pts2.size()
	for i in n:
		var p := Vector3(pts2[i].x, 0.0, pts2[i].y)
		var prev: Vector2 = pts2[maxi(0, i - 1)]
		var nxt: Vector2 = pts2[mini(n - 1, i + 1)]
		var dir := (nxt - prev) * smooth
		c.add_point(p, Vector3(-dir.x, 0, -dir.y), Vector3(dir.x, 0, dir.y))
	return c


func build_road_network() -> void:
	var highway := _make_curve([Vector2(-1750, -1500), Vector2(-1200, -950), Vector2(-500, -700),
			Vector2(100, -520), Vector2(600, -420), Vector2(950, -250), Vector2(1000, 200),
			Vector2(700, 600), Vector2(400, 950), Vector2(250, 1250), Vector2(200, 1600)])
	_add_path(highway, 15.0)

	var ring_pts: Array = []
	for i in 12:
		var a := TAU * float(i) / 12.0
		ring_pts.append(Vector2(CITY_C.x + cos(a) * 520.0, CITY_C.y + sin(a) * 520.0))
	ring_pts.append(ring_pts[0])
	_add_path(_make_curve(ring_pts, 0.12), 12.0)

	var desert_trail := _make_curve([Vector2(-1200, -950), Vector2(-1500, -500), Vector2(-1350, 100),
			Vector2(-900, 400), Vector2(-400, 500), Vector2(100, 300), Vector2(500, -100)])
	_add_path(desert_trail, 8.0)

	var coast_road := _make_curve([Vector2(250, 1250), Vector2(-200, 1400), Vector2(-700, 1500), Vector2(-1200, 1550)])
	_add_path(coast_road, 11.0)

	_rasterize_roads()


'''
s = s[:old_start] + new_fn + s[old_end:]
open(p, 'w').write(s)
print("world.gd roads rewritten")
