extends RefCounted
# Bounded in-memory admission and per-peer budgets. No raw IPs in logs.
const WINDOW := 60000
const IP_CAP := 512
const IP_ATTEMPTS := 12
const RPC_WINDOW := 1000
const RPC_CAP := 80
const SOCIAL_CAP := 8
const LOBBY_IDLE := 180000
const KINDS := ["hello","proof","ready","input","ping","reload","social"]
var addresses: Dictionary = {}
var peers: Dictionary = {}
var rejects := 0
func prune(now: int) -> void:
	for address in addresses.keys():
		if now-int(addresses[address]["start"])>=WINDOW:
			addresses.erase(address)
func admit(id: int,address: String,now: int) -> bool:
	if id<=1 or address.is_empty() or address.length()>64 or peers.has(id):
		return false
	prune(now)
	if not addresses.has(address):
		if addresses.size()>=IP_CAP:
			rejects += 1
			return false
		addresses[address] = {"start":now,"count":0}
	var item: Dictionary = addresses[address]
	if int(item["count"])>=IP_ATTEMPTS:
		rejects += 1
		return false
	item["count"] += 1
	peers[id] = {"start":now,"count":0,"social":0,"last":now,"strikes":0}
	return true
func charge(id: int,kind: String,now: int) -> bool:
	if not peers.has(id) or kind not in KINDS:
		return false
	var item: Dictionary = peers[id]
	if now-int(item["start"])>=RPC_WINDOW:
		item["start"] = now
		item["count"] = 0
		item["social"] = 0
	item["count"] += 1
	if kind=="social":
		item["social"] += 1
	if int(item["count"])>RPC_CAP or int(item["social"])>SOCIAL_CAP:
		item["strikes"] += 1
		return false
	item["last"] = now
	return true
func should_drop(id: int) -> bool:
	return peers.has(id) and int(peers[id]["strikes"])>=16
func idle(id: int,now: int) -> bool:
	return peers.has(id) and now-int(peers[id]["last"])>LOBBY_IDLE
func remove(id: int) -> void:
	peers.erase(id)
