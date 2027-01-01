extends CanvasLayer
class_name HUD

var speed_label: Label
var gear_label: Label
var lap_label: Label
var time_label: Label
var best_label: Label
var pos_label: Label
var countdown_label: Label
var minimap: Control
var touch := {"left": false, "right": false, "gas": false, "brake": false, "nitro": false}
var nitro_bar: ColorRect
var nitro_fill: ColorRect
var drift_tag: Label
var rpm_bg: ColorRect
var rpm_fill: ColorRect
var drift_label: Label
var unit_label: Label
var _zones: Array = []            # [{key, rect, btn}]
var _fingers := {}                # touch index -> zone key
var _root: Control
var track: Track
var cars_dots: Array = []
var player_dot := Vector3.ZERO
var player_yaw := 0.0
var lap_times_text := ""


func _ready() -> void:
	layer = 10
	var root := Control.new()
	_root = root
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	lap_label = _label(root, "LAP 1/3", 22, Color(1, 1, 1))
	lap_label.position = Vector2(24, 14)
	time_label = _label(root, "0:00.000", 30, Color(1, 1, 1))
	time_label.position = Vector2(24, 42)
	best_label = _label(root, "BEST --:--.---", 17, Color(1, 1, 1, 0.75))
	best_label.position = Vector2(24, 82)
	pos_label = _label(root, "POS 1/4", 22, Color(1.0, 0.7, 0.23))
	pos_label.position = Vector2(24, 108)

	speed_label = _label(root, "0", 62, Color(1, 1, 1))
	speed_label.position = Vector2(1040, 4)
	speed_label.size = Vector2(216, 70)
	speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	unit_label = _label(root, "km/h", 18, Color(1, 1, 1, 0.70))
	unit_label.position = Vector2(1140, 64)
	unit_label.size = Vector2(116, 24)
	unit_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	gear_label = _label(root, "N", 30, Color(1.0, 0.7, 0.23))
	gear_label.position = Vector2(1000, 22)
	gear_label.size = Vector2(30, 40)
	gear_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	# rpm strip under the speed readout (plan item 7)
	rpm_bg = ColorRect.new()
	rpm_bg.color = Color(0.06, 0.07, 0.1, 0.55)
	rpm_bg.position = Vector2(1040, 96)
	rpm_bg.size = Vector2(216, 9)
	rpm_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(rpm_bg)
	rpm_fill = ColorRect.new()
	rpm_fill.color = Color(1.0, 0.72, 0.20, 0.95)
	rpm_fill.position = Vector2(1040, 96)
	rpm_fill.size = Vector2(0, 9)
	rpm_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(rpm_fill)
	drift_label = _label(root, "", 34, Color(1.0, 0.85, 0.35))
	drift_label.position = Vector2(860, 452)
	drift_label.size = Vector2(396, 46)
	drift_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	countdown_label = _label(root, "", 130, Color(1.0, 0.7, 0.23))
	countdown_label.position = Vector2(440, 240)
	countdown_label.size = Vector2(400, 170)
	countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	countdown_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	minimap = Control.new()
	minimap.position = Vector2(250, 10)
	minimap.size = Vector2(140, 140)
	minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	minimap.draw.connect(_draw_minimap)
	root.add_child(minimap)

	_touch_button(root, "\u25C0", Vector2(26, 596), Vector2(96, 96), "left")
	_touch_button(root, "\u25B6", Vector2(138, 596), Vector2(96, 96), "right")
	_touch_button(root, "GAS", Vector2(1128, 588), Vector2(120, 108), "gas")
	_touch_button(root, "BRK", Vector2(1004, 606), Vector2(110, 88), "brake")
	_touch_button(root, "NOS", Vector2(880, 606), Vector2(110, 88), "nitro")

	# nitro tank, drawn next to the NOS button
	nitro_bar = ColorRect.new()
	nitro_bar.color = Color(0.06, 0.07, 0.1, 0.55)
	nitro_bar.size = Vector2(14, 88)
	nitro_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(nitro_bar)
	nitro_fill = ColorRect.new()
	nitro_fill.color = Color(0.35, 0.85, 1.0, 0.95)
	nitro_fill.size = Vector2(14, 0)
	nitro_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nitro_bar.add_child(nitro_fill)

	drift_tag = _label(root, "DRIFT", 26, Color(0.35, 0.85, 1.0))
	drift_tag.position = Vector2(600, 120)
	drift_tag.size = Vector2(200, 40)
	drift_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	drift_tag.visible = false
	get_viewport().size_changed.connect(_place_zones)
	_place_zones()


func _label(parent: Control, text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _touch_button(parent: Control, text: String, anchor_pos: Vector2, sz: Vector2, key: String) -> void:
	var b := Button.new()
	b.text = text
	b.size = sz
	b.position = anchor_pos
	b.add_theme_font_size_override("font_size", 22)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.1, 0.55)
	sb.set_corner_radius_all(18)
	sb.set_border_width_all(2)
	sb.border_color = Color(1, 1, 1, 0.18)
	b.add_theme_stylebox_override("normal", sb)
	var sb2 := sb.duplicate()
	sb2.bg_color = Color(1.0, 0.7, 0.23, 0.45)
	b.add_theme_stylebox_override("pressed", sb2)
	b.add_theme_stylebox_override("hover", sb)
	b.focus_mode = Control.FOCUS_NONE
	# Visuals only: touch is handled in _input by rect hit-test. Godot's Button
	# button_up does not reliably fire for a touch release, which left GAS stuck
	# on (the car kept accelerating with no finger on the screen).
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(b)
	_zones.append({"key": key, "rect": Rect2(anchor_pos, sz), "btn": b})


## Touch handling that does not depend on mouse emulation or Button signals:
## a finger press is matched to a zone rect, a drag moves the finger between
## zones, and lifting the finger clears that zone. Works with several fingers.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_hit(event.position, event.index)
		else:
			_lift(event.index)
	elif event is InputEventMouseButton:
		# a desktop player has no touch screen: the same zones answer the mouse
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_hit(event.position, 1000)
			else:
				_lift(1000)
	elif event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_hit(event.position, 1000)
	elif event is InputEventScreenDrag:
		_hit(event.position, event.index)


## Phone screens are not 16:9, so the pedals are pinned to the real canvas
## corners instead of fixed pixels: on a wider or taller screen they stay
## under the thumbs. On a 1280x720 canvas this reproduces the old positions.
func _place_zones() -> void:
	var w := 1280.0
	var h := 720.0
	if _root != null and _root.size.x > 1.0:
		w = _root.size.x
		h = _root.size.y
	var pos := {
		"left": Vector2(26, h - 124),
		"right": Vector2(138, h - 124),
		"brake": Vector2(w - 276, h - 114),
		"gas": Vector2(w - 152, h - 132),
		"nitro": Vector2(w - 420, h - 114),
	}
	for z in _zones:
		var p: Vector2 = pos[z["key"]]
		var sz: Vector2 = (z["rect"] as Rect2).size
		z["rect"] = Rect2(p, sz)
		(z["btn"] as Button).position = p
	if nitro_bar != null:
		nitro_bar.position = Vector2(w - 444, h - 114)


## Live nitro tank + drift flag. Called from main each frame.
## rpm strip: 0..1 of the current gear's rev range
func show_rpm(v: float) -> void:
	var t := clampf(v, 0.0, 1.0)
	rpm_fill.size = Vector2(216.0 * t, 9)
	rpm_fill.color = Color(1.0, 0.72, 0.20, 0.95).lerp(Color(1.0, 0.22, 0.16, 0.98), clampf((t - 0.70) / 0.30, 0.0, 1.0))


## drift score, kept on screen while the slide is live and for a moment after
func show_drift(score: float, active: bool, mult: float) -> void:
	if score < 1.0:
		drift_label.text = ""
		return
	drift_label.text = "DRIFT %d   x%.1f" % [int(score), mult]
	drift_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35) if active else Color(1.0, 1.0, 1.0, 0.55))


func show_nitro(charge: float, drifting_now: bool) -> void:
	if nitro_bar == null:
		return
	var h := nitro_bar.size.y
	nitro_fill.size = Vector2(nitro_bar.size.x, h * clampf(charge, 0.0, 1.0))
	nitro_fill.position = Vector2(0, h - nitro_fill.size.y)
	nitro_fill.color = Color(1.0, 0.72, 0.25, 0.95) if charge >= 0.34 else Color(0.35, 0.85, 1.0, 0.9)
	drift_tag.visible = drifting_now


func _canvas_pos(screen_pos: Vector2) -> Vector2:
	if _root == null:
		return screen_pos
	return _root.get_global_transform_with_canvas().affine_inverse() * screen_pos


func _zone_at(p: Vector2) -> Variant:
	for z in _zones:
		if (z["rect"] as Rect2).has_point(p):
			return z
	return null


func _hit(screen_pos: Vector2, index: int) -> void:
	# Godot delivers touch positions in viewport coordinates, so the raw
	# position is tried first; if it matches nothing (a platform that reports
	# window pixels instead) the canvas-transformed position is tried next.
	var z = _zone_at(screen_pos)
	if z == null:
		z = _zone_at(_canvas_pos(screen_pos))
	if z != null:
		if _fingers.get(index, "") == z["key"]:
			return
		_lift(index)
		_fingers[index] = z["key"]
		touch[z["key"]] = true
		(z["btn"] as Button).modulate = Color(1.35, 1.35, 1.35)
		return
	_lift(index)


func _lift(index: int) -> void:
	if not _fingers.has(index):
		return
	var key: String = _fingers[index]
	_fingers.erase(index)
	for z in _zones:
		if z["key"] == key:
			(z["btn"] as Button).modulate = Color(1, 1, 1)
	# a zone stays on only while some finger is still in it
	var still := false
	for k in _fingers.values():
		if k == key:
			still = true
	touch[key] = still


func clear_touch() -> void:
	_fingers.clear()
	for k in touch.keys():
		touch[k] = false
	for z in _zones:
		(z["btn"] as Button).modulate = Color(1, 1, 1)


func setup_map(t: Track) -> void:
	track = t
	minimap.queue_redraw()


func _draw_minimap() -> void:
	if track == null:
		return
	var mn := Vector2(INF, INF)
	var mx := Vector2(-INF, -INF)
	for p in track.pts:
		mn.x = minf(mn.x, p.x)
		mn.y = minf(mn.y, p.z)
		mx.x = maxf(mx.x, p.x)
		mx.y = maxf(mx.y, p.z)
	var pad := 8.0
	var sz := minimap.size
	var sc := minf((sz.x - pad * 2.0) / (mx.x - mn.x), (sz.y - pad * 2.0) / (mx.y - mn.y))
	var off := (sz - (mx - mn) * sc) * 0.5 - mn * sc
	var cols := PackedVector2Array()
	for i in range(0, track.count, 6):
		var p: Vector3 = track.pts[i]
		cols.append(Vector2(p.x, p.z) * sc + off)
	cols.append(Vector2(track.pts[0].x, track.pts[0].z) * sc + off)
	minimap.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.03, 0.05, 0.08, 0.42), true)
	minimap.draw_polyline(cols, Color(0.10, 0.11, 0.13, 0.95), 13.0)
	minimap.draw_polyline(cols, Color(0.62, 0.65, 0.70, 0.95), 9.0)
	minimap.draw_polyline(cols, Color(1, 1, 1, 0.55), 1.5)
	var sp := Vector2(track.pts[0].x, track.pts[0].z) * sc + off
	minimap.draw_circle(sp, 4.0, Color(0.55, 1.0, 0.55))
	for c in cars_dots:
		minimap.draw_circle(Vector2(c.x, c.z) * sc + off, 3.0, Color(0.5, 0.8, 1.0))
	var pp := Vector2(player_dot.x, player_dot.z) * sc + off
	minimap.draw_circle(pp, 5.0, Color(1.0, 0.7, 0.23))


func fmt_time(ms: float) -> String:
	if ms <= 0.0 or not is_finite(ms):
		return "--:--.---"
	var m := int(ms / 60000.0)
	var s := int(fmod(ms, 60000.0) / 1000.0)
	var t := int(fmod(ms, 1000.0))
	return "%d:%02d.%03d" % [m, s, t]
