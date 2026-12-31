extends Control
## First-run loader: the APK ships without the texture/model pack. This screen
## downloads it once into user://, then loads it as a resource pack and starts
## the game. If the download fails it says so and offers a retry - no fake UI.

const ASSET_URL := "https://github.com/mohamedkamalabdelgawad950-sudo/street-rivals/releases/download/v0.4/assets.pck"
const PCK_PATH := "user://assets.pck"

var status: Label
var bar: ProgressBar
var retry: Button
var http: HTTPRequest
var busy := false


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.07, 0.05)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.custom_minimum_size = Vector2(520, 0)
	box.position = Vector2(0, 0)
	box.add_theme_constant_override("separation", 14)
	add_child(box)

	var title := Label.new()
	title.text = "STREET RIVALS"
	title.add_theme_font_size_override("font_size", 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	status = Label.new()
	status.text = "Checking the graphics pack ..."
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size = Vector2(520, 60)
	box.add_child(status)

	bar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(520, 22)
	bar.show_percentage = true
	box.add_child(bar)

	retry = Button.new()
	retry.text = "RETRY"
	retry.visible = false
	retry.custom_minimum_size = Vector2(200, 56)
	retry.pressed.connect(_start)
	box.add_child(retry)

	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	box.position = Vector2(size.x * 0.5 - 260.0, size.y * 0.5 - 120.0)

	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pck="):
			if _load_pack(a.substr(6)):
				_go()
				return
	_start()


func _start() -> void:
	if busy:
		return
	retry.visible = false
	# Web build: every texture and model is already inside the exported .pck,
	# so there is no separate pack to download or mount.
	if OS.has_feature("web"):
		_go()
		return
	if FileAccess.file_exists(PCK_PATH):
		if _load_pack(PCK_PATH):
			_go()
			return
	print("BOOT: pack missing at ", PCK_PATH, " - requesting ", ASSET_URL)
	status.text = "Downloading the graphics pack (about 11 MB, once) ..."
	bar.value = 0
	busy = true
	http = HTTPRequest.new()
	add_child(http)
	http.download_file = PCK_PATH
	http.request_completed.connect(_on_done)
	# the node has to be in the tree for one frame before it can open a request
	await get_tree().process_frame
	var err := http.request(ASSET_URL)
	print("BOOT: request err=", err)
	if err != OK:
		busy = false
		status.text = "Could not start the download (error %d)." % err
		retry.visible = true


func _process(_delta: float) -> void:
	if http and busy:
		var total := http.get_body_size()
		var got := http.get_downloaded_bytes()
		if total > 0:
			bar.value = clampf(float(got) / float(total) * 100.0, 0.0, 100.0)
			status.text = "Downloading the graphics pack: %.1f / %.1f MB" % [got / 1048576.0, total / 1048576.0]
		elif got > 0:
			status.text = "Downloading the graphics pack: %.1f MB" % (got / 1048576.0)


func _on_done(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	busy = false
	var sz := 0
	if FileAccess.file_exists(PCK_PATH):
		var f := FileAccess.open(PCK_PATH, FileAccess.READ)
		if f:
			sz = f.get_length()
			f.close()
	print("BOOT: done result=", result, " http=", code, " saved_bytes=", sz)
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		status.text = "Download failed (result %d, HTTP %d). Check the connection and retry." % [result, code]
		retry.visible = true
		return
	bar.value = 100
	if _load_pack(PCK_PATH):
		_go()
	else:
		status.text = "The pack downloaded but could not be loaded. Retry to fetch it again."
		retry.visible = true


func _load_pack(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	return ProjectSettings.load_resource_pack(path, false)


func _go() -> void:
	status.text = "Starting ..."
	# let the resource filesystem settle on the newly mounted pack before the
	# world builds its materials
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://scenes/Main.tscn")
