# COLAPSO — SAS 4 parity backlog, 0.97.0
Reference: supplied Android SAS4 2.2.2 APK archive (2815 entries, nested data.jet 3265 entries), static asset/index evidence only. Public guides: https://saszombieassault.wiki.gg/wiki/SAS_4 and /wiki/Masteries and /wiki/Skills. Original COLAPSO IP/assets; do not copy proprietary code, layouts or resources. No live comparison or mobile FPS claim.

## Present / partial
Twin sticks, independent aim, shooting, knife, reload, grenades, cash, ammunition, premium ammunition, 8 base weapons, 5 armor slots, 5 weapon mods, 5 item rarities, 8 box grades, 3 classes, training prerequisites/reset, item inventory and salvage, temporary and recovered weapons, permanent local profile, 5 campaign chapters, objectives, VIP, doors, breakable objects, bosses, adaptive horde, endless, minimap, load tips, menus, weather, ambient lighting, LAN lobby (not cooperative combat). Experimental render changes still gated.

## P0 gameplay
- [x] Restore nine production tactical enemy roles, retaining two approved original visual families. Distinct behaviors were present in Enemy and Mission but collapsed by live_monster_kind. Operation composition now introduces specials progressively. Dossier explains tactics. Tests authored, not executed.
- [ ] Native original sprites/animations/sounds for each special threat; silhouettes and attack feedback; audit charge, ranged, blast, shield and regen balance on device.
- [ ] Elite modifiers, distinct boss families/phase attacks, ranged robots and armed infected, dynamic composition, spawn fairness and full enemy encyclopedia.
- [ ] Custom controls, assisted aim option, improved reload/weapon switching, status indicators and tutorial.
- [ ] Deployable turrets, grenade types and equipment charges, continuous/chain/area projectile categories.
## P1 RPG/content
- [ ] Expand eight weapons into distinct families/models; pistol + two main weapons loadout; detailed damage/penetration/element/weight/ammo stats; weapon comparisons and firing range.
- [ ] Armor model diversity, damage-type resistances, mobility tradeoffs, gear visuals and specialized augments; expand five modules, elite upgrade cores and slot expansion.
- [ ] Independent class profiles, skill trees with multiple active abilities, energy, support effects and XP curve.
- [ ] Usage-based masteries for weapon categories, armor, grenades, turrets and high-damage ammo; milestones, collection bonuses, ranks and achievements.
- [ ] Special box tiers and keys, opening sequences, rare equipment families, targeted loot and economy balancing.
- [ ] Distinct handcrafted missions (e.g. infestation nests, multi-VIP, timed defense, facility repairs, evacuation), map transitions and variants; avoid replicating reference art/maps literally.
- [ ] Advanced difficulty with distinct modifiers and rewards; timed contracts, challenge modes, sample collection, boss hunt, survival variations and event rules.
- [ ] Pre/post-match stats, tips, advanced inventory sorting/favorites/compare, profile mastery, animated skill tree, readable HUD and loading.
- [ ] More audio variants, narrative radio, dynamic music and per-category mix; polish visual transitions, recoil, hits and feedback.
## P2 multiplayer/online
- [ ] Actual four-player cooperative missions beyond LAN lobby; replication, authoritative damage/loot, downed/revive, shared goals, reconnect, private/public matchmaking, friends.
- [ ] Secure account/cloud profile, online events/leaderboards/factions, anti-cheat, privacy and moderation.
- [ ] Android release validation (later per user), performance with original Ultra quality, device matrix, save migration and Play Store readiness.
## Caveats
No direct APK runtime comparison, no recovered proprietary logic. Current nine roles share two approved atlases; not nine unique visual assets. The benchmark experimental flags stay disabled. Build not requested for this change; commit uses [skip ci] to avoid a new push-triggered workflow. Existing queued jobs may finish independently.

## Increment 0.97.1 — session 1
- Five elite affixes, bounded active count, deterministic encounter slots, no stacking equivalent innate traits, resistances, marker/minimap/Dossier.
- Expanded squad roles, attack reservations, ambient composition and boss phase reinforcements; added a telegraphed fixed-area Herald attack and corrected boss health ceiling and target locking.
- Pending: native unique role assets and sounds, more boss families, robots/armed enemies and device balance validation. No claim of literal SAS4 AI. Tests authored; not run. No compilation; [skip ci].

## Increment 0.97.2 — session 1 continuation
- Ranged infected retreat during cooldown using existing collision-safe local checks; additional sound cues for special roles; preserve original Predator stalker offset.
- Third boss family Sentinel: heavy original variant, cross-shaped committed area attack with safe diagonal gaps, stage 2 final encounter, rotating survival boss waves (5 Herald, 10 Sentinel, 15 Warden, repeat), tailored reinforcements. Uses approved Primordial atlas with tint; not a new custom sprite.
- Tests authored for rotation, attack geometry and health ceiling. Full compile/device validation deferred as requested. Next session: new arsenal families and projectile mechanics; unique enemy artwork and robot/armed enemy assets remain pending.

## 0.97.3 — Arsenal block
16 weapons, appended IDs 8–15, original IDs and local save schema preserved. Eight additional original vector previews, existing operator pose families and audio (unique HD animation/audio pending). Original gun categories plus elemental cone shots, chained electricity (two extra targets, obstruction checks), finite-speed impact launcher (bounded 8 projectiles, swept collision, cover-aware splash and pre-hit snapshot). Fire/frost weapons have inherent element; opposite module cannot be purchased/equipped. Expanded weighted cache, progression-gated box catalog, inventory labels, balance suite and regression contracts. Player projectile payload is snapshotted at launch; no damage changes when switching guns. No physical Android verification yet.

## 0.97.4 — Arsenal loadout and modifiers
Campaign starter pistol + up to two individually acquired permanent selections. Existing weapon_start retained; weapon_secondary defaults to zero (empty) and rejects duplicate or unowned selection. Non-campaign legacy availability unchanged. Arsenal category/owned filters, saved loadout display. Added cycling, range and penetration mods (8 total), original ballistic cover rule maintained. CI balance contract expanded to 15,360 configurations; tests for projectile travel, bounded chain hits, module compatibility and loadout migration. These tests have been authored; compile and physical validation still pending. Trigger Android build at end of this block. Next session: deployable turrets, grenade variants and tactical gear.

## 0.97.5 — Build repair
Android workflow 48290095893 reached the dossier fixture after earlier combat and progression checks passed. GDScript rejected reserved local name trait at command_dossier.gd:118, then fixture timed out. Renamed local to trait_data. Isolated monster workflow 48290096348 omitted infected_roles.gd and elite_traits.gd when copying dependencies; copy both and boss.gd, trigger on changes to the two role modules, explicitly type resistance, check scripts before running the fixture. Main Android workflow now checks newly changed modules and UI scripts before integration tests. Added dossier content regression. No gameplay balance, save or asset changes. Await actual CI results; do not claim the new APK passed until verified.

## 0.97.6 — Expanded catalog regression repair
Monster preflight 48292733211 succeeded. Android 48292733315 passed parsing and integration through open campaign tests, including new projectile, chain and two-slot persistence checks, then failed at slice_test.gd:2700 because legacy loot test expected exactly seven distinct recoverable models. Current table has fifteen positive-weight models, excluding starter pistol. Test now derives eligible IDs and expected frequencies from the actual table, rejects invalid IDs, negative weights and starter pistol drops, preserves minimum permanent rarity, checks all eligible entries, and checks weighted frequencies and permanent chance against a five-standard-deviation envelope over 20,000 seeded rolls. No loot rates changed. Balance configuration coverage derived from catalog and module counts; workflow verifies new PASS markers and no longer hardcodes old matrix size. Audited all literal workflow slice PASS markers against source. Actual Godot execution pending.

## 0.97.7 — Session 3: tactical equipment
Baseline 0.97.6 Android CI 48294873330 passed all stages and published signed APKs. Added three selectable grenade types sharing the existing charge reserve (frag original behavior, fire and cryo immediate cover-aware bursts and existing status effects); no persistent purchase or save migration. Two run-only automated turrets, $90 each, 36 shots, 24 seconds, 100 HP, bounded contact-pressure damage, unobstructed nearest-target shooting via existing raycast and kill accounting; no separate AI aggro yet. New original vector turret art, two HUD actions, keyboard T/B, dossier and tips. Added integration checks for actual shots, expiry, cryo status, no debit on insufficient resources and HUD non-overlap. Balance parameters provisional pending device testing. More tactical consumables and unique HD effects/audio remain pending.

## 0.97.8 — Session 4: armor specialization
0.97.7 Android and monster preflight passed. Six armor model profiles across existing five slots, new loot variants with relative physical/blast/chemical/thermal resistance and mobility/handling tradeoffs, old items migrate to standard preserving previous protection. Three new individual resistance traits and three rank-3 paid specialization tracks per slot, persistent and bounded. Existing reinforcement and class mitigation retained. Actual incoming melee remains physical, spitter projectiles chemical, boss projectiles/specials and bloater death blast; thermal resistance is wired to typed damage but has no new thermal enemy hazard yet. HUD live stats, armor inventory and tinted collection previews, dossier, tips. Unique armor artwork, full balancing and thermal threat content remain pending. New tests authored; actual CI pending.

## 0.97.9 — Session 5: class active abilities and energy
Three active abilities per class, six additional trainable skill nodes across the existing class trees (9 skills/class, 27 total). Existing primary ability effects and cooldowns preserved, now cost 30 shared energy. 100 energy, 4/s regeneration after 1.5 s delay, independent secondary cooldowns and rank gating. Assault sprint/focus, medic timed healing/cover-aware slow pulse, heavy cover-aware concussive damage/kinetic barrier. Avoid stacking fire-rate boosts; no charge when area lacks exposed enemies. HUD energy and two action buttons, training descriptions/prerequisites, dossier/tips. Existing profile loops automatically save new ranks with zero default; no migration of old XP. New integration tests for energy, timing, skill prerequisites, stat cache and effects; area effects still require specific integration verification, and unique audiovisual effects remain pending. Actual Android validation pending.
