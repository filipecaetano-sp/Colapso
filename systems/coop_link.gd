extends RefCounted
# Diagnostics use monotonic local time, not remote timestamps.
const WARN_MS := 800
const TIMEOUT_MS := 8000
const PEER_TIMEOUT_MS := 12000
const PING_PERIOD_MS := 1000
var last_seq := -1
var last_seen := 0
var gaps := 0
var received := 0
var payload_bytes := 0
var ping_ms := -1.0
var jitter_ms := 0.0
var ping_sent := -1
var last_ping := -1000
func reset(now: int) -> void:
	last_seq = -1
	last_seen = now
	gaps = 0
	received = 0
	payload_bytes = 0
	ping_ms = -1.0
	jitter_ms = 0.0
	ping_sent = -1
	last_ping = now-PING_PERIOD_MS
func observe(number: int,bytes: int,now: int) -> bool:
	if number<=last_seq or number<0 or number>2147483647 or bytes<=0:
		return false
	if last_seq>=0:
		gaps += number-last_seq-1
	last_seq = number
	last_seen = now
	received += 1
	payload_bytes += bytes
	return true
func should_ping(now: int) -> bool:
	return now-last_ping>=PING_PERIOD_MS
func start_ping(now: int) -> int:
	last_ping = now
	ping_sent = now
	return now
func pong(stamp: int,now: int) -> bool:
	if stamp!=ping_sent or stamp<0 or now<stamp or now-stamp>TIMEOUT_MS:
		return false
	var sample := float(now-stamp)
	if ping_ms<0.0:
		ping_ms = sample
	else:
		jitter_ms = lerpf(jitter_ms,absf(sample-ping_ms),0.2)
		ping_ms = lerpf(ping_ms,sample,0.25)
	ping_sent = -1
	return true
func timed_out(now: int) -> bool:
	return now-last_seen>TIMEOUT_MS
func gap_percent() -> float:
	return 100.0*float(gaps)/float(maxi(1,received+gaps))
