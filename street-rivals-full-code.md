# STREET RIVALS — full source, single file

Generated from git commit 572d35e (branch main).

Every text file of the project appears below under its own `## path` heading, in a fenced block.
Binary assets are listed by name and size only; the real files are in the repository and in the v0.4 release assets.

## .gitignore

````
# Godot 4 editor cache and imported assets
.godot/
*.translation
export_presets.cfg

# build output
build/
*.apk
*.aab
*.keystore
*.jks

# OS noise
.DS_Store
Thumbs.db
````

## LICENSE-ASSETS

````
# Third-party assets used by STREET RIVALS

All textures and the sky panorama are CC0 (public domain) from Poly Haven.
Downloaded 2026-12-27 at 1K resolution (textures: JPG with diffuse / normal-GL / ARM maps;
sky: 1K HDR, resized to 1024x512 JPG for the panorama sky).

| file | asset | maps | source | license | author |
|---|---|---|---|---|---|
| textures/aerial_sand_*.jpg | Aerial Sand | diffuse, normal (GL), ARM | https://polyhaven.com/a/aerial_sand | CC0 | Poly Haven |
| textures/aerial_rocks_02_*.jpg | Aerial Rocks 02 | diffuse, normal (GL), ARM | https://polyhaven.com/a/aerial_rocks_02 | CC0 | Poly Haven |
| textures/clean_asphalt_*.jpg | Clean Asphalt | diffuse, normal (GL), ARM | https://polyhaven.com/a/clean_asphalt | CC0 | Poly Haven |
| textures/concrete_floor_02_*.jpg | Concrete Floor 02 | diffuse, normal (GL), ARM | https://polyhaven.com/a/concrete_floor_02 | CC0 | Poly Haven |
| textures/sky_sky.jpg (from sky_1k.hdr) | Kloofendal 48d Partly Cloudy Pure Sky | HDRI panorama | https://polyhaven.com/a/kloofendal_48d_partly_cloudy_puresky | CC0 | Poly Haven |


## 3D models (glTF, Poly Haven, CC0)

| file | asset | tris | source | license | author |
|---|---|---|---|---|---|
| models/namaqualand_rocks_01.gltf (+ .bin, tex/) | Namaqualand Rocks 01 | 85,716 | https://polyhaven.com/a/namaqualand_rocks_01 | CC0 | Poly Haven |
| models/moon_rock_04.gltf (+ .bin, tex/) | Moon Rock 04 | 7,636 | https://polyhaven.com/a/moon_rock_04 | CC0 | Poly Haven |
| models/grass_medium_01.gltf (+ .bin, tex/) | Grass Medium 01 | 24,730 | https://polyhaven.com/a/grass_medium_01 | CC0 | Poly Haven |
| models/dead_tree_trunk.gltf (+ .bin, tex/) | Dead Tree Trunk | 101,802 | https://polyhaven.com/a/dead_tree_trunk | CC0 | Poly Haven |

Models downloaded from the Poly Haven files API (https://api.polyhaven.com/files/<asset>) on 2026-12-27,
1K texture variants, downscaled to 512 px to keep the APK small. Godot's importer generates LODs
(generate_lods=true, mesh LOD thresholds 0.35/0.15) for each imported mesh.
All four are CC0, so redistribution in a built APK is permitted.

CC0 means no attribution is required; recorded here for traceability.
Everything else (geometry, car, UI, audio, terrain) is generated in code by this project.
````

## README.md

````markdown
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
````

## TODO.md

````markdown
# TODO

## Graphics — next phase (after the current APK)
- [ ] Scatter `grass_medium_01` and `dead_tree_trunk` (both already licensed CC0, removed from this
      build only to save APK size) along the desert edge and near oases, with a distance cut-off.
- [ ] Small rock scatter (density map, no shadows beyond ~60 m) for ground detail.
- [ ] Re-check the APK size before re-adding: the engine alone is already ~25 MiB, so anything
      added has to be paid for by trimming textures.

## Tyre tracks
- [x] Pooled 220-quad trail behind the rear wheels, stamped every 0.40 m above 4 km/h, fades in 18 s.
- [ ] Make the trail follow the road surface instead of terrain height (gaps appear where the road
      ribbon sits more than 0.24 m above the terrain grid).
````

## docs/INTEGRATION-NOTES.md

````markdown
# Integration notes — networking work (محمد كمال) and this side

Written so a diff can be applied and reviewed without re-deriving the split.

## Who owns which files

| area | files | owner |
|---|---|---|
| networking | `net/` (to be added), wiring in `scripts/main.gd` | محمد كمال |
| car physics | `scripts/car.gd` | محمد كمال (shared, changes reviewed here) |
| world / track / AI / HUD / graphics | `scripts/world.gd`, `scripts/track.gd`, `scripts/ai.gd`, `scripts/hud.gd`, `scripts/world_main.gd` | this side |
| build, export, distribution | `export_presets*.cfg`, `scenes/Boot.tscn`, `scripts/boot.gd`, `docs/` | this side |

## The car state contract

`Car` already exposes the state a netcode layer needs, and it was verified by the
snapshot replay test:

```gdscript
func snapshot() -> Dictionary   # x, z, yaw, v_long, v_lat, yaw_rate, steer_angle
func apply_snapshot(s) -> void
```

- `pos.y` is not simulated (terrain height is applied after the step), so it is not in
  the snapshot. Wheel spin, roll and pitch are cosmetic and stay local.
- Verified numbers from `--test-snapshot`: exact replay `max_error = 0.000000000 m`;
  dropping `steer_angle` breaks it by 16.79 m; a 20 Hz snapshot stream reproduces the run
  within 0.0197 m; per-snapshot displacement 0.32 m at racing speed.

## Fixed step

Both scenes step physics at 120 Hz (`FIXED = 1.0/120.0` in `main.gd`, accumulator in
`world_main.gd::_physics_process`). A network layer should send state on the 20 Hz
boundary (every 6th step) — that is the interval the replay test measured.

## Rules this side follows when applying a diff

1. `git apply --check` first; apply only if it is clean, then re-run `--import`.
2. Run `--test` and `--test-snapshot` after applying and report the numbers
   (AI movement at 10 s, lap times, finish place, snapshot errors).
3. If the diff changes the car physics, say so plainly: lap times and fingerprints
   change, and old numbers are not comparable.
4. Nothing in the APK is rebuilt until the previous build has been installed and
   reported on by مودي.

## Open items for the networking pass

- Where the local player's authoritative state lives (host vs. each peer).
- Whether AI cars are simulated on the host only or on every peer.
- How a late joiner gets the world seed and race state (the world is deterministic from
  its seed, so the seed plus the step index should be enough).
- LAN discovery: the manifest already carries `INTERNET`, `ACCESS_NETWORK_STATE`,
  `ACCESS_WIFI_STATE` and `CHANGE_WIFI_MULTICAST_STATE`, so UDP broadcast is possible.
````

## docs/PROJECT-MAP.md

````markdown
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
````

## export_presets.example.cfg

````ini
[preset.0]

name="Android"
platform="Android"
runnable=true
advanced_options=false
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter=""
exclude_filter=""
export_path="build/street-rivals.apk"
patches=PackedStringArray()
encryption_include_filters=""
encryption_exclude_filters=""
seed=0
encrypt_pck=false
encrypt_directory=false
script_export_mode=2

[preset.0.options]

custom_template/debug=""
custom_template/release=""
gradle_build/use_gradle_build=false
gradle_build/gradle_build_directory=""
gradle_build/android_source_template=""
gradle_build/compress_native_libraries=false
gradle_build/export_format=0
gradle_build/min_sdk=""
gradle_build/target_sdk=""
architectures/armeabi-v7a=false
architectures/arm64-v8a=true
architectures/x86=false
architectures/x86_64=false
version/code=3
version/name="0.3"
package/unique_name="com.instinct.streetrivals"
package/name="STREET RIVALS"
package/signed=true
permissions/internet=true
permissions/access_network_state=true
permissions/access_wifi_state=true
permissions/custom_permissions=PackedStringArray("android.permission.CHANGE_WIFI_MULTICAST_STATE")
graphics/opengl_debug=false
xr_features/xr_mode=0
screen/immersive_mode=true
user_data_backup/allow=false
command_line/extra_args=""
keystore/debug=""
keystore/debug_user=""
keystore/debug_password=""
keystore/release="path/to/your/release.keystore"
keystore/release_user=CHANGE_ME
keystore/release_password=CHANGE_ME
````

## icon.png

_binary file, 30,894 bytes — not included here_

## icon.png.import

````ini
[remap]

importer="texture"
type="CompressedTexture2D"
uid="uid://np22vntwgkjs"
path="res://.godot/imported/icon.png-487276ed1e3a0c39cad0279d744ee560.ctex"
metadata={
"vram_texture": false
}

[deps]

source_file="res://icon.png"
dest_files=["res://.godot/imported/icon.png-487276ed1e3a0c39cad0279d744ee560.ctex"]

[params]

compress/mode=0
compress/high_quality=false
compress/high_quality_mode=0
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
mipmaps/preserve_alpha_test_coverage=false
mipmaps/alpha_test_threshold=0.5
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
````

## icon_192.png

_binary file, 15,130 bytes — not included here_

## icon_192.png.import

````ini
[remap]

importer="texture"
type="CompressedTexture2D"
uid="uid://r68a27g2tuey"
path="res://.godot/imported/icon_192.png-3529c9a11ab7a45709d304ee34cb3e69.ctex"
metadata={
"vram_texture": false
}

[deps]

source_file="res://icon_192.png"
dest_files=["res://.godot/imported/icon_192.png-3529c9a11ab7a45709d304ee34cb3e69.ctex"]

[params]

compress/mode=0
compress/high_quality=false
compress/high_quality_mode=0
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
mipmaps/preserve_alpha_test_coverage=false
mipmaps/alpha_test_threshold=0.5
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
````

## icon_bg_432.png

_binary file, 1,712 bytes — not included here_

## icon_bg_432.png.import

````ini
[remap]

importer="texture"
type="CompressedTexture2D"
uid="uid://80f7hihkpu8w"
path="res://.godot/imported/icon_bg_432.png-b39b6c12b6ba5f3116a9d0f6c9c783c9.ctex"
metadata={
"vram_texture": false
}

[deps]

source_file="res://icon_bg_432.png"
dest_files=["res://.godot/imported/icon_bg_432.png-b39b6c12b6ba5f3116a9d0f6c9c783c9.ctex"]

[params]

compress/mode=0
compress/high_quality=false
compress/high_quality_mode=0
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
mipmaps/preserve_alpha_test_coverage=false
mipmaps/alpha_test_threshold=0.5
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
````

## icon_fg_432.png

_binary file, 15,535 bytes — not included here_

## icon_fg_432.png.import

````ini
[remap]

importer="texture"
type="CompressedTexture2D"
uid="uid://ugy32j3jbw5r"
path="res://.godot/imported/icon_fg_432.png-5b0c3eaf725190bfa4d83022b1f644f5.ctex"
metadata={
"vram_texture": false
}

[deps]

source_file="res://icon_fg_432.png"
dest_files=["res://.godot/imported/icon_fg_432.png-5b0c3eaf725190bfa4d83022b1f644f5.ctex"]

[params]

compress/mode=0
compress/high_quality=false
compress/high_quality_mode=0
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
mipmaps/preserve_alpha_test_coverage=false
mipmaps/alpha_test_threshold=0.5
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
````

## icon_raw.png

_binary file, 27,037 bytes — not included here_

## icon_raw.png.import

````ini
[remap]

importer="texture"
type="CompressedTexture2D"
uid="uid://bfn85bww84beu"
path="res://.godot/imported/icon_raw.png-1022c2146c94b6e3411ddd9a56e9218b.ctex"
metadata={
"vram_texture": false
}

[deps]

source_file="res://icon_raw.png"
dest_files=["res://.godot/imported/icon_raw.png-1022c2146c94b6e3411ddd9a56e9218b.ctex"]

[params]

compress/mode=0
compress/high_quality=false
compress/high_quality_mode=0
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
mipmaps/preserve_alpha_test_coverage=false
mipmaps/alpha_test_threshold=0.5
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
````

## models/moon_rock_04/moon_rock_04.bin

_binary file, 175,960 bytes — not included here_

## models/moon_rock_04/moon_rock_04_1k.gltf

````
{
  "asset": {
    "generator": "Khronos glTF Blender I/O v4.4.55",
    "version": "2.0"
  },
  "scene": 0,
  "scenes": [
    {
      "name": "Scene",
      "nodes": [
        0
      ]
    }
  ],
  "nodes": [
    {
      "mesh": 0,
      "name": "moon_rock_04_LOD0"
    }
  ],
  "materials": [
    {
      "doubleSided": true,
      "name": "moon_rock_04",
      "normalTexture": {
        "index": 0
      },
      "pbrMetallicRoughness": {
        "baseColorTexture": {
          "index": 1
        },
        "metallicFactor": 0,
        "metallicRoughnessTexture": {
          "index": 2
        }
      }
    }
  ],
  "meshes": [
    {
      "name": "realCap_Model_2",
      "primitives": [
        {
          "attributes": {
            "POSITION": 0,
            "NORMAL": 1,
            "TEXCOORD_0": 2
          },
          "indices": 3,
          "material": 0
        }
      ]
    }
  ],
  "textures": [
    {
      "sampler": 0,
      "source": 0
    },
    {
      "sampler": 0,
      "source": 1
    },
    {
      "sampler": 0,
      "source": 2
    }
  ],
  "images": [
    {
      "mimeType": "image/jpeg",
      "name": "moon_rock_04_nor_gl",
      "uri": "textures/moon_rock_04_nor_gl_1k.jpg"
    },
    {
      "mimeType": "image/jpeg",
      "name": "moon_rock_04_diff",
      "uri": "textures/moon_rock_04_diff_1k.jpg"
    },
    {
      "mimeType": "image/jpeg",
      "name": "moon_rock_04_rough",
      "uri": "textures/moon_rock_04_arm_1k.jpg"
    }
  ],
  "accessors": [
    {
      "bufferView": 0,
      "componentType": 5126,
      "count": 4067,
      "max": [
        0.06768252700567245,
        0.04974259063601494,
        0.0867583155632019
      ],
      "min": [
        -0.05209441855549812,
        -0.004078187979757786,
        -0.08701632171869278
      ],
      "type": "VEC3"
    },
    {
      "bufferView": 1,
      "componentType": 5126,
      "count": 4067,
      "type": "VEC3"
    },
    {
      "bufferView": 2,
      "componentType": 5126,
      "count": 4067,
      "type": "VEC2"
    },
    {
      "bufferView": 3,
      "componentType": 5123,
      "count": 22908,
      "type": "SCALAR"
    }
  ],
  "bufferViews": [
    {
      "buffer": 0,
      "byteLength": 48804,
      "byteOffset": 0,
      "target": 34962
    },
    {
      "buffer": 0,
      "byteLength": 48804,
      "byteOffset": 48804,
      "target": 34962
    },
    {
      "buffer": 0,
      "byteLength": 32536,
      "byteOffset": 97608,
      "target": 34962
    },
    {
      "buffer": 0,
      "byteLength": 45816,
      "byteOffset": 130144,
      "target": 34963
    }
  ],
  "samplers": [
    {
      "magFilter": 9729,
      "minFilter": 9987
    }
  ],
  "buffers": [
    {
      "byteLength": 175960,
      "uri": "moon_rock_04.bin"
    }
  ]
}
````

## models/moon_rock_04/moon_rock_04_1k.gltf.import

````ini
[remap]

importer="scene"
importer_version=1
type="PackedScene"
uid="uid://bxjtk0nksrers"
path="res://.godot/imported/moon_rock_04_1k.gltf-754c5f36d6235a29bf61f8ba82a1f518.scn"

[deps]

source_file="res://models/moon_rock_04/moon_rock_04_1k.gltf"
dest_files=["res://.godot/imported/moon_rock_04_1k.gltf-754c5f36d6235a29bf61f8ba82a1f518.scn"]

[params]

nodes/root_type=""
nodes/root_name=""
nodes/root_script=null
mesh_library/use_node_names_as_mesh_names=false
mesh_library/create_categories_from_hierarchy=false
array_mesh/deduplicate_surfaces=true
nodes/apply_root_scale=true
nodes/root_scale=1.0
nodes/import_as_skeleton_bones=false
nodes/use_name_suffixes=true
nodes/use_node_type_suffixes=true
meshes/ensure_tangents=true
meshes/generate_lods=true
meshes/create_shadow_meshes=true
meshes/light_baking=1
meshes/lightmap_texel_size=0.2
meshes/force_disable_compression=false
skins/use_named_skins=true
animation/import=true
animation/fps=30
animation/trimming=false
animation/remove_immutable_tracks=true
animation/import_rest_as_RESET=false
import_script/path=""
materials/extract=0
materials/extract_format=0
materials/extract_path=""
_subresources={}
gltf/naming_version=2
gltf/embedded_image_handling=1
gltf/texture_map_mode=1
````

## models/moon_rock_04/textures/moon_rock_04_arm_1k.jpg

_binary asset, 17,544 bytes (0.02 MB) — not included here_

## models/moon_rock_04/textures/moon_rock_04_arm_1k.jpg.import

````ini
[remap]

importer="texture"
type="CompressedTexture2D"
uid="uid://b05dh634echcy"
path="res://.godot/imported/moon_rock_04_arm_1k.jpg-8dd9ca53f5cb6a6a68fb10fa24af1625.ctex"
metadata={
"vram_texture": false
}

[deps]

source_file="res://models/moon_rock_04/textures/moon_rock_04_arm_1k.jpg"
dest_files=["res://.godot/imported/moon_rock_04_arm_1k.jpg-8dd9ca53f5cb6a6a68fb10fa24af1625.ctex"]

[params]

compress/mode=0
compress/high_quality=false
compress/high_quality_mode=0
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
mipmaps/preserve_alpha_test_coverage=false
mipmaps/alpha_test_threshold=0.5
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
````

## models/moon_rock_04/textures/moon_rock_04_diff_1k.jpg

_binary asset, 17,668 bytes (0.02 MB) — not included here_

## models/moon_rock_04/textures/moon_rock_04_diff_1k.jpg.import

````ini
[remap]

importer="texture"
type="CompressedTexture2D"
uid="uid://dfljqehivl80g"
path="res://.godot/imported/moon_rock_04_diff_1k.jpg-c3296cb5c21c4f09d39958cf3343e072.ctex"
metadata={
"vram_texture": false
}

[deps]

source_file="res://models/moon_rock_04/textures/moon_rock_04_diff_1k.jpg"
dest_files=["res://.godot/imported/moon_rock_04_diff_1k.jpg-c3296cb5c21c4f09d39958cf3343e072.ctex"]

[params]

compress/mode=0
compress/high_quality=false
compress/high_quality_mode=0
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
mipmaps/preserve_alpha_test_coverage=false
mipmaps/alpha_test_threshold=0.5
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
````

## models/moon_rock_04/textures/moon_rock_04_nor_gl_1k.jpg

_binary asset, 42,813 bytes (0.04 MB) — not included here_

## models/moon_rock_04/textures/moon_rock_04_nor_gl_1k.jpg.import

````ini
[remap]

importer="texture"
type="CompressedTexture2D"
uid="uid://by5c0nqtcnph7"
path="res://.godot/imported/moon_rock_04_nor_gl_1k.jpg-860fc09b7abfa81ebe5198bb99833e8d.ctex"
metadata={
"vram_texture": false
}

[deps]

source_file="res://models/moon_rock_04/textures/moon_rock_04_nor_gl_1k.jpg"
dest_files=["res://.godot/imported/moon_rock_04_nor_gl_1k.jpg-860fc09b7abfa81ebe5198bb99833e8d.ctex"]

[params]

compress/mode=0
compress/high_quality=false
compress/high_quality_mode=0
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
mipmaps/preserve_alpha_test_coverage=false
mipmaps/alpha_test_threshold=0.5
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
````

## models/namaqualand_rocks_01/namaqualand_rocks_01.bin

_binary file, 1,952,600 bytes — not included here_

## models/namaqualand_rocks_01/namaqualand_rocks_01_1k.gltf

````
{
  "asset": {
    "generator": "Khronos glTF Blender I/O v4.2.57",
    "version": "2.0"
  },
  "scene": 0,
  "scenes": [
    {
      "name": "Scene",
      "nodes": [
        0,
        1,
        2,
        3
      ]
    }
  ],
  "nodes": [
    {
      "mesh": 0,
      "name": "namaqualand_rocks_02_a",
      "translation": [
        -1.2395724058151245,
        0,
        0
      ]
    },
    {
      "mesh": 1,
      "name": "namaqualand_rocks_02_b",
      "translation": [
        -0.8101965188980103,
        0,
        0
      ]
    },
    {
      "mesh": 2,
      "name": "namaqualand_rocks_02_c",
      "translation": [
        -0.40107887983322144,
        0,
        0
      ]
    },
    {
      "mesh": 3,
      "name": "namaqualand_rocks_02_d"
    }
  ],
  "materials": [
    {
      "doubleSided": true,
      "name": "namaqualand_rocks_02",
      "normalTexture": {
        "index": 0
      },
      "pbrMetallicRoughness": {
        "baseColorTexture": {
          "index": 1
        },
        "metallicFactor": 0,
        "metallicRoughnessTexture": {
          "index": 2
        }
      }
    }
  ],
  "meshes": [
    {
      "name": "realCap_Model_2.006",
      "primitives": [
        {
          "attributes": {
            "POSITION": 0,
            "NORMAL": 1,
            "TEXCOORD_0": 2
          },
          "indices": 3,
          "material": 0
        }
      ]
    },
    {
      "name": "realCap_Model_2.009",
      "primitives": [
        {
          "attributes": {
            "POSITION": 4,
            "NORMAL": 5,
            "TEXCOORD_0": 6
          },
          "indices": 7,
          "material": 0
        }
      ]
    },
    {
      "name": "realCap_Model_2.014",
      "primitives": [
        {
          "attributes": {
            "POSITION": 8,
            "NORMAL": 9,
            "TEXCOORD_0": 10
          },
          "indices": 11,
          "material": 0
        }
      ]
    },
    {
      "name": "realCap_Model_2.002",
      "primitives": [
        {
          "attributes": {
            "POSITION": 12,
            "NORMAL": 13,
            "TEXCOORD_0": 14
          },
          "indices": 15,
          "material": 0
        }
      ]
    }
  ],
  "textures": [
    {
      "sampler": 0,
      "source": 0
    },
    {
      "sampler": 0,
      "source": 1
    },
    {
      "sampler": 0,
      "source": 2
    }
  ],
  "images": [
    {
      "mimeType": "image/jpeg",
      "name": "namaqualand_rocks_02_nor_gl",
      "uri": "textures/namaqualand_rocks_01_nor_gl_1k.jpg"
    },
    {
      "mimeType": "image/jpeg",
      "name": "namaqualand_rocks_02_diff",
      "uri": "textures/namaqualand_rocks_01_diff_1k.jpg"
    },
    {
      "mimeType": "image/jpeg",
      "name": "namaqualand_rocks_02_rough",
      "uri": "textures/namaqualand_rocks_01_arm_1k.jpg"
    }
  ],
  "accessors": [
    {
      "bufferView": 0,
      "componentType": 5126,
      "count": 7260,
      "max": [
        0.11458295583724976,
        0.15129396319389343,
        0.10848097503185272
      ],
      "min": [
        -0.11228109896183014,
        -0.0011913850903511047,
        -0.10847878456115723
      ],
      "type": "VEC3"
    },
    {
      "bufferView": 1,
      "componentType": 5126,
      "count": 7260,
      "type": "VEC3"
    },
    {
      "bufferView": 2,
      "componentType": 5126,
      "count": 7260,
      "type": "VEC2"
    },
    {
      "bufferView": 3,
      "componentType": 5123,
      "count": 40746,
      "type": "SCALAR"
    },
    {
      "bufferView": 4,
      "componentType": 5126,
      "count": 12996,
      "max": [
        0.10107555985450745,
        0.08294308930635452,
        0.08439360558986664
      ],
      "min": [
        -0.11864727735519409,
        0.00003833766095340252,
        -0.07890995591878891
      ],
      "type": "VEC3"
    },
    {
      "bufferView": 5,
      "componentType": 5126,
      "count": 12996,
      "type": "VEC3"
    },
    {
      "bufferView": 6,
      "componentType": 5126,
      "count": 12996,
      "type": "VEC2"
    },
    {
      "bufferView": 7,
      "componentType": 5123,
      "count": 74376,
      "type": "SCALAR"
    },
    {
      "bufferView": 8,
      "componentType": 5126,
      "count": 11794,
      "max": [
        0.10676795244216919,
        0.08652986586093903,
        0.08384346216917038
      ],
      "min": [
        -0.10817897319793701,
        0.0012882249429821968,
        -0.08370362222194672
      ],
      "type": "VEC3"
    },
    {
      "bufferView": 9,
      "componentType": 5126,
      "count": 11794,
      "type": "VEC3"
    },
    {
      "bufferView": 10,
      "componentType": 5126,
      "count": 11794,
      "type": "VEC2"
    },
    {
      "bufferView": 11,
      "componentType": 5123,
      "count": 67296,
      "type": "SCALAR"
    },
    {
      "bufferView": 12,
      "componentType": 5126,
      "count": 12897,
      "max": [
        0.09638237953186035,
        0.12481027096509933,
        0.08423154056072235
      ],
      "min": [
        -0.1031341552734375,
        0.0007833046838641167,
        -0.07309942692518234
      ],
      "type": "VEC3"
    },
    {
      "bufferView": 13,
      "componentType": 5126,
      "count": 12897,
      "type": "VEC3"
    },
    {
      "bufferView": 14,
      "componentType": 5126,
      "count": 12897,
      "type": "VEC2"
    },
    {
      "bufferView": 15,
      "componentType": 5123,
      "count": 74730,
      "type": "SCALAR"
    }
  ],
  "bufferViews": [
    {
      "buffer": 0,
      "byteLength": 87120,
      "byteOffset": 0,
      "target": 34962
    },
    {
      "buffer": 0,
      "byteLength": 87120,
      "byteOffset": 87120,
      "target": 34962
    },
    {
      "buffer": 0,
      "byteLength": 58080,
      "byteOffset": 174240,
      "target": 34962
    },
    {
      "buffer": 0,
      "byteLength": 81492,
      "byteOffset": 232320,
      "target": 34963
    },
    {
      "buffer": 0,
      "byteLength": 155952,
      "byteOffset": 313812,
      "target": 34962
    },
    {
      "buffer": 0,
      "byteLength": 155952,
      "byteOffset": 469764,
      "target": 34962
    },
    {
      "buffer": 0,
      "byteLength": 103968,
      "byteOffset": 625716,
      "target": 34962
    },
    {
      "buffer": 0,
      "byteLength": 148752,
      "byteOffset": 729684,
      "target": 34963
    },
    {
      "buffer": 0,
      "byteLength": 141528,
      "byteOffset": 878436,
      "target": 34962
    },
    {
      "buffer": 0,
      "byteLength": 141528,
      "byteOffset": 1019964,
      "target": 34962
    },
    {
      "buffer": 0,
      "byteLength": 94352,
      "byteOffset": 1161492,
      "target": 34962
    },
    {
      "buffer": 0,
      "byteLength": 134592,
      "byteOffset": 1255844,
      "target": 34963
    },
    {
      "buffer": 0,
      "byteLength": 154764,
      "byteOffset": 1390436,
      "target": 34962
    },
    {
      "buffer": 0,
      "byteLength": 154764,
      "byteOffset": 1545200,
      "target": 34962
    },
    {
      "buffer": 0,
      "byteLength": 103176,
      "byteOffset": 1699964,
      "target": 34962
    },
    {
      "buffer": 0,
      "byteLength": 149460,
      "byteOffset": 1803140,
      "target": 34963
    }
  ],
  "samplers": [
    {
      "magFilter": 9729,
      "minFilter": 9987
    }
  ],
  "buffers": [
    {
      "byteLength": 1952600,
      "uri": "namaqualand_rocks_01.bin"
    }
  ]
}
````

## models/namaqualand_rocks_01/namaqualand_rocks_01_1k.gltf.import

````ini
[remap]

importer="scene"
importer_version=1
type="PackedScene"
uid="uid://de8pn80lpfa7o"
path="res://.godot/imported/namaqualand_rocks_01_1k.gltf-7f4197c84ceafa7d3a605c5c502664b1.scn"

[deps]

source_file="res://models/namaqualand_rocks_01/namaqualand_rocks_01_1k.gltf"
dest_files=["res://.godot/imported/namaqualand_rocks_01_1k.gltf-7f4197c84ceafa7d3a605c5c502664b1.scn"]

[params]

nodes/root_type=""
nodes/root_name=""
nodes/root_script=null
mesh_library/use_node_names_as_mesh_names=false
mesh_library/create_categories_from_hierarchy=false
array_mesh/deduplicate_surfaces=true
nodes/apply_root_scale=true
nodes/root_scale=1.0
nodes/import_as_skeleton_bones=false
nodes/use_name_suffixes=true
nodes/use_node_type_suffixes=true
meshes/ensure_tangents=true
meshes/generate_lods=true
meshes/create_shadow_meshes=true
meshes/light_baking=1
meshes/lightmap_texel_size=0.2
meshes/force_disable_compression=false
skins/use_named_skins=true
animation/import=true
animation/fps=30
animation/trimming=false
animation/remove_immutable_tracks=true
animation/import_rest_as_RESET=false
import_script/path=""
materials/extract=0
materials/extract_format=0
materials/extract_path=""
_subresources={}
gltf/naming_version=2
gltf/embedded_image_handling=1
gltf/texture_map_mode=1
````

## models/namaqualand_rocks_01/textures/namaqualand_rocks_01_arm_1k.jpg

_binary asset, 49,933 bytes (0.05 MB) — not included here_

## models/namaqualand_rocks_01/textures/namaqualand_rocks_01_arm_1k.jpg.import

````ini
[remap]

importer="texture"
type="CompressedTexture2D"
uid="uid://mdh6gyjdy5ho"
path="res://.godot/imported/namaqualand_rocks_01_arm_1k.jpg-f38c2397d2a61465306e64ad3fe92229.ctex"
metadata={
"vram_texture": false
}

[deps]

source_file="res://models/namaqualand_rocks_01/textures/namaqualand_rocks_01_arm_1k.jpg"
dest_files=["res://.godot/imported/namaqualand_rocks_01_arm_1k.jpg-f38c2397d2a61465306e64ad3fe92229.ctex"]

[params]

compress/mode=0
compress/high_quality=false
compress/high_quality_mode=0
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
mipmaps/preserve_alpha_test_coverage=false
mipmaps/alpha_test_threshold=0.5
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
````

## models/namaqualand_rocks_01/textures/namaqualand_rocks_01_diff_1k.jpg

_binary asset, 68,148 bytes (0.06 MB) — not included here_

## models/namaqualand_rocks_01/textures/namaqualand_rocks_01_diff_1k.jpg.import

````ini
[remap]

importer="texture"
type="CompressedTexture2D"
uid="uid://kpfitnjwyvwx"
path="res://.godot/imported/namaqualand_rocks_01_diff_1k.jpg-6e4d5bd513e63d98bae3cc0b9c0ebe98.ctex"
metadata={
"vram_texture": false
}

[deps]

source_file="res://models/namaqualand_rocks_01/textures/namaqualand_rocks_01_diff_1k.jpg"
dest_files=["res://.godot/imported/namaqualand_rocks_01_diff_1k.jpg-6e4d5bd513e63d98bae3cc0b9c0ebe98.ctex"]

[params]

compress/mode=0
compress/high_quality=false
compress/high_quality_mode=0
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
mipmaps/preserve_alpha_test_coverage=false
mipmaps/alpha_test_threshold=0.5
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
````

## models/namaqualand_rocks_01/textures/namaqualand_rocks_01_nor_gl_1k.jpg

_binary asset, 80,734 bytes (0.08 MB) — not included here_

## models/namaqualand_rocks_01/textures/namaqualand_rocks_01_nor_gl_1k.jpg.import

````ini
[remap]

importer="texture"
type="CompressedTexture2D"
uid="uid://bun2mkytqhv3j"
path="res://.godot/imported/namaqualand_rocks_01_nor_gl_1k.jpg-229f37cebb39cfdcb1797dc80b1454ce.ctex"
metadata={
"vram_texture": false
}

[deps]

source_file="res://models/namaqualand_rocks_01/textures/namaqualand_rocks_01_nor_gl_1k.jpg"
dest_files=["res://.godot/imported/namaqualand_rocks_01_nor_gl_1k.jpg-229f37cebb39cfdcb1797dc80b1454ce.ctex"]

[params]

compress/mode=0
compress/high_quality=false
compress/high_quality_mode=0
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
mipmaps/preserve_alpha_test_coverage=false
mipmaps/alpha_test_threshold=0.5
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
````

## project.godot

````ini
config_version=5

[application]

config/name="STREET RIVALS"
config/version="0.3"
run/main_scene="res://scenes/Boot.tscn"
config/features=PackedStringArray("4.8", "Mobile")
config/icon="res://icon.png"

[autoload]

GS="*res://scripts/game_state.gd"
Audio="*res://scripts/audio.gd"

[display]

window/size/viewport_width=1280
window/size/viewport_height=720
window/stretch/mode="canvas_items"
window/stretch/aspect="expand"
window/handheld/orientation=0

[rendering]

renderer/rendering_method="mobile"
renderer/rendering_method.mobile="mobile"
textures/vram_compression/import_etc2_astc=true
anti_aliasing/quality/msaa_3d=1
````

## scenes/Boot.tscn

````ini
[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://scripts/boot.gd" id="1"]

[node name="Boot" type="Control"]
layout_mode = 3
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
script = ExtResource("1")
````

## scenes/Main.tscn

````ini
[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://scripts/main.gd" id="1_main"]

[node name="Main" type="Node3D"]
script = ExtResource("1_main")
````

## scenes/World.tscn

````ini
[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://scripts/world_main.gd" id="1_world"]

[node name="World" type="Node3D"]
script = ExtResource("1_world")
````

## scripts/ai.gd

````gdscript
extends RefCounted
class_name AIDriver

var track: Track
var skill: float
var lane: float
var stuck := 0.0
var reverse := 0.0


func _init(t: Track, sk := 0.93, ln := 0.0) -> void:
	track = t
	skill = sk
	lane = ln


func control(car: Car, s: float, dt: float) -> Dictionary:
	var speed := absf(car.v_long)
	var look := 8.0 + speed * 0.60
	var target := track.point_at(s + look / track.total, lane)
	var dx := target.x - car.pos.x
	var dz := target.z - car.pos.z
	var desired := atan2(dx, dz)
	var diff := wrapf(desired - car.yaw, -PI, PI)
	var steer := clampf(diff * 2.3, -1.0, 1.0)

	var max_curv := 0.0
	var horizon := 26.0 + speed * 3.6
	var d := 5.0
	while d < horizon:
		var idx := track.sample_at_s(s + d / track.total)
		max_curv = maxf(max_curv, track.curvs[idx])
		d += 6.0
	var vmax := 99.0
	if max_curv > 0.0001:
		vmax = sqrt((car.max_lat_accel * 0.72) / max_curv) * skill
	vmax = minf(vmax, 62.0)

	var throttle := 0.0
	var brake := 0.0
	if speed < vmax - 1.5:
		throttle = 1.0
	elif speed > vmax + 2.5:
		brake = clampf((speed - vmax) / 8.0, 0.0, 1.0)
	else:
		throttle = 0.35

	if speed < 2.2:
		stuck += dt
	else:
		stuck = 0.0
	if stuck > 1.4:
		reverse = 0.9
		stuck = 0.0
	if reverse > 0.0:
		reverse -= dt
		throttle = 0.0
		brake = 1.0
		steer = -steer

	return {"throttle": throttle, "brake": brake, "steer": steer}
````

## scripts/ai.gd.uid

````
uid://bsbpifjlhcbov
````

## scripts/assets.gd

````gdscript
extends RefCounted
class_name Assets
## Loads the CC0 PBR texture sets (Poly Haven) from res://textures at runtime.

static var _cache := {}


static func tex(name: String) -> Texture2D:
	if _cache.has(name):
		return _cache[name]
	var path := "res://textures/" + name
	# load() resolves the import remap, so the same code works whether the
	# texture sits in the project folder or inside a mounted .pck
	var t: Texture2D = load(path)
	if t == null:
		push_warning("bad texture " + path)
		return null
	_cache[name] = t
	return t


static func pbr(mat: StandardMaterial3D, base: String, triplanar := false, scale := 1.0) -> void:
	var d := tex(base + "_diff.jpg")
	if d:
		mat.albedo_texture = d
	var n := tex(base + "_nor.jpg")
	if n:
		mat.normal_enabled = true
		mat.normal_texture = n
		mat.normal_scale = 1.0
	var a := tex(base + "_arm.jpg")
	if a:
		mat.orm_texture = a
	if triplanar:
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3(scale, scale, scale)
````

## scripts/assets.gd.uid

````
uid://dc2vo3qd4r8va
````

## scripts/audio.gd

````gdscript
extends Node
## Procedural audio: engine synth (no sample files) + UI beeps.

const RATE := 22050.0

var _player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var _phase := 0.0
var _phase2 := 0.0
var _lp := 0.0
var rpm := 0.0
var throttle := 0.0
var active := false
var muted := false


func _ready() -> void:
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = RATE
	gen.buffer_length = 0.12
	_player = AudioStreamPlayer.new()
	_player.stream = gen
	_player.volume_db = -5.0
	add_child(_player)
	_player.play()
	_playback = _player.get_stream_playback()


func _process(_delta: float) -> void:
	if _playback == null:
		return
	var frames := _playback.get_frames_available()
	if frames <= 0:
		return
	var freq := 40.0 + rpm * 155.0
	var step := freq / RATE
	var vol := 0.0
	if active and not muted:
		vol = 0.13 + throttle * 0.15
	for i in frames:
		_phase = fmod(_phase + step, 1.0)
		_phase2 = fmod(_phase2 + step * 1.51, 1.0)
		var saw := _phase * 2.0 - 1.0
		var sq := 1.0 if _phase2 < 0.5 else -1.0
		var s := (saw * 0.55 + sq * 0.22) * vol
		# one-pole lowpass to soften the buzz
		_lp += (s - _lp) * 0.28
		var out := clampf(_lp, -1.0, 1.0)
		_playback.push_frame(Vector2(out, out))


func beep(freq := 660.0, dur := 0.09, vol := 0.22) -> void:
	if muted:
		return
	var n := int(RATE * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / RATE
		var env := exp(-t * 16.0)
		var v := sin(TAU * freq * t) * env * vol
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = int(RATE)
	w.stereo = false
	w.data = data
	var p := AudioStreamPlayer.new()
	p.stream = w
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func ui_click() -> void:
	beep(880.0, 0.05, 0.12)
````

## scripts/audio.gd.uid

````
uid://chro38iximn4y
````

## scripts/boot.gd

````gdscript
extends Control
## First-run loader: the APK ships without the texture/model pack. This screen
## downloads it once into user://, then loads it as a resource pack and starts
## the game. If the download fails it says so and offers a retry - no fake UI.

const ASSET_URL := "https://street-rivals-assets.mohamedkamalabdelgawad950.workers.dev/assets.pck"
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
	get_tree().change_scene_to_file("res://scenes/World.tscn")
````

## scripts/boot.gd.uid

````
uid://2m0ig4c3gkck
````

## scripts/car.gd

````gdscript
extends Node3D
class_name Car

# --- state ---
var pos := Vector3.ZERO
var yaw := 0.0
var v_long := 0.0
var v_lat := 0.0
var yaw_rate := 0.0
var steer_angle := 0.0
var wheel_spin := 0.0
var roll := 0.0
var pitch := 0.0

# --- tuning (arcade) ---
var wheelbase := 2.72
var max_steer := 0.60
var max_lat_accel := 15.0
var power_accel := 10.6
var max_speed := 68.0
var brake_accel := 19.0
var reverse_accel := 6.5
var reverse_max := 13.0
var grip_damp := 11.0
var drag_k := 0.00105
var roll_k := 0.055

# --- visuals ---
var body: Node3D
var wheels: Array[Node3D] = []
var brake_mat: StandardMaterial3D
var car_color := Color(1.0, 0.54, 0.12)


func build_visual() -> void:
	body = Node3D.new()
	add_child(body)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = car_color
	paint.metallic = 0.55
	paint.roughness = 0.3
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.08, 0.09, 0.1)
	dark.metallic = 0.4
	dark.roughness = 0.5
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.05, 0.07, 0.1)
	glass.metallic = 0.9
	glass.roughness = 0.1

	_box(body, Vector3(1.88, 0.44, 4.4), Vector3(0, 0.56, 0), paint)
	_box(body, Vector3(1.80, 0.20, 4.15), Vector3(0, 0.32, 0), dark)
	_box(body, Vector3(1.72, 0.16, 1.45), Vector3(0, 0.79, 1.30), paint)
	_box(body, Vector3(1.72, 0.16, 1.05), Vector3(0, 0.80, -1.55), paint)
	_box(body, Vector3(1.58, 0.50, 1.95), Vector3(0, 1.02, -0.22), paint)
	_box(body, Vector3(1.60, 0.42, 1.80), Vector3(0, 1.06, -0.24), glass)
	_box(body, Vector3(1.42, 0.10, 1.30), Vector3(0, 1.28, -0.30), paint)
	_box(body, Vector3(1.84, 0.30, 0.34), Vector3(0, 0.50, 2.15), paint)
	_box(body, Vector3(1.92, 0.07, 0.42), Vector3(0, 0.32, 2.22), dark)
	_box(body, Vector3(1.84, 0.32, 0.32), Vector3(0, 0.52, -2.12), paint)
	_box(body, Vector3(1.62, 0.06, 0.42), Vector3(0, 1.06, -2.02), dark)
	for s in [-1.0, 1.0]:
		_box(body, Vector3(0.10, 0.16, 2.4), Vector3(s * 0.94, 0.30, 0), dark)
		_box(body, Vector3(0.26, 0.10, 0.16), Vector3(s * 1.02, 0.94, 0.62), dark)
		_box(body, Vector3(0.07, 0.26, 0.12), Vector3(s * 0.62, 0.92, -2.02), dark)

	var head := StandardMaterial3D.new()
	head.albedo_color = Color(1, 0.98, 0.85)
	head.emission_enabled = true
	head.emission = Color(1, 0.95, 0.8)
	head.emission_energy_multiplier = 2.5
	brake_mat = StandardMaterial3D.new()
	brake_mat.albedo_color = Color(0.35, 0.02, 0.0)
	brake_mat.emission_enabled = true
	brake_mat.emission = Color(1, 0.1, 0.05)
	brake_mat.emission_energy_multiplier = 1.4
	for s in [-1.0, 1.0]:
		_box(body, Vector3(0.44, 0.13, 0.06), Vector3(s * 0.62, 0.72, 2.28), head)
		_box(body, Vector3(0.52, 0.11, 0.06), Vector3(s * 0.58, 0.78, -2.26), brake_mat)

	var tire := StandardMaterial3D.new()
	tire.albedo_color = Color(0.06, 0.06, 0.07)
	tire.roughness = 0.95
	var rim := StandardMaterial3D.new()
	rim.albedo_color = Color(0.6, 0.64, 0.7)
	rim.metallic = 0.9
	rim.roughness = 0.25
	var spots := [[-0.92, 1.42], [0.92, 1.42], [-0.94, -1.44], [0.94, -1.44]]
	for sp in spots:
		var pivot := Node3D.new()
		pivot.position = Vector3(sp[0], 0.35, sp[1])
		add_child(pivot)
		var wheel := Node3D.new()
		pivot.add_child(wheel)
		var t := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.35
		cyl.bottom_radius = 0.35
		cyl.height = 0.27
		cyl.radial_segments = 16
		t.mesh = cyl
		t.rotation.z = PI / 2
		t.material_override = tire
		wheel.add_child(t)
		var r := MeshInstance3D.new()
		var cyl2 := CylinderMesh.new()
		cyl2.top_radius = 0.21
		cyl2.bottom_radius = 0.21
		cyl2.height = 0.28
		cyl2.radial_segments = 10
		r.mesh = cyl2
		r.rotation.z = PI / 2
		r.material_override = rim
		wheel.add_child(r)
		wheels.append(wheel)


func _box(parent: Node3D, size: Vector3, at: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = at
	mi.material_override = mat
	parent.add_child(mi)


func reset_at(p: Vector3, y: float) -> void:
	pos = p
	yaw = y
	v_long = 0.0
	v_lat = 0.0
	yaw_rate = 0.0
	steer_angle = 0.0
	roll = 0.0
	pitch = 0.0


func speed() -> float:
	return sqrt(v_long * v_long + v_lat * v_lat)


func kmh() -> float:
	return absf(v_long) * 3.6


## --- snapshot boundary -------------------------------------------------------
## The dynamic state of the car: every value update_car() reads or writes that
## changes where the car goes next. x/z + yaw + v_long + v_lat + yaw_rate are
## the five numbers that describe it. steer_angle is the sixth and is real
## state, not decoration: update_car() filters the steering input into it over
## time, so dropping it makes a replayed car steer differently (the replay test
## in main.gd measures that drift).
##
## wheel_spin, roll and pitch are cosmetic and stay local to each peer.
## pos.y is not simulated; it stays 0 and is not part of the snapshot.
func snapshot() -> Dictionary:
	return {
		"x": pos.x,
		"z": pos.z,
		"yaw": yaw,
		"v_long": v_long,
		"v_lat": v_lat,
		"yaw_rate": yaw_rate,
		"steer_angle": steer_angle,
	}


func apply_snapshot(s: Dictionary) -> void:
	pos.x = s["x"]
	pos.z = s["z"]
	yaw = s["yaw"]
	v_long = s["v_long"]
	v_lat = s["v_lat"]
	yaw_rate = s["yaw_rate"]
	steer_angle = s.get("steer_angle", 0.0)


func update_car(dt: float, throttle: float, brake: float, steer: float, handbrake: bool, grip: float) -> void:
	var spd := absf(v_long)
	var steer_target := steer * max_steer / (1.0 + spd * 0.030)
	steer_angle += (steer_target - steer_angle) * minf(1.0, dt * 13.0)

	var needed := (v_long * v_long * tan(steer_angle)) / wheelbase
	var lat_max := max_lat_accel * grip * (0.62 if handbrake else 1.0)
	var lat_used := clampf(needed, -lat_max, lat_max)
	var yaw_target := lat_used / maxf(3.2, spd) * (1.0 if v_long >= 0.0 else -1.0)
	if handbrake:
		yaw_target *= 1.32
	yaw_rate += (yaw_target - yaw_rate) * minf(1.0, dt * 10.0)
	var old_yaw := yaw
	yaw += yaw_rate * dt

	var fo := Vector2(sin(old_yaw), cos(old_yaw))
	var ro := Vector2(cos(old_yaw), -sin(old_yaw))
	var vx := fo.x * v_long + ro.x * v_lat
	var vz := fo.y * v_long + ro.y * v_lat
	var fn := Vector2(sin(yaw), cos(yaw))
	var rn := Vector2(cos(yaw), -sin(yaw))
	v_long = fn.x * vx + fn.y * vz
	v_lat = rn.x * vx + rn.y * vz

	var a := 0.0
	var power_fade := 1.0 - pow(clampf(v_long / max_speed, 0.0, 1.0), 2.2)
	if throttle > 0.0:
		a += throttle * power_accel * maxf(0.0, power_fade) * grip
	if brake > 0.0:
		if v_long > 0.6:
			a -= brake * brake_accel
		else:
			a -= brake * reverse_accel * (1.0 - clampf(-v_long / reverse_max, 0.0, 1.0))
	a -= v_long * roll_k
	a -= signf(v_long) * v_long * v_long * drag_k
	if grip < 0.9:
		a -= signf(v_long) * 3.2
	v_long += a * dt
	if v_long < -reverse_max:
		v_long = -reverse_max

	var damp := 1.0 - exp(-grip_damp * grip * (0.34 if handbrake else 1.0) * dt)
	var dv := -v_lat * damp
	var max_dv := max_lat_accel * grip * (0.5 if handbrake else 1.0) * dt
	v_lat += clampf(dv, -max_dv, max_dv)

	pos.x += (fn.x * v_long + rn.x * v_lat) * dt
	pos.z += (fn.y * v_long + rn.y * v_lat) * dt

	wheel_spin += (v_long / 0.35) * dt
	var roll_t := clampf(-v_lat * 0.010, -0.09, 0.09)
	roll += (roll_t - roll) * minf(1.0, dt * 6.0)
	var pitch_t := clampf(a * 0.004, -0.05, 0.05)
	pitch += (pitch_t - pitch) * minf(1.0, dt * 5.0)


func hit_wall(lat: float, limit: float) -> float:
	if absf(lat) <= limit:
		return 0.0
	var s := signf(lat)
	var push := absf(lat) - limit
	var nx := cos(yaw) * s
	var nz := -sin(yaw) * s
	pos.x -= nx * push
	pos.z -= nz * push
	var impact := absf(v_lat)
	v_lat *= -0.25
	v_long *= 0.965
	yaw_rate *= 0.5
	return impact


func apply_visual() -> void:
	position = Vector3(pos.x, pos.y, pos.z)
	rotation.y = yaw
	if body:
		body.rotation.z = roll
		body.rotation.x = pitch
	for i in wheels.size():
		wheels[i].rotation.x = wheel_spin
		if i < 2:
			wheels[i].get_parent().rotation.y = steer_angle
````

## scripts/car.gd.uid

````
uid://vmcff7433g6y
````

## scripts/game_state.gd

````gdscript
extends Node
## Persistent settings + records (user://save.cfg).

const SAVE_PATH := "user://save.cfg"

var quality := "med"          # low | med | high
var best_lap := 0.0           # seconds, 0 = none
var races_won := 0
var races_done := 0
var selected_car := 0
var car_name := "STREET RIVALS"
var version := "0.3"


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


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("video", "quality", quality)
	cfg.set_value("records", "best_lap", best_lap)
	cfg.set_value("records", "races_won", races_won)
	cfg.set_value("records", "races_done", races_done)
	cfg.set_value("garage", "selected_car", selected_car)
	cfg.save(SAVE_PATH)


func record_lap(t: float) -> bool:
	var is_best := best_lap <= 0.0 or t < best_lap
	if is_best:
		best_lap = t
		save()
	return is_best
````

## scripts/game_state.gd.uid

````
uid://cx483nhsbh1a7
````

## scripts/hud.gd

````gdscript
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
var touch := {"left": false, "right": false, "gas": false, "brake": false}
var track: Track
var cars_dots: Array = []
var player_dot := Vector3.ZERO
var player_yaw := 0.0
var lap_times_text := ""


func _ready() -> void:
	layer = 10
	var root := Control.new()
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
	gear_label = _label(root, "N", 30, Color(1.0, 0.7, 0.23))
	gear_label.position = Vector2(1000, 22)
	gear_label.size = Vector2(30, 40)
	gear_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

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
	b.button_down.connect(func() -> void: touch[key] = true)
	b.button_up.connect(func() -> void: touch[key] = false)
	parent.add_child(b)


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
	minimap.draw_polyline(cols, Color(1, 1, 1, 0.35), 7.0)
	minimap.draw_polyline(cols, Color(1, 1, 1, 0.75), 2.0)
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
````

## scripts/hud.gd.uid

````
uid://bktsnhuhyhnrd
````

## scripts/main.gd

````gdscript
extends Node3D

const LAPS := 3
const CPS := [0.25, 0.5, 0.75, 0.0]
const FIXED := 1.0 / 120.0
const COLORS := [Color(1.0, 0.54, 0.12), Color(0.23, 0.82, 1.0), Color(0.85, 0.23, 0.29), Color(0.95, 0.88, 0.29)]

# headless test settings
const MAX_TEST_SIM_SECONDS := 1800.0   # a 3-lap race takes ~215 s; this is a failure guard
const REPLAY_STEPS := 1200             # 10 s of sim at 120 Hz
const REPLAY_SNAPSHOT_EVERY := 6       # a 20 Hz snapshot stream
const REPLAY_SPLIT := 300              # step where B starts, once the steering lag is non-zero
const REPLAY_EXACT_TOLERANCE := 1e-9   # metres, full state free-run from the first snapshot
const LOCAL_PEER_ID := 1               # single player / host placeholder peer id

var track: Track
var cars: Array[Car] = []
var drivers: Array = []          # AIDriver or null
var car_lap: Array[int] = []
var car_cp: Array[int] = []
var car_prev_s: Array[float] = []
var car_s: Array[float] = []
var car_hint: Array[int] = []
var car_lap_start: Array[float] = []
var car_times: Array = []
var car_best: Array[float] = []
var car_done: Array[bool] = []
var car_total: Array[float] = []
var car_place: Array[int] = []
var stuck_t: Array[float] = []

# --- which car this process drives ---
var local_index := 0            # index into cars[] that this process controls
var local_peer_id := LOCAL_PEER_ID
var peer_to_car := {}           # peer id -> cars[] index; single player: {LOCAL_PEER_ID: 0}
var _test_snapshot_mode := false

var cam: Camera3D
var hud: HUD
var state := 3  # 3 menu, 0 countdown, 1 racing, 2 finished
var menu: Control
var cam_mode := 0
var quality := "med"
var menu_t := 0.0
var countdown := 3.6
var sim_time := 0.0
var race_time := 0.0
var acc := 0.0
var test_mode := false
var finished_at := 0.0
var results_label: Label
var shake := 0.0
var shot_mode := false
var shot_t := 0.0
var cam_look := Vector3.ZERO


func _ready() -> void:
	test_mode = "--test" in OS.get_cmdline_user_args()
	_test_snapshot_mode = "--test-snapshot" in OS.get_cmdline_user_args()
	shot_mode = "--shot" in OS.get_cmdline_user_args()
	if _test_snapshot_mode:
		_run_snapshot_replay_test()
		return
	_assign_local_player()
	track = Track.new(1000)
	_build_environment()
	add_child(track.build_road())
	add_child(track.build_kerbs())
	add_child(track.build_walls())
	add_child(track.build_dashes())
	_build_props()
	_build_start()
	_build_cars()
	_build_camera()
	hud = HUD.new()
	add_child(hud)
	hud.setup_map(track)
	hud.visible = false
	_build_menu()
	apply_quality(GS.quality)
	_snap_camera()
	if test_mode:
		print("TEST: track_len=%.1f cars=%d laps=%d" % [track.total, cars.size(), LAPS])
		_run_headless_race()


func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.16, 0.24, 0.42)
	sm.sky_horizon_color = Color(0.72, 0.62, 0.55)
	sm.ground_bottom_color = Color(0.04, 0.05, 0.07)
	sm.ground_horizon_color = Color(0.4, 0.36, 0.34)
	sm.sun_angle_max = 25.0
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.7
	env.fog_enabled = true
	env.fog_light_color = Color(0.13, 0.15, 0.2)
	env.fog_density = 0.004
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, -35, 0)
	sun.light_color = Color(1.0, 0.95, 0.9)
	sun.light_energy = 2.4
	sun.shadow_enabled = false
	sun.directional_shadow_max_distance = 120.0
	add_child(sun)

	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(4000, 4000)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.10, 0.13, 0.11)
	gm.roughness = 1.0
	ground.material_override = gm
	ground.position.y = -0.04
	add_child(ground)


func _build_props() -> void:
	# buildings
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var box := BoxMesh.new()
	box.size = Vector3(1, 1, 1)
	mm.mesh = box
	var maxb := 140
	mm.instance_count = maxb
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var placed := 0
	var guard := 0
	while placed < maxb and guard < maxb * 40:
		guard += 1
		var s := rng.randf()
		var side := 1.0 if rng.randf() > 0.5 else -1.0
		var lat := side * (Track.WALL_OFF + 14.0 + rng.randf() * 150.0)
		var p := track.point_at(s, lat)
		var near := track.project_global(p)
		if absf(near["lat"]) < Track.WALL_OFF + 10.0:
			continue
		var w := 8.0 + rng.randf() * 20.0
		var dp := 8.0 + rng.randf() * 20.0
		var h := 6.0 + pow(rng.randf(), 2.0) * 60.0
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(w, h, dp))
		mm.set_instance_transform(placed, Transform3D(basis, Vector3(p.x, h * 0.5, p.z)))
		var c := Color.from_hsv(0.58 + rng.randf() * 0.06, 0.1, 0.25 + rng.randf() * 0.2)
		mm.set_instance_color(placed, c)
		placed += 1
	mm.instance_count = placed
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var bm := StandardMaterial3D.new()
	bm.vertex_color_use_as_albedo = true
	bm.albedo_texture = GameTextures.windows()
	bm.emission_enabled = true
	bm.emission_texture = GameTextures.windows()
	bm.emission_energy_multiplier = 1.5
	bm.uv1_scale = Vector3(2.0, 6.0, 1.0)
	bm.roughness = 0.8
	mmi.material_override = bm
	add_child(mmi)

	# street lamps
	var lamps := Node3D.new()
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.09
	pole_mesh.bottom_radius = 0.12
	pole_mesh.height = 7.0
	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color(0.17, 0.18, 0.2)
	pole_mat.metallic = 0.6
	var head_mesh := BoxMesh.new()
	head_mesh.size = Vector3(1.5, 0.22, 0.5)
	var head_mat := StandardMaterial3D.new()
	head_mat.albedo_color = Color(1, 0.94, 0.8)
	head_mat.emission_enabled = true
	head_mat.emission = Color(1, 0.8, 0.5)
	head_mat.emission_energy_multiplier = 2.0
	var n := int(track.total / 42.0)
	for i in n:
		for side in [-1.0, 1.0]:
			var idx := track.sample_at_s((i * 42.0 + (21.0 if side > 0.0 else 0.0)) / track.total)
			var base: Vector3 = track.pts[idx] + track.nors[idx] * side * (Track.WALL_OFF + 1.1)
			var pole := MeshInstance3D.new()
			pole.mesh = pole_mesh
			pole.material_override = pole_mat
			pole.position = base + Vector3(0, 3.5, 0)
			lamps.add_child(pole)
			var head := MeshInstance3D.new()
			head.mesh = head_mesh
			head.material_override = head_mat
			head.position = base + Vector3(0, 7.05, 0) - track.nors[idx] * side * 0.8
			head.rotation.y = atan2(track.tans[idx].x, track.tans[idx].z)
			lamps.add_child(head)
	add_child(lamps)


func _build_start() -> void:
	var idx := 0
	var base: Vector3 = track.pts[idx]
	var yaw := atan2(track.tans[idx].x, track.tans[idx].z)
	var g := Node3D.new()
	g.position = base
	g.rotation.y = yaw
	add_child(g)

	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.1, 0.11, 0.13)
	dark.metallic = 0.6
	dark.roughness = 0.4
	for side in [-1.0, 1.0]:
		var p := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.7, 7.2, 0.7)
		p.mesh = bm
		p.material_override = dark
		p.position = Vector3(side * (Track.ROAD_HALF + 1.2), 3.6, 0)
		g.add_child(p)
	var beam := MeshInstance3D.new()
	var bbm := BoxMesh.new()
	bbm.size = Vector3(Track.ROAD_HALF * 2.0 + 3.4, 1.9, 0.5)
	beam.mesh = bbm
	beam.material_override = dark
	beam.position = Vector3(0, 7.0, 0)
	g.add_child(beam)

	var lbl := Label3D.new()
	lbl.text = "STREET RIVALS"
	lbl.font_size = 96
	lbl.pixel_size = 0.008
	lbl.modulate = Color(1, 1, 1)
	lbl.outline_size = 0
	lbl.position = Vector3(0, 7.0, 0.3)
	lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	lbl.no_depth_test = false
	g.add_child(lbl)
	var lbl2 := lbl.duplicate() as Label3D
	lbl2.position = Vector3(0, 7.0, -0.3)
	lbl2.rotation.y = PI
	g.add_child(lbl2)

	# start line
	var line := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(Track.ROAD_HALF * 2.0, 3.4)
	line.mesh = qm
	line.rotation.x = -PI / 2.0
	line.rotation.y = 0.0
	line.position = Vector3(0, 0.02, 0)
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color(0.9, 0.9, 0.9)
	lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line.material_override = lm
	g.add_child(line)


func _build_cars() -> void:
	for i in 4:
		var pose := track.grid_pose(i)
		var c := Car.new()
		c.car_color = COLORS[i]
		c.build_visual()
		add_child(c)
		c.reset_at(pose["pos"], pose["yaw"])
		c.apply_visual()
		cars.append(c)
		drivers.append(null if i == local_index else AIDriver.new(track, [0.0, 0.96, 0.90, 0.85][i], [-0.0, -2.2, 2.2, 0.0][i]))
		var pr := track.project(c.pos, track.count - 1)
		car_lap.append(1)
		car_cp.append(0)
		car_prev_s.append(pr["s"])
		car_s.append(pr["s"])
		car_hint.append(pr["i"])
		car_lap_start.append(0.0)
		car_times.append([])
		car_best.append(INF)
		car_done.append(false)
		car_total.append(0.0)
		car_place.append(i + 1)
		stuck_t.append(0.0)
	if test_mode or shot_mode:
		drivers[local_index] = AIDriver.new(track, 0.95, 0.0)


## Sets which car this process drives and the peer -> car map. Single player:
## one peer, one car. Networking replaces this with the host's lobby assignment.
func _assign_local_player() -> void:
	local_index = 0
	peer_to_car.clear()
	peer_to_car[local_peer_id] = local_index


func local_car() -> Car:
	return cars[local_index]


func car_index_for_peer(id: int) -> int:
	return peer_to_car.get(id, -1)


func _build_camera() -> void:
	cam = Camera3D.new()
	cam.fov = 68.0
	cam.near = 0.3
	cam.far = 900.0
	add_child(cam)


func _snap_camera() -> void:
	var c := cars[local_index]
	var f := Vector3(sin(c.yaw), 0, cos(c.yaw))
	cam.position = Vector3(c.pos.x, 3.7, c.pos.z) - f * 9.4
	cam_look = Vector3(c.pos.x, 1.35, c.pos.z) + f * 7.5
	cam.look_at(cam_look, Vector3.UP)


func _read_input(idx: int) -> Dictionary:
	if idx < 0 or idx >= cars.size():
		return {}
	# Any car with a driver is driven by it, local or not. Previously only
	# index 0 was ever asked for control, so the three AI cars never moved.
	if drivers[idx] != null:
		return drivers[idx].control(cars[idx], car_s[idx], FIXED)
	if idx != local_index:
		return {}
	var throttle := 0.0
	var brake := 0.0
	var steer := 0.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or hud.touch["gas"]:
		throttle = 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or hud.touch["brake"]:
		brake = 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or hud.touch["left"]:
		steer -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or hud.touch["right"]:
		steer += 1.0
	return {"throttle": throttle, "brake": brake, "steer": steer}


func _physics_process(delta: float) -> void:
	if state == 3:
		return
	if state == 0:
		countdown -= delta
		if countdown <= 0.0:
			state = 1
			sim_time = 0.0
			for i in cars.size():
				car_lap_start[i] = 0.0
		return

	acc += delta
	var steps := 0
	while acc >= FIXED and steps < 16:
		acc -= FIXED
		steps += 1
		_step(FIXED)
	if steps >= 16:
		acc = 0.0


func _step(dt: float) -> void:
	if state == 1:
		sim_time += dt
	for i in cars.size():
		var c := cars[i]
		var ctrl := _read_input(i)
		if car_done[i]:
			c.update_car(dt, 0.0, 0.4, 0.0, false, 1.0)
			continue
		var pr := track.project(c.pos, car_hint[i])
		car_hint[i] = pr["i"]
		var lat := absf(pr["lat"])
		var grip := 1.0
		if lat > Track.ROAD_HALF + Track.KERB_W:
			grip = 0.55
		elif lat > Track.ROAD_HALF:
			grip = 0.82
		c.update_car(dt, ctrl.get("throttle", 0.0), ctrl.get("brake", 0.0), ctrl.get("steer", 0.0), false, grip)
		var pr2 := track.project(c.pos, car_hint[i])
		car_hint[i] = pr2["i"]
		var impact := c.hit_wall(pr2["lat"], Track.WALL_OFF - 1.0)
		if impact > 0.4 and i == local_index:
			shake = minf(1.0, shake + impact * 0.06)
		car_s[i] = pr2["s"]
		if drivers[i] != null:
			var v := absf(c.v_long)
			stuck_t[i] = stuck_t[i] + (dt if v < 2.0 else -dt * 0.5)
			if stuck_t[i] > 2.2:
				_reset_car(i)
				stuck_t[i] = 0.0
		# checkpoints
		if state == 1:
			var prev_s: float = car_prev_s[i]
			var cur_s: float = car_s[i]
			var ds := Track.delta_s(prev_s, cur_s)
			if ds > 0.0:
				var target: float = CPS[car_cp[i]]
				var dtar := Track.delta_s(prev_s, target)
				if dtar > 0.0 and dtar <= ds:
					if car_cp[i] == CPS.size() - 1:
						var lt := sim_time - car_lap_start[i]
						car_times[i].append(lt)
						car_best[i] = minf(car_best[i], lt)
						car_lap_start[i] = sim_time
						car_cp[i] = 0
						car_lap[i] += 1
						if i == local_index:
							print("LAP %d: %.2fs" % [car_lap[i] - 1, lt])
							GS.record_lap(lt)
						if car_lap[i] > LAPS:
							car_done[i] = true
							car_total[i] = sim_time
							if i == local_index and state == 1:
								_finish()
					else:
						car_cp[i] += 1
			car_prev_s[i] = cur_s
	_car_collisions()
	_update_places()


func _car_collisions() -> void:
	for i in cars.size():
		for j in range(i + 1, cars.size()):
			var a := cars[i]
			var b := cars[j]
			var d := Vector2(b.pos.x - a.pos.x, b.pos.z - a.pos.z)
			var dist := d.length()
			if dist > 0.001 and dist < 2.35:
				var push := (2.35 - dist) * 0.5
				var n := d / dist
				a.pos.x -= n.x * push
				a.pos.z -= n.y * push
				b.pos.x += n.x * push
				b.pos.z += n.y * push
				a.v_long *= 0.985
				b.v_long *= 0.985


func _update_places() -> void:
	var order: Array = []
	for i in cars.size():
		order.append(i)
	order.sort_custom(func(x, y):
		var ax: float = 999.0 if car_done[x] else float(car_lap[x]) + car_s[x]
		var ay: float = 999.0 if car_done[y] else float(car_lap[y]) + car_s[y]
		if car_done[x] and car_done[y]:
			return car_total[x] < car_total[y]
		return ax > ay)
	for k in order.size():
		car_place[order[k]] = k + 1


func _reset_car(i: int) -> void:
	var c := cars[i]
	var pr := track.project(c.pos, car_hint[i])
	var idx: int = pr["i"]
	c.reset_at(track.pts[idx], atan2(track.tans[idx].x, track.tans[idx].z))
	car_s[i] = track.ss[idx]
	car_hint[i] = idx
	if i == local_index:
		_snap_camera()


func _finish() -> void:
	state = 2
	finished_at = sim_time
	var place: int = car_place[local_index]
	var txt := "RACE COMPLETE\n%d%s PLACE\nBEST LAP %s\nTOTAL %s\n\nTAP TO RACE AGAIN" % [
		place, _suffix(place), hud.fmt_time(car_best[local_index] * 1000.0), hud.fmt_time(car_total[local_index] * 1000.0)]
	if test_mode:
		print("RESULT: place=%d best=%.2f total=%.2f times=%s" % [place, car_best[local_index], car_total[local_index], str(car_times[local_index])])
		print("TEST: done")
		get_tree().quit(0)
		return
	if results_label == null:
		results_label = Label.new()
		results_label.add_theme_font_size_override("font_size", 34)
		results_label.add_theme_color_override("font_color", Color(1, 1, 1))
		results_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		results_label.add_theme_constant_override("outline_size", 10)
		results_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		results_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		results_label.set_anchors_preset(Control.PRESET_FULL_RECT)
		results_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hud.add_child(results_label)
	results_label.text = txt
	results_label.visible = true


func _suffix(n: int) -> String:
	match n:
		1: return "ST"
		2: return "ND"
		3: return "RD"
		_: return "TH"


func _unhandled_input(event: InputEvent) -> void:
	if state == 2 and event is InputEventScreenTouch and event.pressed:
		get_tree().reload_current_scene()
	if state == 2 and event is InputEventKey and event.pressed and event.keycode == KEY_ENTER:
		get_tree().reload_current_scene()
	if event is InputEventKey and event.pressed and event.keycode == KEY_R:
		_reset_car(local_index)
	if event is InputEventKey and event.pressed and event.keycode == KEY_C:
		cycle_camera()


func _process(delta: float) -> void:
	if cars.is_empty():
		return
	for i in cars.size():
		cars[i].apply_visual()
	if state == 3:
		menu_t += delta
		var c0 := cars[local_index]
		var ang := menu_t * 0.22
		var r := 11.0
		cam.position = Vector3(c0.pos.x + sin(ang) * r, 3.4 + sin(menu_t * 0.5) * 0.5, c0.pos.z + cos(ang) * r)
		cam.look_at(Vector3(c0.pos.x, 1.1, c0.pos.z), Vector3.UP)
		Audio.active = false
		return

	var c := cars[local_index]
	var f := Vector3(sin(c.yaw), 0, cos(c.yaw))
	if cam_mode == 2:
		cam.position = Vector3(c.pos.x, 1.18, c.pos.z) + f * 1.35
	else:
		var back := 13.5 if cam_mode == 1 else 9.4
		var up := 5.4 if cam_mode == 1 else 3.7
		var desired := Vector3(c.pos.x, up, c.pos.z) - f * back
		var k := 1.0 - exp(-delta * 6.5)
		cam.position = cam.position.lerp(desired, k)
	if shake > 0.001:
		cam.position.x += randf_range(-1, 1) * shake * 0.3
		cam.position.y += randf_range(-1, 1) * shake * 0.2
		shake *= exp(-delta * 6.0)
	var look := Vector3(c.pos.x, 1.35, c.pos.z) + f * (24.0 if cam_mode == 2 else 7.5)
	cam_look = cam_look.lerp(look, 1.0 - exp(-delta * (30.0 if cam_mode == 2 else 9.0)))
	cam.look_at(cam_look, Vector3.UP)
	cam.fov = lerpf(cam.fov, 68.0 + minf(16.0, c.speed() * 0.24), minf(1.0, delta * 3.0))

	# HUD
	hud.speed_label.text = str(int(round(c.kmh())))
	hud.gear_label.text = "R" if c.v_long < -0.6 else ("N" if c.kmh() < 1.0 else str(mini(6, 1 + int(c.kmh() / 42.0))))
	hud.lap_label.text = "LAP %d/%d" % [mini(car_lap[local_index], LAPS), LAPS]
	var lap_ms := 0.0
	if state == 1:
		lap_ms = (sim_time - car_lap_start[local_index]) * 1000.0
	elif car_times[local_index].size() > 0:
		lap_ms = car_times[local_index][car_times[local_index].size() - 1] * 1000.0
	hud.time_label.text = hud.fmt_time(lap_ms)
	hud.best_label.text = "BEST " + hud.fmt_time(car_best[local_index] * 1000.0)
	hud.pos_label.text = "POS %d/%d" % [car_place[local_index], cars.size()]

	if state == 0:
		var n := int(ceil(countdown - 0.6))
		hud.countdown_label.text = "GO" if n <= 0 else str(n)
		hud.countdown_label.add_theme_color_override("font_color", Color(0.5, 1.0, 0.6) if n <= 0 else Color(1.0, 0.7, 0.23))
	else:
		hud.countdown_label.text = ""

	Audio.rpm = clampf(absf(c.v_long) / 55.0, 0.0, 1.0)
	Audio.throttle = _read_input(local_index).get("throttle", 0.0)
	Audio.active = state == 1
	if c.brake_mat:
		var braking: bool = state == 1 and _read_input(local_index).get("brake", 0.0) > 0.0
		c.brake_mat.emission_energy_multiplier = 4.5 if braking else 1.2
	hud.player_dot = c.pos
	hud.cars_dots.clear()
	for i in cars.size():
		if i == local_index:
			continue
		hud.cars_dots.append(cars[i].pos)
	hud.minimap.queue_redraw()

	if shot_mode:
		shot_t += delta
		if int(shot_t * 60.0) % 60 == 0:
			print("DBG t=%.2f carpos=%s yaw=%.2f campos=%s" % [shot_t, str(c.pos), c.yaw, str(cam.position)])
		if shot_t > 2.2:
			var img := get_viewport().get_texture().get_image()
			var shot_path := "user://sr_shot.png"
			var err := img.save_png(shot_path)
			if err != OK:
				printerr("SHOT save failed (%d) at %s" % [err, ProjectSettings.globalize_path(shot_path)])
			else:
				print("SHOT saved %s" % ProjectSettings.globalize_path(shot_path))
			get_tree().quit(0)


func _build_menu() -> void:
	menu = Control.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.04, 0.06, 0.82)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(bg)

	var title := Label.new()
	title.text = "STREET"
	title.add_theme_font_size_override("font_size", 96)
	title.add_theme_color_override("font_color", Color(1.0, 0.72, 0.25))
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	title.add_theme_constant_override("outline_size", 10)
	title.position = Vector2(80, 92)
	menu.add_child(title)

	var title2 := Label.new()
	title2.text = "RIVALS"
	title2.add_theme_font_size_override("font_size", 96)
	title2.add_theme_color_override("font_color", Color(1, 1, 1))
	title2.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	title2.add_theme_constant_override("outline_size", 10)
	title2.position = Vector2(80, 168)
	menu.add_child(title2)

	var tag := Label.new()
	tag.text = "RACE WITH YOUR CREW. OWN THE STREETS."
	tag.add_theme_font_size_override("font_size", 16)
	tag.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	tag.position = Vector2(84, 274)
	menu.add_child(tag)

	var play := Button.new()
	play.text = "PLAY"
	play.position = Vector2(84, 330)
	play.size = Vector2(300, 74)
	play.add_theme_font_size_override("font_size", 30)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 0.68, 0.18)
	sb.set_corner_radius_all(14)
	play.add_theme_stylebox_override("normal", sb)
	var sbp := sb.duplicate()
	sbp.bg_color = Color(1.0, 0.82, 0.45)
	play.add_theme_stylebox_override("pressed", sbp)
	play.add_theme_stylebox_override("hover", sb)
	play.add_theme_color_override("font_color", Color(0.12, 0.08, 0.03))
	play.pressed.connect(_on_play)
	menu.add_child(play)

	var rec := Label.new()
	rec.name = "Record"
	var best := GS.best_lap
	rec.text = "BEST LAP  " + (fmt_time(best) if best > 0.0 else "--:--.---")
	rec.add_theme_font_size_override("font_size", 20)
	rec.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	rec.position = Vector2(84, 430)
	menu.add_child(rec)

	var qrow := HBoxContainer.new()
	qrow.position = Vector2(84, 476)
	qrow.add_theme_constant_override("separation", 8)
	menu.add_child(qrow)
	var qlabel := Label.new()
	qlabel.text = "GRAPHICS"
	qlabel.add_theme_font_size_override("font_size", 14)
	qlabel.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
	qlabel.custom_minimum_size = Vector2(90, 34)
	qrow.add_child(qlabel)
	for q in ["low", "med", "high"]:
		var b := Button.new()
		b.text = q.to_upper()
		b.custom_minimum_size = Vector2(78, 34)
		b.add_theme_font_size_override("font_size", 14)
		var qsb := StyleBoxFlat.new()
		qsb.bg_color = Color(1.0, 0.68, 0.18) if q == GS.quality else Color(1, 1, 1, 0.1)
		qsb.set_corner_radius_all(8)
		b.add_theme_stylebox_override("normal", qsb)
		b.add_theme_stylebox_override("hover", qsb)
		b.add_theme_stylebox_override("pressed", qsb)
		b.add_theme_color_override("font_color", Color(0.1, 0.07, 0.02) if q == GS.quality else Color(1, 1, 1, 0.75))
		b.pressed.connect(func() -> void: _on_quality(q))
		qrow.add_child(b)

	var hint := Label.new()
	hint.text = "TOUCH: arrows to steer, GAS / BRK.  KEYBOARD: WASD / arrows, SPACE handbrake, R reset, C camera."
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.35))
	hint.position = Vector2(84, 560)
	menu.add_child(hint)

	var ver := Label.new()
	ver.text = "v" + GS.version
	ver.add_theme_font_size_override("font_size", 12)
	ver.add_theme_color_override("font_color", Color(1, 1, 1, 0.25))
	ver.position = Vector2(1180, 690)
	menu.add_child(ver)

	hud.add_child(menu)


func fmt_time(sec: float) -> String:
	if sec <= 0.0:
		return "--:--.---"
	var m := int(sec / 60.0)
	var s := int(fmod(sec, 60.0))
	var ms := int(fmod(sec, 1.0) * 1000.0)
	return "%d:%02d.%03d" % [m, s, ms]


func _on_play() -> void:
	Audio.ui_click()
	_start_race()


func _on_quality(q: String) -> void:
	GS.quality = q
	GS.save()
	apply_quality(q)
	Audio.ui_click()
	_build_menu_again()


func _build_menu_again() -> void:
	if menu:
		menu.queue_free()
		menu = null
	_build_menu()


func _start_race() -> void:
	if menu:
		menu.visible = false
	for i in cars.size():
		var pose := track.grid_pose(i)
		cars[i].reset_at(pose["pos"], pose["yaw"])
		var pr := track.project(cars[i].pos, track.count - 1)
		car_s[i] = pr["s"]
		car_prev_s[i] = pr["s"]
		car_hint[i] = pr["i"]
		car_lap[i] = 1
		car_cp[i] = 0
		car_lap_start[i] = 0.0
		car_times[i] = []
		car_best[i] = INF
		car_done[i] = false
		car_total[i] = 0.0
		stuck_t[i] = 0.0
	sim_time = 0.0
	countdown = 3.6
	state = 0
	hud.visible = true
	if results_label:
		results_label.visible = false
	_snap_camera()


func apply_quality(q: String) -> void:
	quality = q
	var sun := _find_sun()
	var vp := get_viewport()
	match q:
		"low":
			vp.msaa_3d = Viewport.MSAA_DISABLED
			if sun: sun.shadow_enabled = false
		"med":
			vp.msaa_3d = Viewport.MSAA_2X
			if sun: sun.shadow_enabled = true
		_:
			vp.msaa_3d = Viewport.MSAA_4X
			if sun: sun.shadow_enabled = true
	if sun:
		sun.directional_shadow_max_distance = 90.0 if q == "high" else 60.0


func _find_sun() -> DirectionalLight3D:
	for c in get_children():
		if c is DirectionalLight3D:
			return c
	return null


func cycle_camera() -> void:
	cam_mode = (cam_mode + 1) % 3
	Audio.ui_click()
	hud.countdown_label.text = ["CHASE CAM", "FAR CAM", "HOOD CAM"][cam_mode]
	hud.countdown_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	var t := get_tree().create_timer(1.1)
	t.timeout.connect(func() -> void: hud.countdown_label.text = "")

# ---------------------------------------------------------------------------
# Input release on focus loss
# ---------------------------------------------------------------------------

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_release_inputs()


## hud.gd sets a touch flag on button_down and clears it on button_up. If the
## app loses focus while a finger is down (call, notification shade, app
## switch), button_up never arrives and the throttle stays at 1.0 on resume.
## The game loop owns this, so it clears the flags here; the tidier fix is a
## release_all() on the HUD, which needs a one-line change in hud.gd.
func _release_inputs() -> void:
	if hud == null:
		return
	for k in hud.touch.keys():
		hud.touch[k] = false


# ---------------------------------------------------------------------------
# Headless tests. Both quit with a non-zero exit status on failure.
#   godot --headless --path . scenes/Main.tscn -- --test
#   godot --headless --path . scenes/Main.tscn -- --test-snapshot
# ---------------------------------------------------------------------------

## Deterministic three-lap race. Steps the fixed simulation directly instead of
## accumulating frame deltas, so the outcome does not depend on frame timing
## (the old --test path did: two runs of the same build produced different lap
## times because the accumulator drops time after 16 catch-up steps).
func _run_headless_race() -> void:
	_start_race()
	state = 1                       # skip the countdown, it is presentation only
	sim_time = 0.0
	for i in cars.size():
		car_lap_start[i] = 0.0
	var max_steps := int(MAX_TEST_SIM_SECONDS / FIXED)
	var steps := 0
	while state != 2 and steps < max_steps:
		_step(FIXED)
		steps += 1
	if state != 2:
		printerr("TEST FAIL: race did not finish in %.0f sim-seconds (%d steps) lap=%d cp=%d s=%.1f" % [
			MAX_TEST_SIM_SECONDS, steps, car_lap[local_index], car_cp[local_index], car_s[local_index]])
		get_tree().quit(1)
		return
	print("TEST: steps=%d sim=%.4f cars=%d" % [steps, sim_time, cars.size()])
	print("TEST PASS: %d laps, fingerprint=%s" % [LAPS, _fingerprint()])
	get_tree().quit(0)


## Every car's final position, printed so two runs can be compared exactly.
func _fingerprint() -> String:
	var parts := PackedStringArray()
	for i in cars.size():
		parts.append("%d:%.4f,%.4f,%.4f" % [i, cars[i].pos.x, cars[i].pos.z, cars[i].yaw])
	return " ".join(parts)


## Proves the snapshot boundary is complete.
##   A  state at step 0, then free-run to the end    must be bit-exact
##   B  state at step 300 without steer_angle        drift proves it is real state
##   C  20 Hz snapshots, last control held between   the drift a client sees
##   D  max displacement per 50 ms snapshot          the interpolation budget
func _run_snapshot_replay_test() -> void:
	var snaps: Array[Dictionary] = []
	var ctls: Array[Dictionary] = []
	var ref := Car.new()
	ref.reset_at(Vector3.ZERO, 0.0)
	# snaps[i] is the state before control i is applied, so a replay that applies
	# snaps[i] and steps with ctls[i] must land exactly on snaps[i + 1].
	for i in REPLAY_STEPS:
		var ctl := _scripted_control(float(i) * FIXED)
		ctls.append(ctl)
		snaps.append(ref.snapshot())
		ref.update_car(FIXED, ctl["throttle"], ctl["brake"], ctl["steer"], ctl["handbrake"], ctl["grip"])
	snaps.append(ref.snapshot())
	ref.free()

	# A: free-run the whole stream from the first snapshot. Bit-exact means the
	# seven fields plus the controls determine the trajectory, with no hidden
	# state left behind in the node.
	var full := Car.new()
	full.apply_snapshot(snaps[0])
	var err_full := 0.0
	for i in REPLAY_STEPS:
		var ctl: Dictionary = ctls[i]
		full.update_car(FIXED, ctl["throttle"], ctl["brake"], ctl["steer"], ctl["handbrake"], ctl["grip"])
		var want: Dictionary = snaps[i + 1]
		err_full = maxf(err_full, full.pos.distance_to(Vector3(want["x"], 0.0, want["z"])))
	full.free()

	# B: the same state at REPLAY_SPLIT, with steer_angle left out, then free-run
	# to the end. This is what a peer gets if the snapshot drops the steering lag.
	var part := Car.new()
	var s_part := snaps[REPLAY_SPLIT].duplicate()
	s_part.erase("steer_angle")
	part.apply_snapshot(s_part)
	var err_no_steer := 0.0
	for i in range(REPLAY_SPLIT, REPLAY_STEPS):
		var ctl: Dictionary = ctls[i]
		part.update_car(FIXED, ctl["throttle"], ctl["brake"], ctl["steer"], ctl["handbrake"], ctl["grip"])
		var want: Dictionary = snaps[i + 1]
		err_no_steer = maxf(err_no_steer, part.pos.distance_to(Vector3(want["x"], 0.0, want["z"])))
	part.free()

	# C: re-sync from a 20 Hz snapshot stream and hold the last control between,
	# which is what a client without prediction does.
	var stream := Car.new()
	var held: Dictionary = ctls[0]
	var err_stream := 0.0
	var err_stream_step := -1
	var max_disp := 0.0
	for i in REPLAY_STEPS:
		if i % REPLAY_SNAPSHOT_EVERY == 0:
			stream.apply_snapshot(snaps[i])
			held = ctls[i]
		stream.update_car(FIXED, held["throttle"], held["brake"], held["steer"], held["handbrake"], held["grip"])
		var want: Dictionary = snaps[i + 1]
		var e_stream := stream.pos.distance_to(Vector3(want["x"], 0.0, want["z"]))
		if e_stream > err_stream:
			err_stream = e_stream
			err_stream_step = i + 1
		var prev: Dictionary = snaps[i]
		max_disp = maxf(max_disp, Vector2(prev["x"] - want["x"], prev["z"] - want["z"]).length())
	stream.free()

	print("TEST: replay steps=%d dt=%.6f snapshot_hz=%d" % [REPLAY_STEPS, FIXED, int(120.0 / REPLAY_SNAPSHOT_EVERY)])
	print("TEST: A full state, free-run from step 0: max_error=%.9f m (tolerance %.9f)" % [err_full, REPLAY_EXACT_TOLERANCE])
	print("TEST: B state at step %d (steer_angle=%.4f rad) with steer_angle dropped: max_error=%.4f m" % [REPLAY_SPLIT, snaps[REPLAY_SPLIT]["steer_angle"], err_no_steer])
	print("TEST: C 20 Hz snapshots, control held between: max_error=%.4f m at step %d" % [err_stream, err_stream_step])
	print("TEST: D max displacement per snapshot interval: %.4f m" % max_disp)
	if err_full <= REPLAY_EXACT_TOLERANCE and err_no_steer > 0.001:
		print("TEST PASS: snapshot boundary complete (A exact, B proves steer_angle is state)")
		get_tree().quit(0)
	else:
		printerr("TEST FAIL: A=%.9f m (must be <= %.9f) B=%.4f m (must be > 0.001)" % [err_full, REPLAY_EXACT_TOLERANCE, err_no_steer])
		get_tree().quit(1)


## Deterministic input for the replay test: no randomness, identical every run.
func _scripted_control(t: float) -> Dictionary:
	# A hard turn from a standing start first: at low speed the lateral model is
	# not saturated, which is where the steering filter is visible. Then it
	# accelerates, brakes, and pulls the handbrake on a low-grip surface.
	var throttle := 0.55 if t < 3.0 else 1.0
	var brake := 1.0 if (t > 8.0 and t < 8.6) else 0.0
	var steer := clampf(t * 1.2, -1.0, 1.0) if t < 0.8 else 0.9 * sin((t - 0.8) * 1.4)
	return {
		"throttle": throttle,
		"brake": brake,
		"steer": clampf(steer, -1.0, 1.0),
		"handbrake": t > 9.5,
		"grip": 0.82 if (t > 5.0 and t < 6.0) else 1.0,
	}
````

## scripts/main.gd.uid

````
uid://dk5378qr3j4r3
````

## scripts/textures.gd

````gdscript
extends RefCounted
class_name GameTextures
## Procedural textures generated at runtime (no image assets in the project).

static func _noise_tex(size: int, freq: float, seed_v: int, base: Color, contrast: float, repeat := Vector2(1, 1)) -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.seed = seed_v
	noise.frequency = freq
	noise.fractal_octaves = 4
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var n := (noise.get_noise_2d(float(x), float(y)) + 1.0) * 0.5
			var v := clampf(base.r + (n - 0.5) * contrast, 0.0, 1.0)
			var g := clampf(base.g + (n - 0.5) * contrast, 0.0, 1.0)
			var b := clampf(base.b + (n - 0.5) * contrast, 0.0, 1.0)
			img.set_pixel(x, y, Color(v, g, b))
	return ImageTexture.create_from_image(img)


static func asphalt() -> ImageTexture:
	var t := _noise_tex(128, 0.06, 3, Color(0.22, 0.23, 0.25), 0.16)
	return t


static func concrete() -> ImageTexture:
	return _noise_tex(64, 0.05, 9, Color(0.55, 0.56, 0.6), 0.2)


static func windows() -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.seed = 42
	noise.frequency = 0.12
	var size := 128
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	var cell := 8
	for y in size:
		for x in size:
			var cx := int(x / cell)
			var cy := int(y / cell)
			var lit := noise.get_noise_2d(float(cx) * 3.0, float(cy) * 3.0)
			var in_window := (x % cell) > 1 and (x % cell) < cell - 2 and (y % cell) > 1 and (y % cell) < cell - 2
			if in_window and lit > 0.05:
				var warm := lit > 0.3
				img.set_pixel(x, y, Color(1.0, 0.86, 0.6) if warm else Color(0.6, 0.78, 1.0))
			else:
				img.set_pixel(x, y, Color(0.16, 0.17, 0.2))
	return ImageTexture.create_from_image(img)


static func puff(size := 64) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := Vector2(size * 0.5, size * 0.5)
	var r := size * 0.5
	for y in size:
		for x in size:
			var d := Vector2(x, y).distance_to(c) / r
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = a * a * (3.0 - 2.0 * a)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)
````

## scripts/textures.gd.uid

````
uid://crpjxnsd0gwrr
````

## scripts/track.gd

````gdscript
extends RefCounted
class_name Track

const ROAD_HALF := 7.2
const KERB_W := 1.5
const WALL_OFF := 7.2 + 1.5 + 1.2
const WALL_H := 1.15

var count := 1000
var pts: Array[Vector3] = []
var tans: Array[Vector3] = []
var nors: Array[Vector3] = []
var ds: PackedFloat32Array = []
var ss: PackedFloat32Array = []
var curvs: PackedFloat32Array = []
var total := 0.0


func _init(n: int = 1000) -> void:
	count = n
	for i in count:
		var th := float(i) / float(count) * TAU
		var r := 176.0 + 34.0 * sin(3.0 * th) + 26.0 * cos(2.0 * th) + 10.0 * sin(5.0 * th + 0.9)
		pts.append(Vector3(cos(th) * r, 0.0, sin(th) * r))
	for i in count:
		var a := pts[(i - 1 + count) % count]
		var b := pts[(i + 1) % count]
		tans.append((b - a).normalized())
		nors.append(Vector3(tans[i].z, 0.0, -tans[i].x))
	var d := 0.0
	ds.resize(count)
	ss.resize(count)
	curvs.resize(count)
	for i in count:
		ds[i] = d
		var nxt := pts[(i + 1) % count]
		d += pts[i].distance_to(nxt)
	total = d
	for i in count:
		ss[i] = ds[i] / total
		var t2 := tans[(i + 1) % count]
		var ang := acos(clampf(tans[i].dot(t2), -1.0, 1.0))
		curvs[i] = ang / maxf(0.0001, total / float(count))


func project(p: Vector3, hint: int) -> Dictionary:
	var best := -1
	var bestd := INF
	var win := 45
	for k in range(-win, win + 1):
		var i := ((hint + k) % count + count) % count
		var dx := p.x - pts[i].x
		var dz := p.z - pts[i].z
		var dd := dx * dx + dz * dz
		if dd < bestd:
			bestd = dd
			best = i
	var lat := (p.x - pts[best].x) * nors[best].x + (p.z - pts[best].z) * nors[best].z
	return {"i": best, "lat": lat, "s": ss[best]}


func project_global(p: Vector3) -> Dictionary:
	var best := 0
	var bestd := INF
	for i in count:
		var dx := p.x - pts[i].x
		var dz := p.z - pts[i].z
		var dd := dx * dx + dz * dz
		if dd < bestd:
			bestd = dd
			best = i
	var lat := (p.x - pts[best].x) * nors[best].x + (p.z - pts[best].z) * nors[best].z
	return {"i": best, "lat": lat, "s": ss[best]}


func sample_at_s(s: float) -> int:
	var idx := int(round(fposmod(s, 1.0) * count)) % count
	return idx


func point_at(s: float, lat: float) -> Vector3:
	var i := sample_at_s(s)
	return pts[i] + nors[i] * lat


static func delta_s(a: float, b: float) -> float:
	var d := b - a
	if d > 0.5:
		d -= 1.0
	if d < -0.5:
		d += 1.0
	return d


func grid_pose(slot: int, row_gap := 9.0, col_gap := 4.4) -> Dictionary:
	var row := slot / 2
	var col := -1.0 if slot % 2 == 0 else 1.0
	var d_back := 12.0 + row * row_gap
	var i := sample_at_s(1.0 - d_back / total)
	var lat := col * col_gap
	return {
		"pos": pts[i] + nors[i] * lat,
		"yaw": atan2(tans[i].x, tans[i].z),
		"s": ss[i],
	}


func _ribbon(lat_a: float, lat_b: float, y: float, uv_scale: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		var i2 := (i + 1) % count
		var a := pts[i] + nors[i] * lat_a + Vector3(0, y, 0)
		var b := pts[i] + nors[i] * lat_b + Vector3(0, y, 0)
		var c := pts[i2] + nors[i2] * lat_a + Vector3(0, y, 0)
		var d := pts[i2] + nors[i2] * lat_b + Vector3(0, y, 0)
		var v0 := ds[i] / uv_scale
		var v1 := ds[i2] / uv_scale
		# winding: up-facing
		_tri(st, a, c, b, Vector2(0, v0), Vector2(0, v1), Vector2(1, v0))
		_tri(st, b, c, d, Vector2(1, v0), Vector2(0, v1), Vector2(1, v1))
	return st.commit()


func _tri(st: SurfaceTool, p1: Vector3, p2: Vector3, p3: Vector3, u1: Vector2, u2: Vector2, u3: Vector2) -> void:
	st.set_normal(Vector3.UP)
	st.set_uv(u1)
	st.add_vertex(p1)
	st.set_normal(Vector3.UP)
	st.set_uv(u2)
	st.add_vertex(p2)
	st.set_normal(Vector3.UP)
	st.set_uv(u3)
	st.add_vertex(p3)


func _wall(lat: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		var i2 := (i + 1) % count
		var a := pts[i] + nors[i] * lat
		var b := pts[i2] + nors[i2] * lat
		var a2 := a + Vector3(0, WALL_H, 0)
		var b2 := b + Vector3(0, WALL_H, 0)
		var n := -nors[i] * signf(lat)
		for v in [[a, n, Vector2(0, 0)], [b, n, Vector2(1, 0)], [b2, n, Vector2(1, 1)], [a, n, Vector2(0, 0)], [b2, n, Vector2(1, 1)], [a2, n, Vector2(0, 1)]]:
			st.set_normal(v[1])
			st.set_uv(v[2])
			st.add_vertex(v[0])
	return st.commit()


func build_road() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Road"
	mi.mesh = _ribbon(-ROAD_HALF, ROAD_HALF, 0.0, 9.0)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.75, 0.78, 0.82)
	m.albedo_texture = GameTextures.asphalt()
	m.uv1_scale = Vector3(3.0, 40.0, 1.0)
	m.roughness = 0.95
	m.metallic = 0.0
	mi.material_override = m
	return mi


func build_kerbs() -> Node3D:
	var root := Node3D.new()
	root.name = "Kerbs"
	for side in [-1.0, 1.0]:
		var mi := MeshInstance3D.new()
		mi.mesh = _ribbon(side * ROAD_HALF, side * (ROAD_HALF + KERB_W), 0.06, 4.0)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.85, 0.2, 0.16)
		m.roughness = 0.7
		mi.material_override = m
		root.add_child(mi)
	return root


func build_walls() -> Node3D:
	var root := Node3D.new()
	root.name = "Walls"
	for side in [-1.0, 1.0]:
		var mi := MeshInstance3D.new()
		mi.mesh = _wall(side * WALL_OFF)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.85, 0.86, 0.9)
		m.albedo_texture = GameTextures.concrete()
		m.uv1_scale = Vector3(1.0, 34.0, 1.0)
		m.roughness = 0.8
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = m
		root.add_child(mi)
	return root


func build_dashes() -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var box := BoxMesh.new()
	box.size = Vector3(0.22, 0.02, 2.6)
	mm.mesh = box
	var n := int(total / 11.0)
	mm.instance_count = n
	for i in n:
		var idx := sample_at_s(float(i) * 11.0 / total)
		var xf := Transform3D(Basis(Vector3.UP, atan2(tans[idx].x, tans[idx].z)), pts[idx] + Vector3(0, 0.015, 0))
		mm.set_instance_transform(i, xf)
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Dashes"
	mmi.multimesh = mm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.85, 0.85, 0.8)
	mmi.material_override = m
	return mmi
````

## scripts/track.gd.uid

````
uid://dyf3unuc84jg6
````

## scripts/world.gd

````gdscript
extends Node3D
class_name World
## Procedural open world: desert dunes, rock mountains, city, race track and coast
## in one continuous 4x4 km map. Terrain is a height function sampled analytically
## for driving, so there are no collision meshes for the ground.

const SIZE := 4000.0
const HALF := SIZE * 0.5
const CHUNKS := 4                 # 4x4 chunks of 1000 m -> few draw calls
const CHUNK := SIZE / CHUNKS
const GRID_N := 288               # road shelf grid resolution
const CELL := SIZE / GRID_N

const SEA_LEVEL := 0.0
const DESERT_C := Vector2(-1250.0, -700.0)
const MOUNT_C := Vector2(-350.0, -1450.0)
const CITY_C := Vector2(1050.0, -450.0)
const TRACK_C := Vector2(500.0, 200.0)
const COAST_C := Vector2(150.0, 1250.0)

var dunes := FastNoiseLite.new()
var rocks := FastNoiseLite.new()
var detail_n := FastNoiseLite.new()

var road_paths: Array = []        # Array[PackedVector2Array]
var road_widths: Array = []       # Array[float]
var road_infl := PackedFloat32Array()
var road_base := PackedFloat32Array()
var road_core := PackedFloat32Array()
var track_idx := -1

var _prop_root: Node3D
var _built := false
var build_ms := 0

var stats := {"chunks": 0, "tris": 0, "props": 0, "roads": 0}


func _init() -> void:
	dunes.seed = 7
	dunes.frequency = 0.01
	dunes.fractal_octaves = 3
	rocks.seed = 21
	rocks.frequency = 0.01
	rocks.fractal_octaves = 4
	detail_n.seed = 33
	detail_n.frequency = 0.04
	road_infl.resize(GRID_N * GRID_N)
	road_base.resize(GRID_N * GRID_N)
	road_core.resize(GRID_N * GRID_N)


# ---------------- region shaping ----------------
func _mask(d: float, r: float) -> float:
	var t := clampf(1.0 - d / r, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func _dune(x: float, z: float) -> float:
	# long wind ridges: noise stretched along x, plus a broad swell
	var r1 := 1.0 - absf(dunes.get_noise_2d(x * 0.30, z * 0.85))
	var r2 := 1.0 - absf(dunes.get_noise_2d(x * 0.9, z * 2.2))
	var swell := dunes.get_noise_2d(x * 0.11, z * 0.17)
	return 12.0 + pow(r1, 2.0) * 46.0 + r2 * 7.0 + swell * 26.0


func _mount(x: float, z: float) -> float:
	var r1 := 1.0 - absf(rocks.get_noise_2d(x * 0.8, z * 0.8))
	var r2 := 1.0 - absf(rocks.get_noise_2d(x * 1.9, z * 1.9))
	var r3 := rocks.get_noise_2d(x * 4.0, z * 4.0)
	return 40.0 + pow(r1, 1.7) * 300.0 + pow(r2, 2.2) * 95.0 + r3 * 12.0


func _city_h(x: float, z: float) -> float:
	return 10.0 + dunes.get_noise_2d(x * 0.6, z * 0.6) * 2.5


func _track_h(_x: float, _z: float) -> float:
	return 12.0


func _coast_h(x: float, z: float) -> float:
	var t := clampf((z - 830.0) / 300.0, 0.0, 1.0)
	t = t * t * (3.0 - 2.0 * t)
	var land := 4.0 + dunes.get_noise_2d(x * 0.9, z * 0.9) * 7.0
	return lerpf(land, -26.0, t)


func base_height(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var h := _dune(x, z)
	var mm := _mask(p.distance_to(MOUNT_C), 1300.0)
	if mm > 0.0:
		h = lerpf(h, _mount(x, z), mm)
	var mc := _mask(p.distance_to(CITY_C), 780.0)
	if mc > 0.0:
		h = lerpf(h, _city_h(x, z), mc)
	var mt := _mask(p.distance_to(TRACK_C), 430.0)
	if mt > 0.0:
		h = lerpf(h, _track_h(x, z), mt)
	var wc := clampf((z - 700.0) / 380.0, 0.0, 1.0)
	if wc > 0.0:
		h = lerpf(h, _coast_h(x, z), wc * wc * (3.0 - 2.0 * wc))
	return h


func detail_height(x: float, z: float) -> float:
	return detail_n.get_noise_2d(x, z) * 1.6 + rocks.get_noise_2d(x * 2.0, z * 2.0) * 3.5


func height_at(x: float, z: float) -> float:
	var b := base_height(x, z)
	var infl := road_influence(x, z)
	var h := b + detail_height(x, z) * (1.0 - infl)
	if infl > 0.002:
		h = lerpf(h, road_height(x, z), infl)
	# on the road itself the driving surface is the asphalt, not the shelf
	return h + 1.2 * clampf(_grid_sample(road_core, x, z), 0.0, 1.0)


func terrain_height(x: float, z: float) -> float:
	# the terrain mesh is pushed down under the asphalt so no terrain triangle
	# can ever poke through the road surface
	return height_at(x, z) - 3.5 * clampf(_grid_sample(road_core, x, z), 0.0, 1.0)


func region_at(x: float, z: float) -> String:
	var p := Vector2(x, z)
	if p.distance_to(TRACK_C) < 430.0:
		return "RACE TRACK"
	if p.distance_to(CITY_C) < 780.0:
		return "CITY"
	if z > 760.0:
		return "COAST"
	if p.distance_to(MOUNT_C) < 1300.0:
		return "MOUNTAINS"
	if p.distance_to(DESERT_C) < 1400.0:
		return "DESERT DUNES"
	return "HIGHWAY"


# ---------------- roads ----------------
func _make_curve(pts2: Array, smooth := 0.22, closed := false) -> Curve3D:
	var c := Curve3D.new()
	var n := pts2.size()
	for i in n:
		var p := Vector3(pts2[i].x, 0.0, pts2[i].y)
		var prev: Vector2 = pts2[(i - 1 + n) % n] if closed else pts2[maxi(0, i - 1)]
		var nxt: Vector2 = pts2[(i + 1) % n] if closed else pts2[mini(n - 1, i + 1)]
		var dir := (nxt - prev) * smooth
		c.add_point(p, Vector3(-dir.x, 0, -dir.y), Vector3(dir.x, 0, dir.y))
	return c


func build_road_network() -> void:
	# 0 highway: desert -> city -> coast
	_add_path(_make_curve([Vector2(-1750, -1500), Vector2(-1400, -1150), Vector2(-1000, -880),
			Vector2(-600, -700), Vector2(-150, -560), Vector2(350, -500), Vector2(800, -520),
			Vector2(1050, -450), Vector2(1250, -150), Vector2(1300, 250), Vector2(1150, 600),
			Vector2(900, 780), Vector2(600, 860), Vector2(250, 850)]), 15.0)

	# 1 desert trail loop through the dunes
	_add_path(_make_curve([Vector2(-1000, -880), Vector2(-1450, -600), Vector2(-1650, -200),
			Vector2(-1450, 300), Vector2(-1000, 500), Vector2(-450, 420), Vector2(-150, -100),
			Vector2(-350, -600)], 0.2, true), 9.0)

	# 2 mountain pass with switchbacks
	_add_path(_make_curve([Vector2(-600, -700), Vector2(-750, -950), Vector2(-450, -1100),
			Vector2(-720, -1250), Vector2(-350, -1400), Vector2(-620, -1560), Vector2(-200, -1700),
			Vector2(150, -1600), Vector2(400, -1350), Vector2(250, -1150), Vector2(500, -950),
			Vector2(350, -750), Vector2(420, -580)], 0.16), 9.0)

	# 3 coast road along the beach
	_add_path(_make_curve([Vector2(-1600, 900), Vector2(-1200, 850), Vector2(-800, 880),
			Vector2(-400, 830), Vector2(0, 870), Vector2(400, 830), Vector2(800, 880),
			Vector2(1200, 840), Vector2(1600, 900)]), 12.0)

	# 4-5 city rings
	var ring_a: Array = []
	for i in 12:
		var a := TAU * float(i) / 12.0
		ring_a.append(Vector2(CITY_C.x + cos(a) * 250.0 * 1.15, CITY_C.y + sin(a) * 250.0))
	_add_path(_make_curve(ring_a, 0.12, true), 12.0)
	var ring_b: Array = []
	for i in 16:
		var a := TAU * float(i) / 16.0
		var r := 470.0 + sin(a * 3.0) * 55.0
		ring_b.append(Vector2(CITY_C.x + cos(a) * r * 1.1, CITY_C.y + sin(a) * r))
	_add_path(_make_curve(ring_b, 0.1, true), 13.0)

	# 6-13 radial avenues out of the city
	for k in 8:
		var a := TAU * float(k) / 8.0 + 0.19
		var p0 := Vector2(CITY_C.x + cos(a) * 250.0 * 1.15, CITY_C.y + sin(a) * 250.0)
		var p1 := Vector2(CITY_C.x + cos(a + 0.22) * 360.0, CITY_C.y + sin(a + 0.22) * 360.0)
		var p2 := Vector2(CITY_C.x + cos(a) * 470.0 * 1.1, CITY_C.y + sin(a) * 470.0)
		var p3 := Vector2(CITY_C.x + cos(a - 0.1) * 640.0 * 1.1, CITY_C.y + sin(a - 0.1) * 640.0)
		_add_path(_make_curve([p0, p1, p2, p3], 0.18), 11.0)

	# 14 spur from highway to the race track
	_add_path(_make_curve([Vector2(900, 780), Vector2(800, 600), Vector2(700, 420), Vector2(620, 300)]), 10.0)

	# 15 the race circuit itself
	var tp: Array = []
	for i in 24:
		var a := TAU * float(i) / 24.0
		var r := 265.0 + sin(a * 3.0) * 68.0 + cos(a * 2.0) * 42.0
		tp.append(Vector2(TRACK_C.x + cos(a) * r * 1.25, TRACK_C.y + sin(a) * r))
	track_idx = road_paths.size()
	_add_path(_make_curve(tp, 0.1, true), 18.0)

	_rasterize_roads()
	_smooth_base(3)


func _add_path(curve: Curve3D, width: float) -> void:
	var poly := PackedVector2Array()
	var steps := maxi(24, int(curve.get_baked_length() / 6.0))
	var L := curve.get_baked_length()
	for i in steps + 1:
		var p := curve.sample_baked(float(i) / float(steps) * L)
		poly.append(Vector2(p.x, p.z))
	road_paths.append(poly)
	road_widths.append(width)


func _rasterize_roads() -> void:
	for i in road_infl.size():
		road_infl[i] = 0.0
		road_core[i] = 0.0
	for gz in GRID_N:
		for gx in GRID_N:
			road_base[gz * GRID_N + gx] = base_height(gx * CELL - HALF + CELL * 0.5, gz * CELL - HALF + CELL * 0.5)
	for k in road_paths.size():
		var poly: PackedVector2Array = road_paths[k]
		var w: float = road_widths[k]
		var half_w := w * 0.5 + 36.0
		for i in range(0, poly.size() - 1):
			var a := poly[i]
			var b := poly[i + 1]
			var gx0 := clampi(int((minf(a.x, b.x) - half_w + HALF) / CELL), 0, GRID_N - 1)
			var gx1 := clampi(int((maxf(a.x, b.x) + half_w + HALF) / CELL), 0, GRID_N - 1)
			var gz0 := clampi(int((minf(a.y, b.y) - half_w + HALF) / CELL), 0, GRID_N - 1)
			var gz1 := clampi(int((maxf(a.y, b.y) + half_w + HALF) / CELL), 0, GRID_N - 1)
			var ab := b - a
			var ab_len2 := maxf(0.0001, ab.dot(ab))
			for gz in range(gz0, gz1 + 1):
				for gx in range(gx0, gx1 + 1):
					var p := Vector2(gx * CELL - HALF + CELL * 0.5, gz * CELL - HALF + CELL * 0.5)
					var t := clampf((p - a).dot(ab) / ab_len2, 0.0, 1.0)
					var proj := a + ab * t
					var d := p.distance_to(proj)
					var infl := clampf(1.0 - maxf(0.0, d - w * 0.5 - 18.0) / 18.0, 0.0, 1.0)
					var idx := gz * GRID_N + gx
					var core := clampf(1.0 - (d - w * 0.5) / 6.0, 0.0, 1.0)
					if core > road_core[idx]:
						road_core[idx] = core
					if infl > road_infl[idx]:
						road_infl[idx] = infl
						road_base[idx] = base_height(proj.x, proj.y)


func _smooth_base(passes: int) -> void:
	var tmp := PackedFloat32Array()
	tmp.resize(road_base.size())
	for _p in passes:
		for gz in GRID_N:
			for gx in GRID_N:
				var acc := 0.0
				var n := 0
				for dz in range(-1, 2):
					for dx in range(-1, 2):
						var xx := clampi(gx + dx, 0, GRID_N - 1)
						var zz := clampi(gz + dz, 0, GRID_N - 1)
						acc += road_base[zz * GRID_N + xx]
						n += 1
				tmp[gz * GRID_N + gx] = acc / float(n)
		road_base = tmp.duplicate()


func _grid_sample(arr: PackedFloat32Array, x: float, z: float) -> float:
	var fx := clampf((x + HALF) / CELL - 0.5, 0.0, GRID_N - 1.001)
	var fz := clampf((z + HALF) / CELL - 0.5, 0.0, GRID_N - 1.001)
	var x0 := int(fx)
	var z0 := int(fz)
	var tx := fx - x0
	var tz := fz - z0
	var i00 := z0 * GRID_N + x0
	var i10 := z0 * GRID_N + mini(x0 + 1, GRID_N - 1)
	var i01 := mini(z0 + 1, GRID_N - 1) * GRID_N + x0
	var i11 := mini(z0 + 1, GRID_N - 1) * GRID_N + mini(x0 + 1, GRID_N - 1)
	return lerpf(lerpf(arr[i00], arr[i10], tx), lerpf(arr[i01], arr[i11], tx), tz)


func road_influence(x: float, z: float) -> float:
	return _grid_sample(road_infl, x, z)


func road_height(x: float, z: float) -> float:
	return _grid_sample(road_base, x, z)


func _road_y(x: float, z: float) -> float:
	return maxf(road_height(x, z), height_at(x, z) - 1.5)


# ---------------- build ----------------
func build(quality := "med") -> void:
	if _built:
		return
	var t0 := Time.get_ticks_msec()
	build_road_network()
	_build_terrain(quality)
	_build_roads()
	_build_water()
	_build_props(quality)
	_built = true
	build_ms = Time.get_ticks_msec() - t0


func _build_terrain(quality: String) -> void:
	var root := Node3D.new()
	root.name = "Terrain"
	add_child(root)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.96
	mat.metallic = 0.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	Assets.pbr(mat, "aerial_sand", true, 0.12)
	var q := 80 if quality != "low" else 40
	var step := CHUNK / float(q)
	var tris := 0
	for cz in CHUNKS:
		for cx in CHUNKS:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var ox := -HALF + cx * CHUNK
			var oz := -HALF + cz * CHUNK
			var hs := PackedFloat32Array()
			hs.resize((q + 1) * (q + 1))
			for j in q + 1:
				for i in q + 1:
					var x := ox + i * step
					var z := oz + j * step
					var h := terrain_height(x, z)
					hs[j * (q + 1) + i] = h
					st.set_color(_terrain_color(x, z, h))
					st.set_normal(Vector3.UP)
					st.set_uv(Vector2(float(i) / q * 8.0, float(j) / q * 8.0))
					st.add_vertex(Vector3(x, h, z))
			for j in q:
				for i in q:
					var i0 := j * (q + 1) + i
					var i1 := i0 + 1
					var i2 := i0 + (q + 1)
					var i3 := i2 + 1
					st.add_index(i0); st.add_index(i2); st.add_index(i1)
					st.add_index(i1); st.add_index(i2); st.add_index(i3)
					tris += 2
			st.generate_normals()
			var mi := MeshInstance3D.new()
			mi.mesh = st.commit()
			mi.material_override = mat
			mi.name = "Chunk_%d_%d" % [cx, cz]
			root.add_child(mi)
	stats["chunks"] = CHUNKS * CHUNKS
	stats["tris"] = tris


func _terrain_color(x: float, z: float, h: float) -> Color:
	var infl := road_influence(x, z)
	var p := Vector2(x, z)
	var sand := Color(0.68, 0.51, 0.28)
	var sand_deep := Color(0.54, 0.38, 0.20)
	var city := Color(0.30, 0.30, 0.29)
	var beach := Color(0.74, 0.66, 0.48)
	var rock := Color(0.33, 0.29, 0.26)
	var rock_hi := Color(0.52, 0.48, 0.45)
	var col := sand
	if p.distance_to(CITY_C) < 700.0:
		col = city
	elif z > 760.0:
		col = beach
	var dune_t := clampf((_dune(x, z) - 20.0) / 60.0, 0.0, 1.0)
	col = col.lerp(sand_deep, dune_t * 0.5)
	var mm := _mask(p.distance_to(MOUNT_C), 1250.0)
	if mm > 0.0:
		var rocky := rock.lerp(rock_hi, clampf((h - 120.0) / 220.0, 0.0, 1.0))
		col = col.lerp(rocky, mm)
	if h < SEA_LEVEL + 2.0:
		col = col.lerp(Color(0.62, 0.58, 0.47), 0.55)
	col = col.lerp(Color(0.17, 0.17, 0.18), infl * 0.85)
	var n := detail_n.get_noise_2d(x * 2.0, z * 2.0) * 0.05
	# the PBR texture multiplies this tint, so lift it back up
	return Color(clampf((col.r + n) * 1.85, 0, 1), clampf((col.g + n) * 1.8, 0, 1), clampf((col.b + n) * 1.7, 0, 1))


# ---------------- roads mesh ----------------
func _build_roads() -> void:
	var asphalt := StandardMaterial3D.new()
	asphalt.albedo_color = Color(0.85, 0.85, 0.85)
	asphalt.roughness = 0.9
	Assets.pbr(asphalt, "clean_asphalt")
	asphalt.uv1_scale = Vector3(2.0, 0.35, 1.0)
	asphalt.cull_mode = BaseMaterial3D.CULL_DISABLED
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in road_paths.size():
		_ribbon(st, road_paths[k], road_widths[k], 1.2, 0.0)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = asphalt
	mi.name = "Asphalt"
	add_child(mi)
	_build_kerbs()
	_build_start_line()
	_build_markings()


func _ribbon(st: SurfaceTool, poly: PackedVector2Array, w: float, lift: float, offset: float) -> void:
	var n := poly.size()
	if n < 2:
		return
	for i in n - 1:
		var a := poly[i]
		var b := poly[i + 1]
		var dir := (b - a).normalized()
		var nrm := Vector2(-dir.y, dir.x)
		var al := a + nrm * (offset + w * 0.5)
		var ar := a + nrm * (offset - w * 0.5)
		var bl := b + nrm * (offset + w * 0.5)
		var br := b + nrm * (offset - w * 0.5)
		var v0 := Vector3(al.x, _road_y(al.x, al.y) + lift, al.y)
		var v1 := Vector3(ar.x, _road_y(ar.x, ar.y) + lift, ar.y)
		var v2 := Vector3(bl.x, _road_y(bl.x, bl.y) + lift, bl.y)
		var v3 := Vector3(br.x, _road_y(br.x, br.y) + lift, br.y)
		var uv0 := Vector2(0, float(i) / 2.0)
		var uv1 := Vector2(1, float(i) / 2.0)
		var uv2 := Vector2(0, float(i + 1) / 2.0)
		var uv3 := Vector2(1, float(i + 1) / 2.0)
		for t in [[v0, uv0], [v3, uv3], [v2, uv2], [v0, uv0], [v1, uv1], [v3, uv3]]:
			st.set_normal(Vector3.UP)
			st.set_uv(t[1])
			st.add_vertex(t[0])


func _build_markings() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in road_paths.size():
		var poly: PackedVector2Array = road_paths[k]
		var w: float = road_widths[k]
		if w < 8.0:
			continue
		var centre := Color(0.92, 0.78, 0.24) if k == 0 else Color(0.92, 0.92, 0.90)
		for i in poly.size() - 1:
			var a := poly[i]
			var b := poly[i + 1]
			var dir := (b - a).normalized()
			var nrm := Vector2(-dir.y, dir.x)
			if i % 4 < 2:
				_line_quad(st, a, b, nrm, 0.0, 0.09, centre)
			_line_quad(st, a, b, nrm, w * 0.5 - 0.55, 0.07, Color(0.9, 0.9, 0.88))
			_line_quad(st, a, b, nrm, -(w * 0.5 - 0.55), 0.07, Color(0.9, 0.9, 0.88))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.5
	m.emission_enabled = true
	m.emission = Color(0.25, 0.25, 0.25)
	mi.material_override = m
	mi.name = "Markings"
	add_child(mi)


func _line_quad(st: SurfaceTool, a: Vector2, b: Vector2, nrm: Vector2, off: float, half: float, col: Color) -> void:
	var v0 := Vector3((a + nrm * (off + half)).x, 0.0, (a + nrm * (off + half)).y)
	var v1 := Vector3((a + nrm * (off - half)).x, 0.0, (a + nrm * (off - half)).y)
	var v2 := Vector3((b + nrm * (off + half)).x, 0.0, (b + nrm * (off + half)).y)
	var v3 := Vector3((b + nrm * (off - half)).x, 0.0, (b + nrm * (off - half)).y)
	v0.y = _road_y(v0.x, v0.z) + 1.24
	v1.y = _road_y(v1.x, v1.z) + 1.24
	v2.y = _road_y(v2.x, v2.z) + 1.24
	v3.y = _road_y(v3.x, v3.z) + 1.24
	for t in [[v0, Vector2(0, 0)], [v3, Vector2(1, 1)], [v2, Vector2(0, 1)],
			[v0, Vector2(0, 0)], [v1, Vector2(1, 0)], [v3, Vector2(1, 1)]]:
		st.set_normal(Vector3.UP)
		st.set_color(col)
		st.set_uv(t[1])
		st.add_vertex(t[0])


func _build_kerbs() -> void:
	if track_idx < 0:
		return
	var poly: PackedVector2Array = road_paths[track_idx]
	var w: float = road_widths[track_idx]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		for i in poly.size() - 1:
			var col := Color(0.85, 0.16, 0.14) if int(i / 2.0) % 2 == 0 else Color(0.92, 0.92, 0.92)
			var prev: Vector2 = poly[maxi(0, i - 1)]
			var nxt: Vector2 = poly[mini(poly.size() - 1, i + 2)]
			var dir := (nxt - prev).normalized()
			var nrm := Vector2(-dir.y, dir.x)
			var a := poly[i] + nrm * side * (w * 0.5 + 0.7)
			var b := poly[i + 1] + nrm * side * (w * 0.5 + 0.7)
			var a2 := poly[i] + nrm * side * (w * 0.5 - 0.6)
			var b2 := poly[i + 1] + nrm * side * (w * 0.5 - 0.6)
			_flat_quad(st, a, b, b2, a2, col, 0.32)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.8
	mi.material_override = m
	mi.name = "Kerbs"
	add_child(mi)


func _flat_quad(st: SurfaceTool, a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color, lift: float) -> void:
	var va := Vector3(a.x, _road_y(a.x, a.y) + lift, a.y)
	var vb := Vector3(b.x, _road_y(b.x, b.y) + lift, b.y)
	var vc := Vector3(c.x, _road_y(c.x, c.y) + lift, c.y)
	var vd := Vector3(d.x, _road_y(d.x, d.y) + lift, d.y)
	st.set_normal(Vector3.UP); st.set_color(col); st.set_uv(Vector2(0, 0)); st.add_vertex(va)
	st.set_normal(Vector3.UP); st.set_color(col); st.set_uv(Vector2(0, 0)); st.add_vertex(vb)
	st.set_normal(Vector3.UP); st.set_color(col); st.set_uv(Vector2(0, 0)); st.add_vertex(vc)
	st.set_normal(Vector3.UP); st.set_color(col); st.set_uv(Vector2(0, 0)); st.add_vertex(va)
	st.set_normal(Vector3.UP); st.set_color(col); st.set_uv(Vector2(0, 0)); st.add_vertex(vc)
	st.set_normal(Vector3.UP); st.set_color(col); st.set_uv(Vector2(0, 0)); st.add_vertex(vd)


func _build_start_line() -> void:
	if track_idx < 0:
		return
	var p := find_road_point(track_idx, 0.0)
	var d := road_direction(track_idx, 0.0)
	var side := Vector3(d.z, 0, -d.x)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := 18.0
	var pts := [p + side * (w * 0.5), p - side * (w * 0.5), p - side * (w * 0.5) + d * 3.0, p + side * (w * 0.5) + d * 3.0]
	for v in [pts[0], pts[1], pts[2], pts[0], pts[2], pts[3]]:
		st.set_normal(Vector3.UP); st.set_uv(Vector2(0, 0)); st.add_vertex(v + Vector3(0, 0.05, 0))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.95, 0.95, 0.95)
	m.emission_enabled = true
	m.emission = Color(0.3, 0.3, 0.3)
	mi.material_override = m
	mi.name = "StartLine"
	add_child(mi)


func _build_water() -> void:
	var water := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(SIZE * 2.4, SIZE * 2.4)
	water.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.045, 0.20, 0.34)
	m.metallic = 0.2
	m.roughness = 0.06
	m.specular = 0.9
	water.material_override = m
	water.position.y = SEA_LEVEL
	water.name = "Sea"
	add_child(water)


# ---------------- primitive helpers ----------------
func _box(st: SurfaceTool, c: Vector3, s: Vector3, uvs := 6.0, col := Color(1, 1, 1)) -> void:
	var hx := s.x * 0.5
	var hy := s.y * 0.5
	var hz := s.z * 0.5
	var faces := [
		[Vector3(0, 0, 1), Vector3(-hx, -hy, hz), Vector3(hx, -hy, hz), Vector3(hx, hy, hz), Vector3(-hx, hy, hz)],
		[Vector3(0, 0, -1), Vector3(hx, -hy, -hz), Vector3(-hx, -hy, -hz), Vector3(-hx, hy, -hz), Vector3(hx, hy, -hz)],
		[Vector3(1, 0, 0), Vector3(hx, -hy, hz), Vector3(hx, -hy, -hz), Vector3(hx, hy, -hz), Vector3(hx, hy, hz)],
		[Vector3(-1, 0, 0), Vector3(-hx, -hy, -hz), Vector3(-hx, -hy, hz), Vector3(-hx, hy, hz), Vector3(-hx, hy, -hz)],
		[Vector3(0, 1, 0), Vector3(-hx, hy, hz), Vector3(hx, hy, hz), Vector3(hx, hy, -hz), Vector3(-hx, hy, -hz)],
		[Vector3(0, -1, 0), Vector3(-hx, -hy, -hz), Vector3(hx, -hy, -hz), Vector3(hx, -hy, hz), Vector3(-hx, -hy, hz)],
	]
	for f in faces:
		var n: Vector3 = f[0]
		var p0: Vector3 = f[1]
		var p1: Vector3 = f[2]
		var p2: Vector3 = f[3]
		var p3: Vector3 = f[4]
		var uw := maxf(0.1, (p1 - p0).length()) / uvs
		var uh := maxf(0.1, (p3 - p0).length()) / uvs
		for tri in [[p0, Vector2(0, 0)], [p1, Vector2(uw, 0)], [p2, Vector2(uw, uh)],
				[p0, Vector2(0, 0)], [p2, Vector2(uw, uh)], [p3, Vector2(0, uh)]]:
			st.set_normal(n)
			st.set_color(col)
			st.set_uv(tri[1])
			st.add_vertex(c + tri[0])


func _cyl(st: SurfaceTool, c: Vector3, radius: float, height: float, segs := 12, col := Color(1, 1, 1)) -> void:
	var y0 := -height * 0.5
	var y1 := height * 0.5
	for i in segs:
		var a0 := TAU * float(i) / segs
		var a1 := TAU * float(i + 1) / segs
		var p0 := Vector3(cos(a0) * radius, y0, sin(a0) * radius)
		var p1 := Vector3(cos(a1) * radius, y0, sin(a1) * radius)
		var p2 := Vector3(cos(a1) * radius, y1, sin(a1) * radius)
		var p3 := Vector3(cos(a0) * radius, y1, sin(a0) * radius)
		var n0 := Vector3(cos(a0), 0, sin(a0))
		var n1 := Vector3(cos(a1), 0, sin(a1))
		for tri in [[p0, n0], [p1, n1], [p2, n1], [p0, n0], [p2, n1], [p3, n0]]:
			st.set_normal(tri[1])
			st.set_color(col)
			st.set_uv(Vector2(float(i) / segs * 3.0, 0.0))
			st.add_vertex(c + tri[0])


func _cone(st: SurfaceTool, c: Vector3, radius: float, height: float, segs := 8, col := Color(1, 1, 1)) -> void:
	var apex := c + Vector3(0, height, 0)
	for i in segs:
		var a0 := TAU * float(i) / segs
		var a1 := TAU * float(i + 1) / segs
		var p0 := c + Vector3(cos(a0) * radius, 0, sin(a0) * radius)
		var p1 := c + Vector3(cos(a1) * radius, 0, sin(a1) * radius)
		var n0 := Vector3(cos(a0), 0.4, sin(a0)).normalized()
		var n1 := Vector3(cos(a1), 0.4, sin(a1)).normalized()
		for tri in [[p0, n0], [p1, n1], [apex, Vector3.UP]]:
			st.set_normal(tri[1])
			st.set_color(col)
			st.set_uv(Vector2(0, 0))
			st.add_vertex(tri[0])
		for tri in [[p0, Vector3.UP], [p1, Vector3.UP], [c, Vector3.DOWN]]:
			st.set_normal(tri[1])
			st.set_color(col)
			st.set_uv(Vector2(0, 0))
			st.add_vertex(tri[0])


func _mesh_from(fn: Callable) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	fn.call(st)
	return st.commit()


func _add_mm(mesh: Mesh, mat: Material, xfs: Array, cols: Array, name := "MM") -> void:
	if xfs.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
		mm.set_instance_color(i, cols[i] if i < cols.size() else Color.WHITE)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.name = name
	mmi.visibility_range_end = 1400.0 if name.begins_with("City") else 900.0
	mmi.visibility_range_end_margin = 120.0
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	_prop_root.add_child(mmi)


# ---------------- props ----------------
func _build_props(quality: String) -> void:
	_prop_root = Node3D.new()
	_prop_root.name = "Props"
	add_child(_prop_root)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261227
	_build_city(rng, quality)
	_build_lights(rng)
	_build_rocks(rng, quality)
	_build_trees(rng, quality)
	_build_stations(rng)
	_build_models(rng, quality)
	_build_track_side(rng)


func _facade_mat(tex: Texture2D, col: Color, emission: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.albedo_texture = tex
	m.roughness = 0.55
	m.metallic = 0.25
	if emission > 0.0:
		m.emission_enabled = true
		m.emission_texture = tex
		m.emission_energy_multiplier = emission
	return m


func _bld_setback() -> ArrayMesh:
	return _mesh_from(func(st: SurfaceTool) -> void:
		_box(st, Vector3(0, 0.275, 0), Vector3(1.0, 0.55, 1.0), 6.0)
		_box(st, Vector3(0, 0.70, 0), Vector3(0.72, 0.30, 0.72), 6.0)
		_box(st, Vector3(0, 0.885, 0), Vector3(0.42, 0.07, 0.42), 6.0))


func _bld_tiers() -> ArrayMesh:
	return _mesh_from(func(st: SurfaceTool) -> void:
		_box(st, Vector3(0, 0.20, 0), Vector3(1.0, 0.40, 1.0), 6.0)
		_box(st, Vector3(0, 0.50, 0), Vector3(0.80, 0.20, 0.80), 6.0)
		_box(st, Vector3(0, 0.72, 0), Vector3(0.58, 0.24, 0.58), 6.0)
		_box(st, Vector3(0.0, 0.87, 0.0), Vector3(0.20, 0.06, 0.20), 6.0))


func _bld_lshape() -> ArrayMesh:
	return _mesh_from(func(st: SurfaceTool) -> void:
		_box(st, Vector3(-0.25, 0.35, 0), Vector3(0.5, 0.70, 1.0), 6.0)
		_box(st, Vector3(0.25, 0.25, 0.25), Vector3(0.5, 0.50, 0.5), 6.0))


func _bld_slab() -> ArrayMesh:
	return _mesh_from(func(st: SurfaceTool) -> void:
		_box(st, Vector3(0, 0.5, 0), Vector3(1.0, 1.0, 1.0), 5.0))


func _bld_round() -> ArrayMesh:
	return _mesh_from(func(st: SurfaceTool) -> void:
		_cyl(st, Vector3(0, 0.5, 0), 0.5, 1.0, 14)
		_cyl(st, Vector3(0, 1.03, 0), 0.28, 0.06, 10))


func _bld_tower() -> ArrayMesh:
	return _mesh_from(func(st: SurfaceTool) -> void:
		_box(st, Vector3(0, 0.42, 0), Vector3(0.85, 0.84, 0.85), 6.0)
		_box(st, Vector3(0, 0.90, 0), Vector3(0.60, 0.12, 0.60), 6.0)
		_box(st, Vector3(0, 1.04, 0), Vector3(0.18, 0.16, 0.18), 4.0))


func _build_city(rng: RandomNumberGenerator, quality: String) -> void:
	var glass := _facade_mat(GameTextures.windows(), Color(0.62, 0.66, 0.72), 1.1)
	var glass2 := _facade_mat(GameTextures.windows(), Color(0.42, 0.48, 0.58), 0.8)
	var conc := _facade_mat(GameTextures.concrete(), Color(0.85, 0.84, 0.80), 0.0)
	Assets.pbr(conc, "concrete_floor_02", true, 0.35)
	var meshes := [_bld_slab(), _bld_setback(), _bld_tiers(), _bld_lshape(), _bld_round(), _bld_tower()]
	var mats := [conc, glass, glass2, conc, glass2, glass]
	var xfs: Array = []
	var cols: Array = []
	for m in 6:
		xfs.append([])
		cols.append([])
	var taken := {}
	var budget := 300 if quality != "low" else 150
	var placed := 0
	var guard := 0
	while placed < budget and guard < budget * 40:
		guard += 1
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 720.0
		var x := CITY_C.x + cos(a) * r * 1.12
		var z := CITY_C.y + sin(a) * r
		if absf(x) > HALF - 120 or absf(z) > HALF - 120:
			continue
		if road_influence(x, z) > 0.03:
			continue
		var key := Vector2i(int(x / 42.0), int(z / 42.0))
		var ok := true
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var k := Vector2i(key.x + dx, key.y + dz)
				if taken.has(k):
					for o in taken[k]:
						if Vector2(x, z).distance_to(o) < 38.0:
							ok = false
							break
				if not ok:
					break
			if not ok:
				break
		if not ok:
			continue
		if not taken.has(key):
			taken[key] = []
		taken[key].append(Vector2(x, z))
		var v := rng.randi_range(0, 5)
		var w := rng.randf_range(16.0, 34.0)
		var d := rng.randf_range(16.0, 34.0)
		var hh := rng.randf_range(12.0, 34.0) + (1.0 - r / 760.0) * rng.randf_range(20.0, 78.0)
		if v == 4:
			w = rng.randf_range(14.0, 24.0)
			d = w
		if v == 5:
			hh *= 1.25
		var y := height_at(x, z) - 1.0
		var basis := Basis(Vector3.UP, rng.randf_range(-0.35, 0.35)).scaled(Vector3(w, hh, d))
		xfs[v].append(Transform3D(basis, Vector3(x, y, z)))
		var pal: Array = [Color(0.88, 0.86, 0.82), Color(0.66, 0.58, 0.48), Color(0.46, 0.50, 0.56),
				Color(0.52, 0.34, 0.26), Color(0.30, 0.34, 0.40), Color(0.72, 0.68, 0.60),
				Color(0.40, 0.46, 0.44)]
		var pc: Color = pal[rng.randi_range(0, pal.size() - 1)]
		var jitter := rng.randf_range(0.85, 1.12)
		cols[v].append(Color(clampf(pc.r * jitter, 0, 1), clampf(pc.g * jitter, 0, 1), clampf(pc.b * jitter, 0, 1)))
		placed += 1
	for i in 6:
		_add_mm(meshes[i], mats[i], xfs[i], cols[i], "City_%d" % i)
	stats["props"] += placed


func _build_lights(rng: RandomNumberGenerator) -> void:
	var pole := _mesh_from(func(st: SurfaceTool) -> void:
		_cyl(st, Vector3(0, 4.5, 0), 0.16, 9.0, 6)
		_box(st, Vector3(0.6, 8.9, 0), Vector3(1.4, 0.22, 0.5), 2.0))
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.22, 0.23, 0.25)
	pm.roughness = 0.7
	var xfs: Array = []
	var cols: Array = []
	for k: int in [4, 5, 6, 7, 8, 9, 10, 11, 12, 13]:
		var poly: PackedVector2Array = road_paths[k]
		var rw: float = road_widths[k]
		var step := maxi(1, int(poly.size() / 14))
		for i in range(0, poly.size() - 1, step):
			var p := poly[i]
			var nxt := poly[mini(poly.size() - 1, i + 2)]
			var dir := (nxt - p).normalized()
			var nrm := Vector2(-dir.y, dir.x)
			for side: float in [-1.0, 1.0]:
				var q := p + nrm * side * (rw * 0.5 + 3.5)
				var y := road_height(q.x, q.y)
				xfs.append(Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.y)), Vector3(q.x, y, q.y)))
				cols.append(Color(1, 1, 1))
	_add_mm(pole, pm, xfs, cols, "StreetLights")
	stats["props"] += xfs.size()


func _build_rocks(rng: RandomNumberGenerator, quality: String) -> void:
	var rock := SphereMesh.new()
	rock.radius = 1.0
	rock.height = 2.0
	rock.radial_segments = 7
	rock.rings = 4
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(0.95, 0.92, 0.88)
	rm.roughness = 0.95
	Assets.pbr(rm, "aerial_rocks_02", true, 0.25)
	var xfs: Array = []
	var cols: Array = []
	var count := 1400 if quality != "low" else 600
	var guard := 0
	while xfs.size() < count and guard < count * 12:
		guard += 1
		var x := rng.randf_range(-HALF + 80, HALF - 80)
		var z := rng.randf_range(-HALF + 80, HALF - 80)
		var p := Vector2(x, z)
		var in_mount := p.distance_to(MOUNT_C) < 1250.0
		var in_desert := p.distance_to(DESERT_C) < 1500.0
		if not in_mount and not in_desert:
			continue
		if road_influence(x, z) > 0.02:
			continue
		var h := height_at(x, z)
		if h < SEA_LEVEL + 1.0:
			continue
		var s := rng.randf_range(1.4, 6.0)
		if in_mount:
			s = rng.randf_range(2.5, 14.0)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.5, 1.5), s * rng.randf_range(0.7, 1.3)))
		xfs.append(Transform3D(basis, Vector3(x, h - s * 0.3, z)))
		cols.append(Color.from_hsv(0.08, rng.randf_range(0.05, 0.2), rng.randf_range(0.6, 1.0)))
	_add_mm(rock, rm, xfs, cols, "Rocks")
	stats["props"] += xfs.size()


func _build_trees(rng: RandomNumberGenerator, quality: String) -> void:
	var trunk := _mesh_from(func(st: SurfaceTool) -> void:
		_cyl(st, Vector3(0, 3.0, 0), 0.42, 6.0, 6))
	var leaves := _mesh_from(func(st: SurfaceTool) -> void:
		_cone(st, Vector3(0, 0.2, 0), 3.1, 4.2, 7, Color(0.13, 0.34, 0.16))
		_cone(st, Vector3(0, 2.4, 0), 2.4, 3.6, 7, Color(0.18, 0.44, 0.20))
		_cone(st, Vector3(0, 4.4, 0), 1.6, 3.0, 7, Color(0.22, 0.52, 0.24)))
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color(0.27, 0.21, 0.14)
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color(1, 1, 1)
	lm.vertex_color_use_as_albedo = true
	lm.roughness = 0.9
	var tx: Array = []
	var lx: Array = []
	var lc: Array = []
	var count := 260 if quality != "low" else 110
	var guard := 0
	while tx.size() < count and guard < count * 25:
		guard += 1
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 900.0
		var x := COAST_C.x + cos(a) * r
		var z := COAST_C.y + sin(a) * r * 0.9
		if absf(x) > HALF - 60 or absf(z) > HALF - 60:
			continue
		if road_influence(x, z) > 0.02:
			continue
		var h := height_at(x, z)
		if h < SEA_LEVEL + 1.2 or h > 45.0:
			continue
		var s := rng.randf_range(0.8, 1.6)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s))
		tx.append(Transform3D(b, Vector3(x, h, z)))
		lx.append(Transform3D(b, Vector3(x, h + 6.2 * s, z)))
		lc.append(Color(1, 1, 1))
	_add_mm(trunk, tm, tx, [], "Trunks")
	_add_mm(leaves, lm, lx, lc, "Leaves")
	stats["props"] += tx.size() * 2


func _load_model(name: String) -> Mesh:
	var ps: PackedScene = load("res://models/%s/%s_1k.gltf" % [name, name])
	if ps == null:
		return null
	var inst := ps.instantiate()
	var found: Mesh = null
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh:
			found = mi.mesh
			break
	inst.free()
	return found


func _build_models(rng: RandomNumberGenerator, quality: String) -> void:
	var hero := _load_model("namaqualand_rocks_01")
	var boulder := _load_model("moon_rock_04")
	var spots := 0
	if hero:
		for i in (2 if quality != "low" else 1):
			var p := _pick_ground(rng, MOUNT_C, 1100.0)
			if p == Vector3.ZERO:
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = hero
			mi.position = p
			mi.rotation.y = rng.randf() * TAU
			mi.scale = Vector3.ONE * rng.randf_range(22.0, 34.0)
			mi.visibility_range_end = 1600.0
			_prop_root.add_child(mi)
			spots += 1
	if boulder:
		var n := 8 if quality != "low" else 4
		for i in n:
			var p := _pick_ground(rng, DESERT_C, 1300.0)
			if p == Vector3.ZERO:
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = boulder
			mi.position = p
			mi.rotation.y = rng.randf() * TAU
			mi.scale = Vector3.ONE * rng.randf_range(9.0, 16.0)
			mi.visibility_range_end = 700.0
			mi.visibility_range_end_margin = 80.0
			_prop_root.add_child(mi)
			spots += 1
	stats["props"] += spots


func _pick_ground(rng: RandomNumberGenerator, centre: Vector2, radius: float) -> Vector3:
	for attempt in 40:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * radius
		var x := centre.x + cos(a) * r
		var z := centre.y + sin(a) * r
		if absf(x) > HALF - 150 or absf(z) > HALF - 150:
			continue
		if road_influence(x, z) > 0.02:
			continue
		var h := height_at(x, z)
		if h < SEA_LEVEL + 2.0:
			continue
		return Vector3(x, h - 0.6, z)
	return Vector3.ZERO


func _build_stations(_rng: RandomNumberGenerator) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var spots := [[0, 0.30], [0, 0.72], [3, 0.45]]
	for s in spots:
		var p := find_road_point(s[0], s[1])
		var d := road_direction(s[0], s[1])
		var side := Vector3(d.z, 0, -d.x)
		var o: Vector3 = p + side * (road_widths[s[0]] * 0.5 + 12.0)
		var rot := Basis(Vector3.UP, atan2(d.x, d.z))
		var col := Color(0.85, 0.85, 0.86)
		_box(st, o + rot * Vector3(0, 6.0, 0), Vector3(22.0, 0.8, 14.0), 4.0, Color(0.9, 0.88, 0.85))
		for c in [Vector3(-9, 3, -5), Vector3(9, 3, -5), Vector3(-9, 3, 5), Vector3(9, 3, 5)]:
			_box(st, o + rot * c, Vector3(0.6, 6.0, 0.6), 2.0, col)
		_box(st, o + rot * Vector3(-4, 1.0, 0), Vector3(1.4, 2.0, 0.9), 2.0, Color(0.82, 0.2, 0.18))
		_box(st, o + rot * Vector3(4, 1.0, 0), Vector3(1.4, 2.0, 0.9), 2.0, Color(0.82, 0.2, 0.18))
		_box(st, o + rot * Vector3(0, 1.6, -8), Vector3(6.0, 3.2, 0.6), 2.0, Color(0.15, 0.55, 0.75))
		_box(st, o + rot * Vector3(0, 3.6, -8), Vector3(7.0, 1.2, 0.9), 2.0, Color(0.95, 0.95, 0.95))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.6
	mi.material_override = m
	mi.name = "FuelStations"
	_prop_root.add_child(mi)
	stats["props"] += 3


func _build_track_side(_rng: RandomNumberGenerator) -> void:
	if track_idx < 0:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var t := 0.0
	while t < 1.0:
		var p := find_road_point(track_idx, t)
		var d := road_direction(track_idx, t)
		var side := Vector3(d.z, 0, -d.x)
		var rot := Basis(Vector3.UP, atan2(d.x, d.z))
		var base: Vector3 = p + side * 22.0
		# stepped grandstand with roof
		for step in 5:
			_box(st, base + rot * Vector3(0, 0.6 + step * 1.2, -step * 2.6),
					Vector3(26.0, 1.2, 2.6), 4.0, Color(0.72, 0.72, 0.74))
		for c in [Vector3(-12, 4.0, -6), Vector3(12, 4.0, -6), Vector3(-12, 4.0, -16), Vector3(12, 4.0, -16)]:
			_box(st, base + rot * c, Vector3(0.7, 8.0, 0.7), 2.0, Color(0.4, 0.4, 0.42))
		_box(st, base + rot * Vector3(0, 8.4, -11), Vector3(28.0, 0.6, 22.0), 4.0, Color(0.55, 0.56, 0.6))
		t += 0.24
	# pit building on the main straight
	var pp := find_road_point(track_idx, 0.0)
	var pd := road_direction(track_idx, 0.0)
	var pside := Vector3(pd.z, 0, -pd.x)
	var prot := Basis(Vector3.UP, atan2(pd.x, pd.z))
	var pb: Vector3 = pp - pside * 24.0
	_box(st, pb + prot * Vector3(0, 5.0, 0), Vector3(60.0, 10.0, 14.0), 6.0, Color(0.8, 0.8, 0.82))
	_box(st, pb + prot * Vector3(0, 10.6, 0), Vector3(62.0, 1.2, 16.0), 4.0, Color(0.3, 0.32, 0.36))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.7
	mi.material_override = m
	mi.name = "TrackSide"
	_prop_root.add_child(mi)
	stats["props"] += 5


# ---------------- queries ----------------
func is_water(x: float, z: float) -> bool:
	return height_at(x, z) < SEA_LEVEL + 0.3


func find_road_point(idx: int, t: float) -> Vector3:
	var poly: PackedVector2Array = road_paths[idx]
	var i := clampi(int(t * (poly.size() - 1)), 0, poly.size() - 1)
	var p := poly[i]
	return Vector3(p.x, road_height(p.x, p.y) + 0.5, p.y)


func road_direction(idx: int, t: float) -> Vector3:
	var poly: PackedVector2Array = road_paths[idx]
	var i := clampi(int(t * (poly.size() - 1)), 0, poly.size() - 2)
	var a := poly[i]
	var b := poly[i + 1]
	return Vector3(b.x - a.x, 0, b.y - a.y).normalized()


func stats_line() -> String:
	return "chunks=%d tris=%d props=%d roads=%d build_ms=%d" % [
		stats["chunks"], stats["tris"], stats["props"], road_paths.size(), build_ms]
````

## scripts/world.gd.uid

````
uid://bs56kj7b2plwy
````

## scripts/world_main.gd

````gdscript
extends Node3D
## Free-drive scene: open world, player car, chase camera, menu.

const COLORS := [Color(1.0, 0.54, 0.12), Color(0.23, 0.82, 1.0), Color(0.85, 0.23, 0.29), Color(0.95, 0.88, 0.29)]

var world: World
var car: Car
var cam: Camera3D
var hud: CanvasLayer
var speed_label: Label
var region_label: Label
var hint_label: Label
var menu: Control
var cam_mode := 0
var state := 3           # 3 menu, 1 driving
var menu_t := 0.0
var sim_time := 0.0
var acc := 0.0
var test_mode := false
var shot_mode := false
var tracks_mode := false
var sync_steps := 0
var sync_frames := 0
var map_mode := false
var perf_label: Label
var settings: Control
var perf_t := 0.0
var dust: CPUParticles3D
var skid_pool: Array = []
var skid_age: Array = []
var skid_i := 0
var skid_last := Vector3.ZERO
var skid_root: Node3D
var freecam := Vector3.ZERO
var freecam_look := Vector3.ZERO
var topdown_mode := false
var map_saved := false
var shot_i := 0
var shot_t := 0.0
var max_speed := 0.0
var distance := 0.0
var last_pos := Vector3.ZERO
var start_pos := Vector3.ZERO
var road_t := 0.05
var regions_seen := {}


func _ready() -> void:
	test_mode = "--test" in OS.get_cmdline_user_args()
	shot_mode = "--shot" in OS.get_cmdline_user_args()
	tracks_mode = "--tracks" in OS.get_cmdline_user_args()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tracksync="):
			sync_steps = int(a.substr(12))
	if tracks_mode:
		test_mode = true
		road_t = 0.02
	map_mode = "--map" in OS.get_cmdline_user_args()
	topdown_mode = "--topdown" in OS.get_cmdline_user_args()
	_build_env()
	world = World.new()
	add_child(world)
	var q: String = GS.quality
	if test_mode or shot_mode or map_mode:
		q = "med"
	world.build(q)
	_build_car()
	_build_camera()
	_build_hud()
	if sync_steps > 0:
		test_mode = true
		state = 1
		shot_mode = true
	if test_mode or shot_mode or map_mode or topdown_mode:
		state = 1
	if topdown_mode:
		hud.visible = false
	if sync_steps > 0:
		for i in sync_steps:
			if i % 100 == 0:
				printerr("SYNCPROG %d km=%.3f" % [i, distance])
			_step(1.0 / 120.0)
			sim_time += 1.0 / 120.0
		var sf := Vector3(sin(car.yaw), 0, cos(car.yaw))
		freecam = car.pos - sf * 17.0 + Vector3(0.0, 7.0, 0.0)
		freecam_look = car.pos - sf * 6.0
		print("SYNC steps=%d km=%.2f kmh=%.1f tracks=%d" % [sync_steps, distance / 1000.0, car.kmh(), _visible_skids()])
	elif shot_mode:
		_place_shot(0)
	else:
		_build_menu()
	_snap_camera()
	if "--noterrain" in OS.get_cmdline_user_args():
		world.get_node("Terrain").visible = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cam="):
			var cp: PackedStringArray = a.substr(6).split(",")
			if cp.size() >= 6:
				freecam = Vector3(float(cp[0]), float(cp[1]), float(cp[2]))
				freecam_look = Vector3(float(cp[3]), float(cp[4]), float(cp[5]))
		if a.begins_with("--at="):
			var parts: PackedStringArray = a.substr(5).split(",")
			if parts.size() >= 3:
				car.pos = Vector3(float(parts[0]), 0.0, float(parts[1]))
				car.pos.y = world.height_at(car.pos.x, car.pos.z)
				car.yaw = float(parts[2])
				last_pos = car.pos
				_snap_camera()
	print("WORLD: " + world.stats_line())


func _build_env() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var pano: Texture2D = Assets.tex("sky_sky.jpg")
	if pano:
		var pm := PanoramaSkyMaterial.new()
		pm.panorama = pano
		pm.energy_multiplier = 0.85
		sky.sky_material = pm
	else:
		var sm := ProceduralSkyMaterial.new()
		sm.sky_top_color = Color(0.16, 0.36, 0.74)
		sm.sky_horizon_color = Color(0.68, 0.78, 0.88)
		sm.sky_curve = 0.13
		sm.ground_bottom_color = Color(0.18, 0.15, 0.12)
		sm.ground_horizon_color = Color(0.55, 0.50, 0.42)
		sm.sun_angle_max = 22.0
		sm.sun_curve = 0.08
		sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.85
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled = true
	env.fog_light_color = Color(0.72, 0.78, 0.86)
	env.fog_density = 0.00055
	env.fog_aerial_perspective = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.78
	env.tonemap_white = 1.4
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-42, -125, 0)
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.light_energy = 1.25
	sun.shadow_enabled = GS.quality != "low"
	sun.directional_shadow_max_distance = 240.0
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.6
	add_child(sun)


func _build_car() -> void:
	car = Car.new()
	car.car_color = COLORS[0]
	car.build_visual()
	add_child(car)
	var p := world.find_road_point(0, 0.05)
	car.reset_at(p, 0.0)
	var dir := world.road_direction(0, 0.05)
	car.yaw = atan2(dir.x, dir.z)
	car.pos.y = world.height_at(p.x, p.z)
	start_pos = car.pos
	last_pos = car.pos

	dust = CPUParticles3D.new()
	dust.amount = 40
	dust.lifetime = 1.3
	dust.local_coords = false
	dust.emitting = false
	dust.direction = Vector3(0, 1, 0)
	dust.spread = 42.0
	dust.initial_velocity_min = 1.2
	dust.initial_velocity_max = 3.8
	dust.gravity = Vector3(0, -1.4, 0)
	dust.scale_amount_min = 0.8
	dust.scale_amount_max = 2.2
	dust.color = Color(0.80, 0.68, 0.46, 0.5)
	var quad := QuadMesh.new()
	quad.size = Vector2(1.1, 1.1)
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	dm.vertex_color_use_as_albedo = true
	dm.albedo_texture = GameTextures.puff()
	dm.albedo_color = Color(1, 1, 1, 0.35)
	dm.billboard_keep_scale = true
	quad.material = dm
	dust.mesh = quad
	dust.position = Vector3(0, 0.35, -2.1)
	car.add_child(dust)

	# tyre tracks: pooled ground quads stamped behind the rear wheels
	skid_root = Node3D.new()
	skid_root.name = "Tracks"
	add_child(skid_root)
	var q := PlaneMesh.new()
	q.size = Vector2(0.34, 0.95)
	for i in 220:
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = Color(0.19, 0.14, 0.10, 0.0)
		mi.material_override = m
		mi.visible = false
		skid_root.add_child(mi)
		skid_pool.append(mi)
		skid_age.append(0.0)


func _build_camera() -> void:
	cam = Camera3D.new()
	cam.fov = 70.0
	cam.near = 0.4
	cam.far = 3000.0
	add_child(cam)


func _snap_camera() -> void:
	var f := Vector3(sin(car.yaw), 0, cos(car.yaw))
	cam.position = Vector3(car.pos.x, car.pos.y + 3.9, car.pos.z) - f * 9.5
	cam.look_at(Vector3(car.pos.x, car.pos.y + 1.3, car.pos.z) + f * 7.5, Vector3.UP)


func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(root)

	speed_label = Label.new()
	speed_label.add_theme_font_size_override("font_size", 58)
	speed_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	speed_label.add_theme_constant_override("outline_size", 8)
	speed_label.position = Vector2(1040, 6)
	speed_label.size = Vector2(216, 70)
	speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(speed_label)

	region_label = Label.new()
	region_label.add_theme_font_size_override("font_size", 22)
	region_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.25))
	region_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	region_label.add_theme_constant_override("outline_size", 6)
	region_label.position = Vector2(24, 18)
	root.add_child(region_label)

	hint_label = Label.new()
	hint_label.add_theme_font_size_override("font_size", 15)
	hint_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	hint_label.position = Vector2(24, 52)
	root.add_child(hint_label)

	# touch controls
	_tbtn(root, "◀", Vector2(26, 596), Vector2(96, 96), "left")
	_tbtn(root, "▶", Vector2(138, 596), Vector2(96, 96), "right")
	_tbtn(root, "GAS", Vector2(1128, 588), Vector2(120, 108), "gas")
	_tbtn(root, "BRK", Vector2(1004, 606), Vector2(110, 88), "brake")
	_tbtn(root, "CAM", Vector2(1090, 20), Vector2(90, 44), "cam")
	_tbtn(root, "SET", Vector2(1000, 20), Vector2(80, 44), "settings")

	perf_label = Label.new()
	perf_label.add_theme_font_size_override("font_size", 15)
	perf_label.add_theme_color_override("font_color", Color(0.65, 0.95, 0.7, 0.9))
	perf_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	perf_label.add_theme_constant_override("outline_size", 4)
	perf_label.position = Vector2(24, 74)
	root.add_child(perf_label)
	_build_settings(root)


var touch := {"left": false, "right": false, "gas": false, "brake": false}


func _tbtn(parent: Control, text: String, at: Vector2, sz: Vector2, key: String) -> void:
	var b := Button.new()
	b.text = text
	b.position = at
	b.size = sz
	b.add_theme_font_size_override("font_size", 22)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.1, 0.5)
	sb.set_corner_radius_all(16)
	sb.set_border_width_all(2)
	sb.border_color = Color(1, 1, 1, 0.16)
	b.add_theme_stylebox_override("normal", sb)
	var sb2 := sb.duplicate()
	sb2.bg_color = Color(1.0, 0.68, 0.18, 0.45)
	b.add_theme_stylebox_override("pressed", sb2)
	b.add_theme_stylebox_override("hover", sb)
	b.focus_mode = Control.FOCUS_NONE
	if key == "cam":
		b.pressed.connect(func() -> void: cycle_camera())
	elif key == "settings":
		b.pressed.connect(func() -> void: toggle_settings())
	else:
		b.button_down.connect(func() -> void: touch[key] = true)
		b.button_up.connect(func() -> void: touch[key] = false)
	parent.add_child(b)


func _build_settings(root: Control) -> void:
	settings = Control.new()
	settings.set_anchors_preset(Control.PRESET_FULL_RECT)
	settings.visible = false
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.04, 0.06, 0.9)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	settings.add_child(bg)

	var t := Label.new()
	t.text = "SETTINGS"
	t.add_theme_font_size_override("font_size", 40)
	t.add_theme_color_override("font_color", Color(1.0, 0.72, 0.25))
	t.position = Vector2(80, 70)
	settings.add_child(t)

	var qh := Label.new()
	qh.text = "GRAPHICS QUALITY"
	qh.add_theme_font_size_override("font_size", 17)
	qh.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	qh.position = Vector2(82, 140)
	settings.add_child(qh)

	var names := [["LOW", "low"], ["MEDIUM", "med"], ["HIGH", "high"]]
	for i in 3:
		var b := Button.new()
		b.text = names[i][0]
		b.position = Vector2(82 + i * 180, 172)
		b.size = Vector2(168, 60)
		b.add_theme_font_size_override("font_size", 22)
		var q: String = names[i][1]
		b.pressed.connect(func() -> void: _set_quality(q))
		settings.add_child(b)

	var info := Label.new()
	info.name = "QInfo"
	info.add_theme_font_size_override("font_size", 15)
	info.add_theme_color_override("font_color", Color(1, 1, 1, 0.65))
	info.position = Vector2(82, 244)
	settings.add_child(info)

	var fh := Button.new()
	fh.text = "FPS COUNTER: ON"
	fh.position = Vector2(82, 300)
	fh.size = Vector2(340, 56)
	fh.add_theme_font_size_override("font_size", 20)
	fh.pressed.connect(func() -> void: _toggle_fps())
	settings.add_child(fh)
	fh.set_meta("kind", "fps")

	var ch := Button.new()
	ch.text = "CAMERA: CHASE"
	ch.position = Vector2(82, 366)
	ch.size = Vector2(340, 56)
	ch.add_theme_font_size_override("font_size", 20)
	ch.pressed.connect(func() -> void: cycle_camera())
	settings.add_child(ch)
	ch.set_meta("kind", "cam")

	var close := Button.new()
	close.text = "CLOSE"
	close.position = Vector2(82, 450)
	close.size = Vector2(200, 56)
	close.add_theme_font_size_override("font_size", 20)
	close.pressed.connect(func() -> void: toggle_settings())
	settings.add_child(close)
	root.add_child(settings)


func toggle_settings() -> void:
	Audio.ui_click()
	settings.visible = not settings.visible
	_refresh_settings()


func _toggle_fps() -> void:
	Audio.ui_click()
	perf_label.visible = not perf_label.visible
	_refresh_settings()


func _refresh_settings() -> void:
	var info: Label = settings.get_node("QInfo")
	info.text = "current: %s   tris: %d   props: %d" % [GS.quality.to_upper(), world.stats["tris"], world.stats["props"]]
	for b in settings.get_children():
		if b is Button and b.has_meta("kind"):
			if b.get_meta("kind") == "fps":
				b.text = "FPS COUNTER: " + ("ON" if perf_label.visible else "OFF")
			elif b.get_meta("kind") == "cam":
				b.text = "CAMERA: " + ["CHASE", "FAR", "HOOD"][cam_mode]


func _set_quality(q: String) -> void:
	Audio.ui_click()
	if q == GS.quality:
		return
	GS.quality = q
	GS.save()
	var sun := get_node_or_null("Sun")
	if sun:
		sun.shadow_enabled = q != "low"
	cam.far = 1400.0 if q == "low" else (2400.0 if q == "med" else 3200.0)
	var pos := car.pos
	var yaw := car.yaw
	world.queue_free()
	world = World.new()
	add_child(world)
	world.build(q)
	car.pos = Vector3(pos.x, world.height_at(pos.x, pos.z), pos.z)
	car.yaw = yaw
	last_pos = car.pos
	print("QUALITY %s tris=%d props=%d draws=%d" % [q, world.stats["tris"], world.stats["props"],
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
	_refresh_settings()


func _build_menu() -> void:
	menu = Control.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.04, 0.06, 0.72)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(bg)

	var t1 := Label.new()
	t1.text = "STREET"
	t1.add_theme_font_size_override("font_size", 96)
	t1.add_theme_color_override("font_color", Color(1.0, 0.72, 0.25))
	t1.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	t1.add_theme_constant_override("outline_size", 10)
	t1.position = Vector2(80, 84)
	menu.add_child(t1)

	var t2 := Label.new()
	t2.text = "RIVALS"
	t2.add_theme_font_size_override("font_size", 96)
	t2.add_theme_color_override("font_color", Color(1, 1, 1))
	t2.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	t2.add_theme_constant_override("outline_size", 10)
	t2.position = Vector2(80, 160)
	menu.add_child(t2)

	var tag := Label.new()
	tag.text = "OPEN WORLD — DESERT · CITY · COAST"
	tag.add_theme_font_size_override("font_size", 16)
	tag.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	tag.position = Vector2(84, 266)
	menu.add_child(tag)

	var play := Button.new()
	play.text = "DRIVE"
	play.position = Vector2(84, 316)
	play.size = Vector2(300, 74)
	play.add_theme_font_size_override("font_size", 30)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 0.68, 0.18)
	sb.set_corner_radius_all(14)
	play.add_theme_stylebox_override("normal", sb)
	play.add_theme_stylebox_override("pressed", sb)
	play.add_theme_stylebox_override("hover", sb)
	play.add_theme_color_override("font_color", Color(0.12, 0.08, 0.03))
	play.pressed.connect(func() -> void: _on_play())
	menu.add_child(play)

	var hint := Label.new()
	hint.text = "TOUCH: ◀ ▶ to steer, GAS / BRK.  KEYBOARD: WASD / arrows, R reset, C camera."
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.35))
	hint.position = Vector2(84, 420)
	menu.add_child(hint)

	var ver := Label.new()
	ver.text = "v" + GS.version + "  ·  world 4×4 km"
	ver.add_theme_font_size_override("font_size", 12)
	ver.add_theme_color_override("font_color", Color(1, 1, 1, 0.25))
	ver.position = Vector2(1080, 690)
	menu.add_child(ver)

	hud.add_child(menu)


func _on_play() -> void:
	Audio.ui_click()
	menu.visible = false
	state = 1


func cycle_camera() -> void:
	cam_mode = (cam_mode + 1) % 3
	Audio.ui_click()


func _physics_process(delta: float) -> void:
	if state != 1:
		return
	acc += delta
	var steps := 0
	var max_steps := 60 if (tracks_mode or shot_mode) else 8
	while acc >= 1.0 / 120.0 and steps < max_steps:
		acc -= 1.0 / 120.0
		steps += 1
		_step(1.0 / 120.0)
	sim_time += delta


func _read_input() -> Dictionary:
	if test_mode:
		var t := road_t
		var target := world.find_road_point(0, clampf(t + 0.02, 0.0, 1.0))
		var d := Vector2(target.x - car.pos.x, target.z - car.pos.z)
		var desired := atan2(d.x, d.y)
		var diff := wrapf(desired - car.yaw, -PI, PI)
		return {"throttle": 1.0 if absf(diff) < 0.5 else 0.4, "brake": 0.0 if absf(diff) < 0.8 else 0.35, "steer": clampf(diff * 1.8, -1.0, 1.0)}
	var throttle := 0.0
	var brake := 0.0
	var steer := 0.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or touch["gas"]:
		throttle = 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or touch["brake"]:
		brake = 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or touch["left"]:
		steer -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or touch["right"]:
		steer += 1.0
	return {"throttle": throttle, "brake": brake, "steer": steer}


func _step(dt: float) -> void:
	var c := _read_input()
	var f := Vector3(sin(car.yaw), 0, cos(car.yaw))
	var h := world.height_at(car.pos.x, car.pos.z)
	var ahead := world.height_at(car.pos.x + f.x * 3.5, car.pos.z + f.z * 3.5)
	var behind := world.height_at(car.pos.x - f.x * 3.5, car.pos.z - f.z * 3.5)
	var slope := atan2(ahead - behind, 7.0)
	var in_water := h < World.SEA_LEVEL + 0.2
	var grip := 1.0
	if in_water:
		grip = 0.35
	car.update_car(dt, c["throttle"], c["brake"], c["steer"], false, grip)
	# gravity along the slope
	car.v_long -= 9.81 * sin(slope) * dt
	if in_water:
		car.v_long *= 0.94
		car.v_lat *= 0.94
	car.pos.y = world.height_at(car.pos.x, car.pos.z)
	# keep inside the world bounds
	car.pos.x = clampf(car.pos.x, -World.HALF + 60.0, World.HALF - 60.0)
	car.pos.z = clampf(car.pos.z, -World.HALF + 60.0, World.HALF - 60.0)
	# advance the test route
	if test_mode:
		road_t = minf(1.0, road_t + (absf(car.v_long) * dt) / 9000.0)
		regions_seen[world.region_at(car.pos.x, car.pos.z)] = true
	var d := Vector2(car.pos.x - last_pos.x, car.pos.z - last_pos.z).length()
	distance += d
	last_pos = car.pos
	max_speed = maxf(max_speed, absf(car.v_long) * 3.6)
	_skids(dt)


func _process(delta: float) -> void:
	if topdown_mode:
		sim_time += delta
		if sim_time > 1.2 and not map_saved:
			map_saved = true
			world.get_node("Terrain").visible = false
			var rp := world.find_road_point(0, 0.30)
			cam.projection = Camera3D.PROJECTION_ORTHOGONAL
			cam.size = 160.0
			cam.position = Vector3(rp.x, rp.y + 200.0, rp.z + 0.01)
			cam.look_at(Vector3(rp.x, rp.y, rp.z), Vector3.UP)
			await get_tree().process_frame
			await get_tree().process_frame
			var im := get_viewport().get_texture().get_image()
			im.save_png("/tmp/world_topdown.png")
			print("TOPDOWN saved")
			get_tree().quit()
		return
	if map_mode:
		sim_time += delta
		cam.position = Vector3(0, 2400, 0.1)
		cam.look_at(Vector3(0, 0, 0), Vector3.UP)
		cam.fov = 60.0
		if sim_time > 1.6 and not map_saved:
			map_saved = true
			var img := get_viewport().get_texture().get_image()
			img.save_png("/tmp/world_map.png")
			print("MAP saved tris=%d draws=%d" % [world.stats["tris"], int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
			get_tree().quit()
		return
	car.apply_visual()
	car.position.y = car.pos.y
	var f := Vector3(sin(car.yaw), 0, cos(car.yaw))
	var ahead := world.height_at(car.pos.x + f.x * 3.5, car.pos.z + f.z * 3.5)
	var behind := world.height_at(car.pos.x - f.x * 3.5, car.pos.z - f.z * 3.5)
	var right := Vector3(cos(car.yaw), 0, -sin(car.yaw))
	var rl := world.height_at(car.pos.x + right.x * 2.0, car.pos.z + right.z * 2.0)
	var rr := world.height_at(car.pos.x - right.x * 2.0, car.pos.z - right.z * 2.0)
	var slope := atan2(ahead - behind, 7.0)
	var roll_s := atan2(rl - rr, 4.0)
	if car.body:
		car.body.rotation.x = car.pitch - slope
		car.body.rotation.z = car.roll + roll_s

	_skids(0.0)

	if state == 3:
		menu_t += delta
		var ang := menu_t * 0.18
		cam.position = Vector3(car.pos.x + sin(ang) * 12.0, car.pos.y + 4.2, car.pos.z + cos(ang) * 12.0)
		cam.look_at(Vector3(car.pos.x, car.pos.y + 1.1, car.pos.z), Vector3.UP)
		Audio.active = false
		return

	# camera
	if tracks_mode and sim_time > 5.0:
		var tf := Vector3(sin(car.yaw), 0, cos(car.yaw))
		freecam = car.pos - tf * 17.0 + Vector3(0.0, 7.0, 0.0)
		freecam_look = car.pos - tf * 6.0
	if freecam != Vector3.ZERO:
		cam.position = freecam
		cam.look_at(freecam_look, Vector3.UP)
	elif cam_mode == 2:
		cam.position = Vector3(car.pos.x, car.pos.y + 1.2, car.pos.z) + f * 1.3
		cam.look_at(Vector3(car.pos.x, car.pos.y + 1.0, car.pos.z) + f * 24.0, Vector3.UP)
	else:
		var back := 13.5 if cam_mode == 1 else 9.5
		var up := 5.6 if cam_mode == 1 else 3.9
		var desired := Vector3(car.pos.x, car.pos.y + up, car.pos.z) - f * back
		cam.position = cam.position.lerp(desired, 1.0 - exp(-delta * 6.5))
		var look := Vector3(car.pos.x, car.pos.y + 1.4, car.pos.z) + f * 8.0
		cam.look_at(look, Vector3.UP)
	cam.fov = lerpf(cam.fov, 70.0 + minf(14.0, car.speed() * 0.22), minf(1.0, delta * 3.0))

	if dust:
		if shot_mode:
			dust.emitting = true
		else:
			dust.emitting = state == 1 and car.speed() > 14.0 and not world.is_water(car.pos.x, car.pos.z)
	Audio.rpm = clampf(absf(car.v_long) / 55.0, 0.0, 1.0)
	Audio.throttle = _read_input().get("throttle", 0.0)
	Audio.active = state == 1

	perf_t += delta
	if perf_t > 0.25:
		perf_t = 0.0
		if perf_label and perf_label.visible:
			perf_label.text = "FPS %d  |  draws %d  |  tris %dk  |  %s" % [
				Engine.get_frames_per_second(),
				int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
				int(world.stats["tris"] / 1000), GS.quality.to_upper()]

	speed_label.text = str(int(round(car.kmh())))
	region_label.text = _region_name()
	hint_label.text = "%.2f km driven" % (distance / 1000.0)

	if sync_steps > 0:
		sync_frames += 1
		if sync_frames == 4:
			_take_shot()
			get_tree().quit()
		return

	if tracks_mode and sim_time > 5.0 and distance > 70.0:
		print("TRACKS: km=%.2f tracks_visible=%d" % [distance / 1000.0, _visible_skids()])
		_take_shot()
		return

	if test_mode and sim_time > 30.0:
		print("TEST: km=%.2f max_kmh=%.1f regions=%s" % [distance / 1000.0, max_speed, str(regions_seen.keys())])
		get_tree().quit()
		return

	if shot_mode:
		shot_t += delta
		if shot_t > 2.0:
			shot_t = 0.0
			_take_shot()


func _region_name() -> String:
	return world.region_at(car.pos.x, car.pos.z)


const SHOTS := [
	[0, 0.10, "desert"],
	[0, 0.60, "city"],
]


func _place_shot(i: int) -> void:
	var sp = SHOTS[i]
	var idx: int = world.track_idx if int(sp[0]) < 0 else int(sp[0])
	var t: float = float(sp[1])
	var p := world.find_road_point(idx, t)
	car.pos = Vector3(p.x, world.height_at(p.x, p.z), p.z)
	var d := world.road_direction(idx, t)
	car.yaw = atan2(d.x, d.z)
	car.v_long = 0.0
	car.v_lat = 0.0
	last_pos = car.pos
	_snap_camera()


func _take_shot() -> void:
	var img := get_viewport().get_texture().get_image()
	img.save_png("/tmp/world_shot_%d.png" % shot_i)
	print("SHOT %d %s draws=%d fps=%.1f" % [shot_i, SHOTS[mini(shot_i, SHOTS.size() - 1)][2],
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			Engine.get_frames_per_second()])
	shot_i += 1
	if shot_i >= SHOTS.size():
		print("SHOTS done")
		get_tree().quit()
		return
	_place_shot(shot_i)


func _skids(delta: float) -> void:
	var life := 18.0
	for i in skid_pool.size():
		if skid_pool[i].visible:
			skid_age[i] += delta
			var a: float = 1.0 - skid_age[i] / life
			if a <= 0.0:
				skid_pool[i].visible = false
			else:
				var mm: StandardMaterial3D = skid_pool[i].material_override
				mm.albedo_color = Color(0.19, 0.14, 0.10, 0.62 * a)
	if state != 1 and not test_mode:
		return
	if car.speed() < 4.0:
		return
	if world.is_water(car.pos.x, car.pos.z):
		return
	if skid_last != Vector3.ZERO and car.pos.distance_to(skid_last) < 0.40:
		return
	skid_last = car.pos
	var f := Vector3(sin(car.yaw), 0, cos(car.yaw))
	var r := Vector3(cos(car.yaw), 0, -sin(car.yaw))
	var back := car.pos - f * 1.15
	for side: float in [-1.0, 1.0]:
		var p := back + r * (0.78 * side)
		var idx: int = skid_i
		skid_i = (skid_i + 1) % skid_pool.size()
		var mi: MeshInstance3D = skid_pool[idx]
		mi.position = Vector3(p.x, world.height_at(p.x, p.z) + 0.24, p.z)
		mi.rotation = Vector3(0.0, car.yaw, 0.0)
		mi.visible = true
		skid_age[idx] = 0.0


func _visible_skids() -> int:
	var n := 0
	for mi in skid_pool:
		if mi.visible:
			n += 1
	return n
````

## scripts/world_main.gd.uid

````
uid://bp0ft2frrbjo2
````

## textures/aerial_rocks_02_arm.jpg

_binary asset, 50,363 bytes (0.05 MB) — not included here_

## textures/aerial_rocks_02_arm.jpg.import

````ini
[remap]

importer="texture"
type="CompressedTexture2D"
uid="uid://bap6xrm1dowel"
path="res://.godot/imported/aerial_rocks_02_arm.jpg-69586c7d926213a726d0733b57a0ecbf.ctex"
metadata={
"vram_texture": false
}

[deps]

source_file="res://textures/aerial_rocks_02_arm.jpg"
dest_files=["res://.godot/imported/aerial_rocks_02_arm.jpg-69586c7d926213a726d0733b57a0ecbf.ctex"]

[params]

compress/mode=0
compress/high_quality=false
compress/high_quality_mode=0
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
mipmaps/preserve_alpha_test_coverage=false
mipmaps/alpha_test_threshold=0.5
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
````

## textures/aerial_rocks_02_diff.jpg

_binary asset, 95,219 bytes (0.09 MB) — not included here_

## textures/aerial_rocks_02_diff.jpg.import

````ini
[remap]

importer="texture"
type="CompressedTexture2D"
uid="uid://c6vbcbedtcm82"
path="res://.godot/imported/aerial_rocks_02_diff.jpg-70e26ed9372576afdb28000a01f124a8.ctex"
metadata={
"vram_texture": false
}

[deps]

source_file="res://textures/aerial_rocks_02_diff.jpg"
dest_files=["res://.godot/imported/aerial_rocks_02_diff.jpg-70e26ed9372576afdb28000a01f124a8.ctex"]

[params]

compress/mode=0
compress/high_quality=false
compress/high_quality_mode=0
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
mipmaps/preserve_alpha_test_coverage=false
mipmaps/alpha_test_threshold=0.5
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
````

## textures/aerial_rocks_02_nor.jpg

_binary asset, 136,751 bytes (0.13 MB) — not included here_

## textures/aerial_rocks_02_nor.jpg.import

````ini
[remap]

importer="texture"
type="CompressedTexture2D"
uid="uid://bo60tvpka3mti"
path="res://.godot/imported/aerial_rocks_02_nor.jpg-0ee5a5b7ed5e16085ac7c3f735f5c499.ctex"
metadata={
"vram_texture": false
}

[deps]

source_file="res://textures/aerial_rocks_02_nor.jpg"
dest_files=["res://.godot/imported/aerial_rocks_02_nor.jpg-0ee5a5b7ed5e16085ac7c3f735f5c499.ctex"]

[params]

compress/mode=0
compress/high_quality=false
compress/high_quality_mode=0
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
mipmaps/preserve_alpha_test_coverage=false
mipmaps/alpha_test_threshold=0.5
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
````

## textures/aerial_sand_arm.jpg

_binary asset, 45,285 bytes (0.04 MB) — not included here_

## textures/aerial_sand_arm.jpg.import

````ini
[remap]

importer="texture"
type="CompressedTexture2D"
uid="uid://bfhexdjgosklh"
path="res://.godot/imported/aerial_sand_arm.jpg-6a5726f2ac7faa23704cf91ef388d877.ctex"
metadata={
"vram_texture": false
}

[deps]

source_file="res://textures/aerial_sand_arm.jpg"
dest_files=["res://.godot/imported/aerial_sand_arm.jpg-6a5726f2ac7faa23704cf91ef388d877.ctex"]

[params]

compress/mode=0
compress/high_quality=false
compress/high_quality_mode=0
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
mipmaps/preserve_alpha_test_coverage=false
mipmaps/alpha_test_threshold=0.5
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
````

## textures/aerial_sand_diff.jpg

_binary asset, 71,104 bytes (0.07 MB) — not included here_

## textures/aerial_sand_diff.jpg.import

````ini
[remap]

importer="texture"
type="CompressedTexture2D"
uid="uid://qdcxbsnhm7o1"
path="res://.godot/imported/aerial_sand_diff.jpg-06b5555949722c883f1a96097d1adec8.ctex"
metadata={
"vram_texture": false
}

[deps]

source_file="res://textures/aerial_sand_diff.jpg"
dest_files=["res://.godot/imported/aerial_sand_diff.jpg-06b5555949722c883f1a96097d1adec8.ctex"]

[params]

compress/mode=0
compress/high_quality=false
compress/high_quality_mode=0
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
mipmaps/preserve_alpha_test_coverage=false
mipmaps/alpha_test_threshold=0.5
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
````

## textures/aerial_sand_nor.jpg

_binary asset, 100,161 bytes (0.10 MB) — not included here_

## textures/aerial_sand_nor.jpg.import

````ini
[remap]

importer="texture"
type="CompressedTexture2D"
uid="uid://b0tfjrwn0fb72"
path="res://.godot/imported/aerial_sand_nor.jpg-1c013b667c43dce5d685ab59fbfbbf3a.ctex"
metadata={
"vram_texture": false
}

[deps]

source_file="res://textures/aerial_sand_nor.jpg"
dest_files=["res://.godot/imported/aerial_sand_nor.jpg-1c013b667c43dce5d685ab59fbfbbf3a.ctex"]

[params]

compress/mode=0
compress/high_quality=false
compress/high_quality_mode=0
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
mipmaps/preserve_alpha_test_coverage=false
mipmaps/alpha_test_threshold=0.5
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
````

## textures/clean_asphalt_arm.jpg

_binary asset, 20,803 bytes (0.02 MB) — not included here_

## textures/clean_asphalt_arm.jpg.import

````ini
[remap]

importer="texture"
type="CompressedTexture2D"
uid="uid://lvckd4eekjnu"
path="res://.godot/imported/clean_asphalt_arm.jpg-552403244eff2763c2128f6978d207e9.ctex"
metadata={
"vram_texture": false
}

[deps]

source_file="res://textures/clean_asphalt_arm.jpg"
dest_files=["res://.godot/imported/clean_asphalt_arm.jpg-552403244eff2763c2128f6978d207e9.ctex"]

[params]

compress/mode=0
compress/high_quality=false
compress/high_quality_mode=0
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
mipmaps/preserve_alpha_test_coverage=false
mipmaps/alpha_test_threshold=0.5
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
````

## textures/clean_asphalt_diff.jpg

_binary asset, 21,952 bytes (0.02 MB) — not included here_

## textures/clean_asphalt_diff.jpg.import

````ini
[remap]

importer="texture"
type="CompressedTexture2D"
uid="uid://b15cxsv1nf7y1"
path="res://.godot/imported/clean_asphalt_diff.jpg-0adadef49d82efb6de1e2c76e50bcc05.ctex"
metadata={
"vram_texture": false
}

[deps]

source_file="res://textures/clean_asphalt_diff.jpg"
dest_files=["res://.godot/imported/clean_asphalt_diff.jpg-0adadef49d82efb6de1e2c76e50bcc05.ctex"]

[params]

compress/mode=0
compress/high_quality=false
compress/high_quality_mode=0
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
mipmaps/preserve_alpha_test_coverage=false
mipmaps/alpha_test_threshold=0.5
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
````

## textures/clean_asphalt_nor.jpg

_binary asset, 10,422 bytes (0.01 MB) — not included here_

## textures/clean_asphalt_nor.jpg.import

````ini
[remap]

importer="texture"
type="CompressedTexture2D"
uid="uid://dtfthpdrkf0eh"
path="res://.godot/imported/clean_asphalt_nor.jpg-b4706437bb16de041016b40e799a8913.ctex"
metadata={
"vram_texture": false
}

[deps]

source_file="res://textures/clean_asphalt_nor.jpg"
dest_files=["res://.godot/imported/clean_asphalt_nor.jpg-b4706437bb16de041016b40e799a8913.ctex"]

[params]

compress/mode=0
compress/high_quality=false
compress/high_quality_mode=0
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
mipmaps/preserve_alpha_test_coverage=false
mipmaps/alpha_test_threshold=0.5
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
````

## textures/concrete_floor_02_arm.jpg

_binary asset, 26,746 bytes (0.03 MB) — not included here_

## textures/concrete_floor_02_arm.jpg.import

````ini
[remap]

importer="texture"
type="CompressedTexture2D"
uid="uid://rr7ce0q7w23k"
path="res://.godot/imported/concrete_floor_02_arm.jpg-3ea5c76aae894d4ae1e0d304a1e89424.ctex"
metadata={
"vram_texture": false
}

[deps]

source_file="res://textures/concrete_floor_02_arm.jpg"
dest_files=["res://.godot/imported/concrete_floor_02_arm.jpg-3ea5c76aae894d4ae1e0d304a1e89424.ctex"]

[params]

compress/mode=0
compress/high_quality=false
compress/high_quality_mode=0
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
mipmaps/preserve_alpha_test_coverage=false
mipmaps/alpha_test_threshold=0.5
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
````

## textures/concrete_floor_02_diff.jpg

_binary asset, 90,854 bytes (0.09 MB) — not included here_

## textures/concrete_floor_02_diff.jpg.import

````ini
[remap]

importer="texture"
type="CompressedTexture2D"
uid="uid://bi1m5wfy0ya16"
path="res://.godot/imported/concrete_floor_02_diff.jpg-2fef2a333882e635d47dc44a0d40f47f.ctex"
metadata={
"vram_texture": false
}

[deps]

source_file="res://textures/concrete_floor_02_diff.jpg"
dest_files=["res://.godot/imported/concrete_floor_02_diff.jpg-2fef2a333882e635d47dc44a0d40f47f.ctex"]

[params]

compress/mode=0
compress/high_quality=false
compress/high_quality_mode=0
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
mipmaps/preserve_alpha_test_coverage=false
mipmaps/alpha_test_threshold=0.5
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
````

## textures/concrete_floor_02_nor.jpg

_binary asset, 22,881 bytes (0.02 MB) — not included here_

## textures/concrete_floor_02_nor.jpg.import

````ini
[remap]

importer="texture"
type="CompressedTexture2D"
uid="uid://4fbm5e0gmi8m"
path="res://.godot/imported/concrete_floor_02_nor.jpg-fa902b63bd5d6a4d27c0ab01a2ebc92c.ctex"
metadata={
"vram_texture": false
}

[deps]

source_file="res://textures/concrete_floor_02_nor.jpg"
dest_files=["res://.godot/imported/concrete_floor_02_nor.jpg-fa902b63bd5d6a4d27c0ab01a2ebc92c.ctex"]

[params]

compress/mode=0
compress/high_quality=false
compress/high_quality_mode=0
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
mipmaps/preserve_alpha_test_coverage=false
mipmaps/alpha_test_threshold=0.5
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
````

## textures/sky_1k.hdr

_binary file, 1,435,119 bytes — not included here_

## textures/sky_1k.hdr.import

````ini
[remap]

importer="texture"
type="CompressedTexture2D"
uid="uid://bu1sucumxfxll"
path="res://.godot/imported/sky_1k.hdr-11ecbc240fa64962afc8733e47365c23.ctex"
metadata={
"vram_texture": false
}

[deps]

source_file="res://textures/sky_1k.hdr"
dest_files=["res://.godot/imported/sky_1k.hdr-11ecbc240fa64962afc8733e47365c23.ctex"]

[params]

compress/mode=0
compress/high_quality=false
compress/high_quality_mode=0
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
mipmaps/preserve_alpha_test_coverage=false
mipmaps/alpha_test_threshold=0.5
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
````

## textures/sky_sky.jpg

_binary asset, 49,021 bytes (0.05 MB) — not included here_

## textures/sky_sky.jpg.import

````ini
[remap]

importer="texture"
type="CompressedTexture2D"
uid="uid://ciluftgxhwkga"
path="res://.godot/imported/sky_sky.jpg-2881da3e872a9cf48f9ed9be91bc1dda.ctex"
metadata={
"vram_texture": false
}

[deps]

source_file="res://textures/sky_sky.jpg"
dest_files=["res://.godot/imported/sky_sky.jpg-2881da3e872a9cf48f9ed9be91bc1dda.ctex"]

[params]

compress/mode=0
compress/high_quality=false
compress/high_quality_mode=0
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
mipmaps/preserve_alpha_test_coverage=false
mipmaps/alpha_test_threshold=0.5
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
````
