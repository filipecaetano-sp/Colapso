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
