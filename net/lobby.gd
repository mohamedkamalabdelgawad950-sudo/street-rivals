extends Control
class_name NetLobby

## The LAN screen: name, car colour, host or join, the player list, ready and a
## host-only start. It owns no network code; main.gd wires the signals to
## NetSession and calls refresh() with whatever the session reports.

signal host_pressed(player_name: String, color: int)
signal join_pressed(target: String, player_name: String, color: int)
signal ready_pressed(ready_state: bool)
signal start_pressed
signal back_pressed

const AMBER := Color(1.0, 0.68, 0.18)

var name_edit: LineEdit
var join_edit: LineEdit
var code_label: Label
var list_label: Label
var status_label: Label
var ready_button: Button
var start_button: Button
var host_button: Button
var join_button: Button
var color_buttons: Array[Button] = []
var color := 0
var _ready_state := false


func build() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.04, 0.06, 0.94)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var title := Label.new()
	title.text = "LAN RACE"
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", AMBER)
	title.position = Vector2(80, 48)
	add_child(title)

	var sub := Label.new()
	sub.text = "Same network only. One player hosts, the others join with the code."
	sub.add_theme_font_size_override("font_size", 16)
	sub.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	sub.position = Vector2(84, 130)
	add_child(sub)

	_label_at("NAME", Vector2(84, 180))
	name_edit = LineEdit.new()
	name_edit.text = "PLAYER"
	name_edit.max_length = 12
	name_edit.position = Vector2(84, 204)
	name_edit.size = Vector2(300, 42)
	name_edit.add_theme_font_size_override("font_size", 20)
	add_child(name_edit)

	_label_at("CAR COLOUR", Vector2(84, 262))
	for i in 4:
		var b := Button.new()
		b.position = Vector2(84 + i * 60, 286)
		b.size = Vector2(48, 48)
		var sb := StyleBoxFlat.new()
		sb.bg_color = main_colors()[i]
		sb.set_corner_radius_all(10)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("pressed", sb)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_on_color.bind(i))
		add_child(b)
		color_buttons.append(b)

	host_button = Button.new()
	host_button.text = "HOST A ROOM"
	host_button.position = Vector2(84, 370)
	host_button.size = Vector2(300, 60)
	host_button.add_theme_font_size_override("font_size", 22)
	host_button.pressed.connect(_on_host)
	add_child(host_button)

	join_edit = LineEdit.new()
	join_edit.placeholder_text = "join code, or 192.168.1.5:47810"
	join_edit.position = Vector2(84, 452)
	join_edit.size = Vector2(300, 42)
	join_edit.add_theme_font_size_override("font_size", 18)
	add_child(join_edit)

	join_button = Button.new()
	join_button.text = "JOIN"
	join_button.position = Vector2(84, 504)
	join_button.size = Vector2(300, 56)
	join_button.add_theme_font_size_override("font_size", 22)
	join_button.pressed.connect(_on_join)
	add_child(join_button)

	code_label = Label.new()
	code_label.position = Vector2(420, 370)
	code_label.add_theme_font_size_override("font_size", 30)
	code_label.add_theme_color_override("font_color", Color(1, 1, 1))
	add_child(code_label)

	list_label = Label.new()
	list_label.position = Vector2(420, 430)
	list_label.add_theme_font_size_override("font_size", 20)
	list_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	add_child(list_label)

	ready_button = Button.new()
	ready_button.text = "READY"
	ready_button.position = Vector2(84, 596)
	ready_button.size = Vector2(200, 56)
	ready_button.add_theme_font_size_override("font_size", 20)
	ready_button.pressed.connect(_on_ready)
	add_child(ready_button)

	start_button = Button.new()
	start_button.text = "START RACE"
	start_button.position = Vector2(300, 596)
	start_button.size = Vector2(220, 56)
	start_button.add_theme_font_size_override("font_size", 20)
	start_button.pressed.connect(func() -> void: start_pressed.emit())
	add_child(start_button)

	status_label = Label.new()
	status_label.position = Vector2(84, 668)
	status_label.add_theme_font_size_override("font_size", 16)
	status_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
	add_child(status_label)

	var back := Button.new()
	back.text = "BACK"
	back.position = Vector2(1100, 60)
	back.size = Vector2(120, 52)
	back.add_theme_font_size_override("font_size", 18)
	back.pressed.connect(func() -> void: back_pressed.emit())
	add_child(back)

	start_button.visible = false
	refresh([], false, 1, false)


func main_colors() -> Array:
	return [Color(1.0, 0.54, 0.12), Color(0.23, 0.82, 1.0), Color(0.85, 0.23, 0.29), Color(0.95, 0.88, 0.29)]


func _label_at(text: String, at: Vector2) -> void:
	var l := Label.new()
	l.text = text
	l.position = at
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	add_child(l)


func _on_color(i: int) -> void:
	color = i
	for k in color_buttons.size():
		color_buttons[k].modulate = Color(1, 1, 1) if k == i else Color(1, 1, 1, 0.45)


func _on_host() -> void:
	host_pressed.emit(name_edit.text.strip_edges(), color)


func _on_join() -> void:
	join_pressed.emit(join_edit.text.strip_edges(), name_edit.text.strip_edges(), color)


func _on_ready() -> void:
	_ready_state = not _ready_state
	ready_button.text = "READY" if not _ready_state else "NOT READY"
	ready_pressed.emit(_ready_state)


func set_status(text: String) -> void:
	status_label.text = text


func set_code(text: String, address: String) -> void:
	if text == "":
		code_label.text = ""
		return
	code_label.text = "CODE  " + text
	status_label.text = "hosting on " + address


func set_online(online: bool, hosting: bool) -> void:
	host_button.visible = not online
	join_button.visible = not online
	join_edit.visible = not online
	name_edit.editable = not online
	start_button.visible = hosting
	ready_button.visible = online


## players: [{id, name, color, ready, car}], my_id: this process's peer id.
func refresh(players: Array, started: bool, my_id: int, hosting: bool) -> void:
	set_online(players.size() > 0, hosting)
	var lines := PackedStringArray()
	if players.is_empty():
		list_label.text = ""
	else:
		for p in players:
			var tag := "you" if int(p["id"]) == my_id else ""
			if bool(p["ready"]):
				tag = (tag + " ready").strip_edges()
			else:
				tag = (tag + " not ready").strip_edges()
			lines.append("CAR %d  %-12s  %s" % [int(p["car"]) + 1, str(p["name"]), tag])
		list_label.text = "\n".join(lines)
	if started:
		start_button.disabled = true
		ready_button.disabled = true
	else:
		start_button.disabled = false
		ready_button.disabled = false
