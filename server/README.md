# COLAPSO dedicated server (private test only)

Godot 4.6 headless on Linux, x86_64 or ARM64 with compatible runtime. No APK or graphics needed. Build the source package from repository root with bash server/package.sh. Run bash build/dedicated/start.sh with a matching Godot executable available. Defaults to 127.0.0.1:24561 UDP. Configure COLAPSO_SERVER_MISSION=survival or relay. The Android client must use the same application version and protocol. Two to four real clients, no host avatar. All ready starts a match after three seconds.

Do not open to public Internet yet: ENet does not provide authentication or encrypted application transport here. Only explicit private-network testing is supported. COLAPSO_PRIVATE_NETWORK=1 permits a non-loopback IP via COLAPSO_SERVER_BIND; use a restricted firewall/private tunnel, never public ingress. No secrets are committed. The systemd example is for a non-root service account and local binding. No database or account is required for this test. No persistent economy. Hosting costs, quotas and availability depend on the provider; no service is provisioned in this release.

CI validates the source package with two actual clients. Multi-room matchmaking, identity, secure tickets, persistent economy, public deployment, capacity and Android physical tests remain release gates.
