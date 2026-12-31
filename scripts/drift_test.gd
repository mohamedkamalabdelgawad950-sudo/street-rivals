extends SceneTree
## Pure physics check for drift + nitro: no scene, no rendering, deterministic.

func _init() -> void:
	var dt := 1.0 / 60.0
	# --- baseline: 30 m/s, gas only, no steering ---
	var a := Car.new()
	a.v_long = 30.0
	for i in 60:
		a.update_car(dt, 1.0, 0.0, 0.0, false, 1.0, false)
	print("BASE   after 1s gas: v_long=%.2f v_lat=%.2f yaw_rate=%.2f drifting=%s" % [a.v_long, a.v_lat, a.yaw_rate, str(a.drifting)])

	# --- drift: 30 m/s, brake + full left ---
	var b := Car.new()
	b.v_long = 30.0
	var max_slip := 0.0
	var drift_frames := 0
	var start_yaw := b.yaw
	# real drift: stab the brake, then stay on the gas through the corner
	for i in 24:
		b.update_car(dt, 0.0, 1.0, -1.0, false, 1.0, false)
		if b.drifting:
			drift_frames += 1
		max_slip = maxf(max_slip, absf(b.slip))
	var yaw_mid := b.yaw
	for i in 96:
		b.update_car(dt, 1.0, 0.0, -1.0, false, 1.0, false)
		if b.drifting:
			drift_frames += 1
		max_slip = maxf(max_slip, absf(b.slip))
	print("DRIFT  brake 0.4s then gas 1.6s: drift_frames=%d max_slip=%.3f (%.1f deg) v_lat=%.2f yaw_mid=%.2f yaw_end=%.2f v_long=%.2f nitro=%.3f" % [drift_frames, max_slip, rad_to_deg(max_slip), b.v_lat, yaw_mid, b.yaw, b.v_long, b.nitro])

	# --- same corner without the brake, to show the drift is what rotated it ---
	var c := Car.new()
	c.v_long = 30.0
	for i in 120:
		c.update_car(dt, 0.0, 0.0, -1.0, false, 1.0, false)
	print("TURN   2s coast+left (no brake): drifting=%s yaw=%.2f v_lat=%.2f yaw_rate=%.2f" % [str(c.drifting), c.yaw, c.v_lat, c.yaw_rate])

	# --- nitro: tank full, press once ---
	var d := Car.new()
	d.v_long = 30.0
	d.nitro = 1.0
	var before := d.v_long
	for i in 60:
		d.update_car(dt, 1.0, 0.0, 0.0, false, 1.0, true)
	print("NOS    after 1s: v_long %.2f -> %.2f (nitro_t=%.2f nitro=%.2f)" % [before, d.v_long, d.nitro_t, d.nitro])
	var e := Car.new()
	e.v_long = 30.0
	for i in 60:
		e.update_car(dt, 1.0, 0.0, 0.0, false, 1.0, false)
	print("NO-NOS after 1s: v_long %.2f -> %.2f" % [before, e.v_long])
	print("NITRO DELTA: +%.2f m/s" % (d.v_long - e.v_long))
	quit()
