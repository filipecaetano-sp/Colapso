extends RefCounted
# Private test accounts; shared random keys, not public password authentication.
const TTL := 6000
var crypto := Crypto.new()
var accounts: Dictionary = {}
var challenges: Dictionary = {}
var sessions: Dictionary = {}
static func valid_name(value: String) -> bool:
	if value.length()<3 or value.length()>24:
		return false
	for c in value:
		if not c in "abcdefghijklmnopqrstuvwxyz0123456789_-":
			return false
	return true
static func valid_key(value: String) -> bool:
	if value.length()!=64:
		return false
	for c in value:
		if not c in "0123456789abcdef":
			return false
	return true
func configure(source: Dictionary) -> bool:
	accounts.clear()
	if source.is_empty() or source.size()>256:
		return false
	for name in source:
		if not name is String or not valid_name(name) or not source[name] is String or not valid_key(source[name]):
			accounts.clear()
			return false
		accounts[name] = source[name].hex_decode()
	return true
func load_accounts(path: String) -> bool:
	if path.is_empty() or not FileAccess.file_exists(path):
		return false
	var file := FileAccess.open(path,FileAccess.READ)
	if file==null or file.get_length()>65536:
		return false
	var parsed = JSON.parse_string(file.get_as_text())
	return parsed is Dictionary and configure(parsed)
static func proof(key: PackedByteArray,nonce: PackedByteArray,name: String,id: int,mission: String,protocol: int,role: String) -> PackedByteArray:
	var msg := ("COLAPSO|%s|%d|%s|%d|%s|" % [role,protocol,name,id,mission]).to_utf8_buffer()
	msg.append_array(nonce)
	return Crypto.new().hmac_digest(HashingContext.HASH_SHA256,key,msg)
func begin(id: int,name: String,mission: String,now: int) -> PackedByteArray:
	if id<=1 or not valid_name(name) or not accounts.has(name) or sessions.values().has(name) or challenges.has(id) or sessions.has(id):
		return PackedByteArray()
	var nonce := crypto.generate_random_bytes(32)
	if nonce.size()!=32:
		return PackedByteArray()
	challenges[id] = {"name":name,"mission":mission,"nonce":nonce,"expires":now+TTL}
	return nonce
func verify(id: int,response: PackedByteArray,now: int,protocol: int) -> Dictionary:
	if not challenges.has(id):
		return {}
	var request: Dictionary = challenges[id]
	challenges.erase(id)
	var name: String = request["name"]
	if now>int(request["expires"]) or response.size()!=32 or sessions.values().has(name):
		return {}
	var key: PackedByteArray = accounts[name]
	if not crypto.constant_time_compare(proof(key,request["nonce"],name,id,request["mission"],protocol,"client"),response):
		return {}
	sessions[id] = name
	return {"name":name,"mission":request["mission"],"proof":proof(key,request["nonce"],name,id,request["mission"],protocol,"server")}
func remove(id: int) -> void:
	challenges.erase(id)
	sessions.erase(id)
