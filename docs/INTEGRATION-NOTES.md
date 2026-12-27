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
