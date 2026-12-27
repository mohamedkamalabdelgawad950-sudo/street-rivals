# STREET RIVALS

3D racing game for Android, built with **Godot 4.8** (GDScript, Mobile renderer).
Terrain, roads, buildings, cars, procedural textures and audio are generated in code at runtime.
The only imported art is a small set of CC0 assets (4 PBR texture sets at 512 px, one sky
panorama, two rock models) which ship in a separate `assets.pck` — see `LICENSE-ASSETS` and
`docs/PROJECT-MAP.md`.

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
godot --headless --path . --export-pack   "Assets"  build/assets.pck
```

The APK carries the engine, the scripts and the code-generated content; `assets.pck` carries
the imported art. The game downloads the pack on first run (see `scripts/boot.gd`).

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

## Distribution (why the APK is on Google Drive)

The release APK is ~26.2 MB and the engine alone fills Cloudflare's 25 MiB per-file upload
cap, so builds are distributed as a **Google Drive link** (folder "STREET RIVALS builds").
The graphics pack (`assets.pck`, ~12.8 MB) is served from a Worker at
`https://street-rivals-assets.<subdomain>.workers.dev/assets.pck`; the game downloads it
once on first run into `user://assets.pck` and mounts it with `load_resource_pack`.

To build both artifacts:
```
godot --headless --path . --export-release "Android" build/street-rivals.apk
godot --headless --path . --export-pack   "Assets"  build/assets.pck
```
