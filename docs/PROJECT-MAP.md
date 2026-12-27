# Project map

Snapshot of what exists in the repo, what each file does, and what ships where.
Last updated: 2026-12-28 (v0.4).

## Scenes

| scene | script | what it is |
|---|---|---|
| `scenes/Boot.tscn` (main scene) | `scripts/boot.gd` | first-run loader: downloads the graphics pack into `user://assets.pck`, mounts it, then opens the world |
| `scenes/World.tscn` | `scripts/world_main.gd` | open-world free drive: car, chase camera, HUD, menu, tyre tracks, dust |
| `scenes/Main.tscn` | `scripts/main.gd` | closed-circuit race: 3 laps, 3 AI cars, lap timing, fixed 120 Hz step |

## Scripts

| file | lines | class | responsibility |
|---|---|---|---|
| `scripts/world.gd` | 1072 | `World` | procedural 4x4 km map: analytic height field, road network, city, coast, props, CC0 model placement, PBR materials |
| `scripts/main.gd` | 952 | - | race scene: grid, AI cars, lap/place logic, fixed-step loop, snapshot replay test harness |
| `scripts/world_main.gd` | 772 | - | free-drive scene: input, autopilot (test), camera modes, HUD wiring, tyre-track pool, dust |
| `scripts/car.gd` | 260 | `Car` | arcade physics shared by both scenes; `snapshot()` / `apply_snapshot()` |
| `scripts/track.gd` | 217 | `Track` | circuit geometry and lap timing |
| `scripts/hud.gd` | 136 | `HUD` | speed, gear, lap, place, minimap |
| `scripts/audio.gd` | 76 | - | procedural engine synth + UI beeps (no audio files) |
| `scripts/ai.gd` | 61 | `AIDriver` | racing line follower |
| `scripts/game_state.gd` | 45 | - | settings + records in `user://save.cfg` |
| `scripts/textures.gd` | 61 | `GameTextures` | procedural textures generated at runtime |
| `scripts/assets.gd` | 36 | `Assets` | loads the CC0 PBR texture sets from `res://textures` (works from a mounted pack) |
| `scripts/boot.gd` | 135 | - | pack download / mount / retry UI |

## Assets (all CC0, see `LICENSE-ASSETS`)

| path | content | ships in |
|---|---|---|
| `textures/` | 4 PBR sets at 512 px (aerial sand, aerial rocks, clean asphalt, concrete) + sky panorama JPG | `assets.pck` |
| `models/namaqualand_rocks_01/` | hero rock, 85,716 tris, LODs generated on import | `assets.pck` |
| `models/moon_rock_04/` | boulder, 7,636 tris | `assets.pck` |
| `icon*.png` | app icon layers | APK |

Everything else (terrain, roads, buildings, cars, audio) is generated in code.

## Artifacts (v0.4, 2026-12-28)

| artifact | size (bytes) | sha256 |
|---|---|---|
| `build/street-rivals.apk` | 26,176,539 | `7a49e6b31332339bc5da4a52dcbf3e1105beee1d275abab8e902d4b2badaa6dc` |
| `build/assets.pck` | 12,782,968 | `4e90e87e1b46e1c3dfd4649cd757d17b4a48b175882ba6e4046f7c8ddc375489` |

Distribution: APK on Google Drive (folder "STREET RIVALS builds", anyone with the link),
graphics pack on Cloudflare Workers. See the README section for why.

## Test harness

| command | what it proves |
|---|---|
| `godot --headless --path . scenes/Main.tscn -- --test` | 3-lap race: AI moves, lap times, finish place |
| `godot --headless --path . scenes/Main.tscn -- --test-snapshot` | snapshot replay determinism (exact, drop-a-field, 20 Hz stream) |
| `godot --headless --path . -- --test` | free drive: distance, top speed, regions visited, world build stats |
| `xvfb-run … -- --tracksync=900` | physics-only pre-pass then one static frame: tyre-track render |
| `xvfb-run … -- --shot` / `--cam=x,y,z,lx,ly,lz` | still frames of the world |

None of these run on Android: frame rate on a device is still unmeasured.
