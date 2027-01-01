extends Node
## Persistent settings + records (user://save.cfg).

const SAVE_PATH := "user://save.cfg"

var quality := "med"          # low | med | high
var best_lap := 0.0           # seconds, 0 = none
var races_won := 0
var races_done := 0
var selected_car := 0
var selected_map := 0        # 0 coast, 1 mountain
var car_name := "STREET RIVALS"
var version := "0.4"


func _ready() -> void:
	load_save()


func load_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	quality = cfg.get_value("video", "quality", quality)
	best_lap = cfg.get_value("records", "best_lap", best_lap)
	races_won = cfg.get_value("records", "races_won", races_won)
	races_done = cfg.get_value("records", "races_done", races_done)
	selected_car = cfg.get_value("garage", "selected_car", selected_car)
	selected_map = cfg.get_value("race", "map", selected_map)


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("video", "quality", quality)
	cfg.set_value("records", "best_lap", best_lap)
	cfg.set_value("records", "races_won", races_won)
	cfg.set_value("records", "races_done", races_done)
	cfg.set_value("garage", "selected_car", selected_car)
	cfg.set_value("race", "map", selected_map)
	cfg.save(SAVE_PATH)


func record_lap(t: float) -> bool:
	var is_best := best_lap <= 0.0 or t < best_lap
	if is_best:
		best_lap = t
		save()
	return is_best
