extends Node3D
## Isolated HUD check: the real HUD, fed the same values main.gd feeds it, so
## the speed unit, the rpm strip, the drift score and the minimap can be looked
## at without the full world (which the software renderer cannot draw here).

func _ready() -> void:
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0, 0)
	add_child(cam)
	cam.current = true
	var bg := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2)
	bg.mesh = pm
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.13, 0.14, 0.17)
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bg.material_override = bm
	bg.position = Vector3(0, 0, -2)
	add_child(bg)

	var track := Track.new(1000, "coast")
	var hud := HUD.new()
	add_child(hud)
	hud.setup_map(track)
	hud.visible = true
	hud.speed_label.text = "142"
	hud.gear_label.text = "4"
	hud.lap_label.text = "LAP 2/3"
	hud.time_label.text = "1:12.408"
	hud.best_label.text = "BEST 0:59.241"
	hud.pos_label.text = "POS 2/4"
	hud.show_rpm(0.72)
	hud.show_drift(1240.0, true, 2.4)
	hud.show_nitro(0.55, false)
	hud.player_dot = track.pts[300]
	hud.cars_dots = [track.pts[120], track.pts[600], track.pts[880]]
	hud.minimap.queue_redraw()
