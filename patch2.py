import re
p = 'scripts/car.gd'
s = open(p).read()
s = s.replace("\tposition = Vector3(pos.x, 0.0, pos.z)", "\tposition = Vector3(pos.x, pos.y, pos.z)")
open(p, 'w').write(s)

p = 'scripts/world_main.gd'
s = open(p).read()
s = s.replace("\tif test_mode:\n\t\tai = AIDriver.new(null, 0.95, 0.0)\n", "")
s = s.replace("var road_t := 0.05\nvar ai: AIDriver", "var road_t := 0.05")
open(p, 'w').write(s)

p = 'project.godot'
s = open(p).read()
s = s.replace('run/main_scene="res://scenes/Main.tscn"', 'run/main_scene="res://scenes/World.tscn"')
open(p, 'w').write(s)

open('scenes/World.tscn', 'w').write("""[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://scripts/world_main.gd" id="1_world"]

[node name="World" type="Node3D"]
script = ExtResource("1_world")
""")
print("patched")
