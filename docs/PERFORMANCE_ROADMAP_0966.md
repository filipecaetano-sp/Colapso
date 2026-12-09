# Performance P0 — 0.96.6
Baseline: 0.96.5, successful Android CI run 48256989423.
Linux software renderer, 1280x720 Ultra, isolated static scene:
- GL baseline 64.05 ms; without point lights 26.69 ms; without world and child occluders 8.29 ms.
- Vulkan baseline 56.16 ms; without point lights 24.61 ms; without world and child occluders 9.22 ms.
- Headless CPU simulation 64 enemies: mean 1.756 ms, p95 2.257 ms.
These measurements are not Android FPS and the isolation effects are not additive.
The world visibility case is coupled with child occluders. No visual quality reductions are authorized.
Change: conservatively cull offscreen road texture strips, markings and zone decals using padded bounds.
Keep polyline joins, original UVs, native textures, ambient, point lights, shadows, weather, collision and navigation.
Add A/B reference and independent ground-layer isolation to the existing benchmark.
Next: inspect the measured A/B results, collect real Android frame timing, and investigate spatial partitioning of lit world draw commands if the point-light bottleneck persists.
Acceptance: existing regression and visual capture suite passes; compare A/B command counts and frame times, confirm no visual pop during movement on Android.
