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
