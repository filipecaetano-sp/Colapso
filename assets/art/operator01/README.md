# Operator 01 — concept validation (not live gameplay)

Source expected: `a_wide_high_resolution_game_asset_sprite_sheet_on.png`, 2079×756 RGB, SHA-256 `2854110279c7178f99641175249c84ced9ef3cc683d0392af5e8eda42b8216a0`.

The extraction uses 22 columns × 8 rows, 176 nonempty RGBA cells of 128×128, output 2816×1024. No source pixels are resampled. Background separation is approximate, with three source-edge contacts. The image bakes the rifle, muzzle flash and body together; some directional poses disagree with their row. Do not activate it as a universal player atlas. Existing separate legs, aim, weapon, equipment and reload sequences remain in place. A production player asset needs independent locomotion and upper-body aim plus weapon-specific layers and timed reload/discharge, matching the eight directional views and monster perspective.

Run `python3 .github/validation/prepare_operator.py` after the source is present. The separate workflow archives the preview and report. It does not certify gameplay integration or publish an APK.

## Runtime preparation (0.63.0)
The actor now exposes separate `operator_aim_row` and `operator_move_row` plus upper/lower animation selectors. Current licensed frames remain active. Weapon timing and transient animation cleanup are tested across all eight weapons. The concept source is still required for inspection; do not certify or activate a fused rifle atlas as a universal player skin.

## Layer diagnostics
After extracting the original preview, run `python3 .github/validation/inspect_operator_layers.py build/operator_preview.png build/operator-review/layers`. Produces 72 lower and 40 upper review cells plus a 64-combination contact sheet and anchors. The split is approximate, rifle remains baked into the upper layer, and cross-direction seams are not production quality. Do not activate these files in gameplay. Source absence now fails the concept workflow explicitly.

## 0.64.0: restricted live carbine prototype
Original source upload confirmed, concept workflow #4 passed. Runtime atlas is generated under assets/art/operator_runtime/ and is not the raw poster. Only player carbine (weapon index 3) selects this full-body artwork. Existing rigs remain for other weapons; no baked muzzle flash columns used. Direction correction and approximate gait/reload; equipment visuals and fully separate limbs are not finished. This is not the universal operator replacement. No changes to unlocks or combat rules.

## 0.87.0: movement and knockdown correction
The original 2079×756 concept and verified 176-cell extraction remain unchanged. The runtime uses the approved full-body carbine poses only where compatible; during lateral/diagonal independent motion, moving firing and moving reload it chooses the existing licensed layered rig with separate aim-relative gait. A short 0.32 s hold prevents rapid alternation while moving between shots. The original full-body model is restored after compatible motion or stopping. This may visibly change silhouette across rigs; it is not a new, anatomically separated version of the concept. The final three poses now cover knockdown for every weapon, with locked heading and reset on revive. Because the source is rifle-fused, downed art is shared and does not depict eight distinct guns. The same source hash and runtime dimensions remain required. Added 64 direction-combination checks, all weapon knockdowns and a strafe/reload capture. CI and subjective visual validation pending.
