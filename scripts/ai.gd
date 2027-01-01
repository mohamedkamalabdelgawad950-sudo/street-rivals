extends RefCounted
class_name AIDriver

var track: Track
var skill: float
var lane: float
var stuck := 0.0
var reverse := 0.0
var avoid_lat := 0.0   # set by main: sidestep away from street traffic
var slow := false      # set by main: a slow car is right in front


func _init(t: Track, sk := 0.93, ln := 0.0) -> void:
	track = t
	skill = sk
	lane = ln


func control(car: Car, s: float, dt: float) -> Dictionary:
	var speed := absf(car.v_long)
	var look := 8.0 + speed * 0.60
	var lane_use := clampf(lane + avoid_lat, -7.2, 7.2)
	var target := track.point_at(s + look / track.total, lane_use)
	var dx := target.x - car.pos.x
	var dz := target.z - car.pos.z
	var desired := atan2(dx, dz)
	var diff := wrapf(desired - car.yaw, -PI, PI)
	var steer := clampf(diff * 2.3, -1.0, 1.0)

	var max_curv := 0.0
	var horizon := 26.0 + speed * 3.6
	var d := 5.0
	while d < horizon:
		var idx := track.sample_at_s(s + d / track.total)
		max_curv = maxf(max_curv, track.curvs[idx])
		d += 6.0
	var vmax := 99.0
	if max_curv > 0.0001:
		vmax = sqrt((car.max_lat_accel * 0.72) / max_curv) * skill
	vmax = minf(vmax, 62.0)
	if slow:
		vmax = minf(vmax, 27.0)
	if absf(avoid_lat) > 0.1:
		vmax *= 0.90   # easing round a slower car costs a little

	var throttle := 0.0
	var brake := 0.0
	if speed < vmax - 1.5:
		throttle = 1.0
	elif speed > vmax + 2.5:
		brake = clampf((speed - vmax) / 8.0, 0.0, 1.0)
	else:
		throttle = 0.35

	if speed < 2.2:
		stuck += dt
	else:
		stuck = 0.0
	if stuck > 1.4:
		reverse = 0.9
		stuck = 0.0
	if reverse > 0.0:
		reverse -= dt
		throttle = 0.0
		brake = 1.0
		steer = -steer

	return {"throttle": throttle, "brake": brake, "steer": steer}
