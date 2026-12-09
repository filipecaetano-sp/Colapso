# COLAPSO — P0 performance acceptance and release gate
Checkpoint: 0.96.8 (0ff5aab). Keep production gameplay, Ultra quality, texture resolution, shadows, lighting, enemy limits, save compatibility and 210 UI textures intact.

## Verified baseline
0.96.5, Android CI run 48256989423, success. Linux software rendering at 1280 x 720, Ultra, fixed scene:
- GL: baseline 64.05 ms, no point lights 26.69 ms, no world and child occluders 8.29 ms.
- Vulkan: baseline 56.16 ms, no point lights 24.61 ms, no world and child occluders 9.22 ms.
- CPU-only simulation with 64 infected: 1.756 ms mean, 2.257 ms p95.
These are diagnostic measurements, not mobile FPS. The world isolation combines geometry and occluders; costs cannot be summed.

## Current build gate
- 0.96.6 run 48272634168: main Android export and verification step succeeded; renderer comparison has completed its step, results still need final log inspection.
- 0.96.7 run 48273160097: cancelled while pending; changes are included in 0.96.8.
- 0.96.8 run 48273663162: queued/pending as of this checkpoint.
CI concurrency group colapso-android allows a running and a pending run. A new push affecting workflow paths can replace the pending run. Do not queue another version just to accumulate unvalidated optimizations.

## Review criteria
1. Inspect individual steps, not just final workflow conclusion (renderer benchmark and Vulkan export are continue-on-error).
2. Require Android APK signature, alignment, archive integrity and 210 compiled UI textures; confirm version and package names.
3. Compare baseline_before and baseline_after in each renderer. Report drift using their mean; if drift exceeds 5%, treat small gains as inconclusive. Compare identical renderer, scene, viewport and actor count. Report milliseconds and p95, not only FPS.
4. 0.96.6: compare without_ground_culling with the production baseline. Check actual considered/submitted command counts.
5. 0.96.7: check exact room-mask dedup accounting and cropped candidate count. If zero candidates, report no evidence of improvement. Compare compact-light captures with both reference captures.
6. 0.96.8: compare partitioned_ground_lab with baseline, command counts, sampled RGB difference and actual captures. Full-frame sample is not a pixel-exact equivalence certificate. Inspect seams, repeat phase, normal/specular appearance and light edge transitions. Keep experiment disabled if differences are unexplained or timing regresses.
7. For changes that become production defaults, require original regression suite and visual captures; test movement across render-cache boundaries and destruction of doors/crates. Do not modify collision, navigation or spawn rules for a rendering optimization.
8. Confirm both real Android packages in the release before presenting download links.

## Next wall/prop optimization, gated on current A/B
In level.gd, _draw_geometry draws room atlas/floors, polygon facilities, identity decals, clutter, walls/angled walls, rubble, props, caches and gates in a deliberate order. Do not reorder these layers to gain batching.
First instrument per-group draw command counts and bounds. Then trial independent spatial CanvasItems for immutable wall-face/detail groups with conservative bounds (including projected and contact shadows). Keep dynamic doors, damage overlays, movable crates and rubble on their existing invalidation path. Preserve texture repeat period, material/CanvasTexture, world shader coordinates, draw order and light masks. Use an explicit reference switch and compare screenshots before enabling. Retain the current renderer if the candidate costs more draw calls or GPU time.
Avoid baking lighting into artwork or removing normal/specular maps merely to reach target FPS.

## Android acceptance
Target 60 FPS (16.67 ms frame budget), not a guarantee. On a physical reference device, use identical mission, graphics tier, renderer, camera and temperature conditions; compare 0, 16 and 64 infected, day/night, interior/exterior, destruction, explosions and prolonged play. Capture frame mean/p95/p99, memory, render draw calls, CPU/GPU time where available. Confirm no missing lamps, shadow pop, texture seams or control latency. A software CI benchmark cannot establish mobile acceptance.
