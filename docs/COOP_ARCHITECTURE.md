# COLAPSO — Multiplayer architecture

## 10A (0.99.3)
LAN prototype, ENet UDP 24560, 2–4 players. All participants must run the same build and protocol. Lobby owns the connection and RPC paths throughout the training room. The host is authoritative: clients send normalized direction and a sequence, never coordinates, damage, items or money. Simulation uses bounded physics delta, 200 units/s, 350 ms input expiry, 20 Hz ordered-unreliable inputs and position/facing snapshots. Reliable messages handle ready, start and end. Session generation prevents old movement from affecting a later room. No persistence in training. No authentication, encryption, trusted internet service, NAT traversal or public matchmaking; do not expose the port publicly.

## Next steps
- 10B: host-side enemies, weapon commands with rate/ammo validation, snapshots and damage.
- 10C: cooperative mission objectives, downed/revive state and bounded scaling for party size.
- 10D: latency measurement, reconciliation, disconnect policy and load testing.
- 10E: authenticated dedicated-server architecture, version policy, rate limits, secure profile/economy service. Online rewards must never trust a client save. Decide hosting and privacy requirements before enabling public matchmaking.
- 10F: real Android multi-device tests and release gates.

Reference: https://docs.godotengine.org/en/stable/tutorials/networking/high_level_multiplayer.html

## 10B (0.99.4)
Owner confirmed LAN cooperative development continues before dedicated internet hosting. Protocol 2. Pure combat simulation has authoritative finite arena waves, two enemy roles, hitscan, magazine/reserve, reload, rate limiting, nearest-target melee, downed movement guard and terminal squad victory/defeat. Existing 20 Hz input/state transport carries aim/fire/reload intent and validated bounded combat state. Clients render/interpolate approved infected families; no economy or profile writes. No offline campaign maps, full weapon inventory, revival or dedicated server yet. First-pass tuning (16 concurrent enemies, 3 waves) is provisional; next 10C: full cooperative objectives and revive. Tests added for deterministic combat and remote input/kill/replication. Pending CI and Android validation.

## 10C (0.99.5)
0.99.4 CI succeeded (48388157855), superseding failed 0.99.3. Protocol 3. Host selects classic survival or Operation Signal (three shared relay defense objectives, eight accumulated seconds in radius plus wave clearance, followed by five continuous seconds with all living operators in extraction zone). Revive requires a living nearby ally holding interaction for three continuous seconds, one revive per player per mission, 40 HP restored; stale commands reset progress, no multiple-helper acceleration, no client-declared targets/health. Remaining enemy quota adapts after departures without despawning spawned enemies. HUD, markers, progress and revive button. All-down defeat has precedence over victory. No persistent rewards, dedicated public server, campaign map integration or real phone validation yet. CI tests cover new mission, bounded revive, disconnect scaling and team extraction. Next 10D latency/stability, then dedicated online as requested.
