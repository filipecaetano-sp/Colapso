# P0 Lighting — 0.96.7
Preserve Ultra and native textures. Godot 4.6 documentation notes that larger light footprints cost more because more pixels are affected: https://docs.godotengine.org/en/4.6/tutorials/2d/2d_lights_and_shadows.html
Production changes: share room light textures only when both axis gain arrays match byte-for-byte (same input image). Skip redundant light enabled/visibility/shadow writes and zero-energy writes.
Laboratory only: symmetric crop of completely transparent margins with two pixels of padding. No change to center, scale, energy, native texels or shadow-casting lights. Benchmark captures baseline/compact/baseline frames and measures compact source area. Do not ship this technique enabled until results and visual equivalence are inspected. Software-renderer performance does not predict Android FPS.
The 0.96.6 workflow was still running at the time of this incremental commit. No regression test result is claimed yet.
