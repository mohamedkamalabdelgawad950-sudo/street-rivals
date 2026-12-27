# STREET RIVALS

3D racing game for Android, built with **Godot 4.8** (GDScript, Mobile renderer).
All art is generated in code at runtime: terrain, roads, buildings, cars, textures, audio.
No imported models, textures or audio files.

## What is in the build today

- `scenes/World.tscn` - open world free drive (main scene): 4x4 km continuous map with
  desert dunes, rock mountains, a city, a race circuit and a coast, connected by roads.
- `scenes/Main.tscn` - the closed-circuit race mode (3 laps, 3 AI cars, lap timing).
- `scripts/world.gd` - world generator (height function, road network, props).
- `scripts/world_main.gd` - free drive scene: car, chase camera, HUD, menus.
- `scripts/car.gd` - arcade car physics shared by both scenes.
- `scripts/track.gd`, `scripts/ai.gd`, `scripts/hud.gd` - race mode.

## Open it

1. Install Godot 4.8 (standard build, not .NET).
2. `git clone <repo> && cd street-rivals`
3. Open `project.godot` in the editor, press F5.

## Build an Android APK

Export templates for 4.8 must be installed (Editor > Manage Export Templates).

```
godot --headless --path . --import
godot --headless --path . --export-release "Android" build/street-rivals.apk
```

The Android export preset uses a release keystore. `export_presets.cfg` is **not** in git
(it contains the keystore password). Copy `export_presets.example.cfg` to
`export_presets.cfg` and fill in your own keystore path, alias and passwords.

## Folder layout

```
project.godot            engine config, autoloads, input map
scenes/                  World.tscn (open world), Main.tscn (race mode)
scripts/                 all GDScript
export_presets.example.cfg
icon.png, icon_*.png     app icon (generated)
```

## Status

Early prototype. Open world, arcade physics, race mode and touch controls work.
Multiplayer, garage, day/night and minimap are not implemented yet.
