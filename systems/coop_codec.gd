extends RefCounted
# Fixed-width full snapshots. No Variant/object decoding on the hot path.
const State = preload("res://systems/coop_state.gd")
const Combat = preload("res://systems/coop_combat.gd")
const FORMAT := 1
const HEADER := 16
const PLAYER := 24
const ENEMY := 8
const MAX_BYTES := HEADER+PLAYER*State.MAX_PLAYERS+ENEMY*Combat.CAP
static func _angle(direction: Vector2) -> int:
	return roundi(fposmod(direction.angle(),TAU)*65535.0/TAU)
static func _direction(value: int) -> Vector2:
	return Vector2.from_angle(float(value)*TAU/65535.0)
static func _point_write(packet: PackedByteArray,offset: int,point: Vector2) -> void:
	packet.encode_u16(offset,roundi(point.x*4.0))
	packet.encode_u16(offset+2,roundi(point.y*4.0))
static func _point_read(packet: PackedByteArray,offset: int) -> Vector2:
	return Vector2(float(packet.decode_u16(offset))*0.25,float(packet.decode_u16(offset+2))*0.25)
static func encode(positions: Dictionary,combat: Dictionary) -> PackedByteArray:
	var packet := PackedByteArray()
	if not State.valid_snapshot(positions) or not Combat.valid_snapshot(combat):
		return packet
	var stats: Dictionary = combat["stats"]
	var enemies: Dictionary = combat["enemies"]
	if positions.size()!=stats.size():
		return packet
	for id in positions:
		if not stats.has(id) or id>2147483647 or int(stats[id][5])>4294967295:
			return packet
	for id in enemies:
		if id>65535:
			return packet
	packet.resize(HEADER+PLAYER*positions.size()+ENEMY*enemies.size())
	packet[0] = FORMAT
	packet[1] = Combat.MODES.find(combat["mode"])
	packet[2] = combat["wave"]
	packet[3] = int(combat["result"])+1
	packet[4] = positions.size()
	packet[5] = enemies.size()
	packet[6] = int(combat["extracting"])
	packet[7] = combat["kills"]
	packet[8] = combat["quota"]
	packet[9] = combat["spawned"]
	packet.encode_u16(10,roundi(float(combat["rest"])*1000.0))
	packet.encode_u16(12,roundi(float(combat["held"])*1000.0))
	packet.encode_u16(14,roundi(float(combat["extracted"])*1000.0))
	var offset := HEADER
	for id in positions:
		var player: Array = positions[id]
		var w: Array = stats[id]
		packet.encode_u32(offset,id)
		_point_write(packet,offset+4,player[0])
		packet.encode_u16(offset+8,_angle(player[1]))
		packet.encode_u16(offset+10,_angle(w[4]))
		packet[offset+12] = w[0]
		packet[offset+13] = w[1]
		packet[offset+14] = w[2]
		packet[offset+15] = w[6]
		packet.encode_u16(offset+16,roundi(float(w[3])*1000.0))
		packet.encode_u16(offset+18,roundi(float(w[7])*1000.0))
		packet.encode_u32(offset+20,w[5])
		offset += PLAYER
	for id in enemies:
		var e: Array = enemies[id]
		packet.encode_u16(offset,id)
		_point_write(packet,offset+2,e[0])
		packet[offset+6] = e[1]
		packet[offset+7] = e[2]
		offset += ENEMY
	return packet
static func decode(packet: PackedByteArray) -> Dictionary:
	if packet.size()<HEADER or packet.size()>MAX_BYTES or packet[0]!=FORMAT:
		return {}
	var count := int(packet[4])
	var enemy_count := int(packet[5])
	if count>State.MAX_PLAYERS or enemy_count>Combat.CAP or packet.size()!=HEADER+PLAYER*count+ENEMY*enemy_count or packet[1]>=Combat.MODES.size() or packet[6]>1:
		return {}
	var positions := {}
	var stats := {}
	var enemies := {}
	var offset := HEADER
	for i in range(count):
		var id := packet.decode_u32(offset)
		if id<=0 or id>2147483647 or positions.has(id):
			return {}
		positions[id] = [_point_read(packet,offset+4),_direction(packet.decode_u16(offset+8))]
		stats[id] = [int(packet[offset+12]),int(packet[offset+13]),int(packet[offset+14]),float(packet.decode_u16(offset+16))/1000.0,_direction(packet.decode_u16(offset+10)),packet.decode_u32(offset+20),int(packet[offset+15]),float(packet.decode_u16(offset+18))/1000.0]
		offset += PLAYER
	for i in range(enemy_count):
		var id := packet.decode_u16(offset)
		if id<=0 or enemies.has(id):
			return {}
		enemies[id] = [_point_read(packet,offset+2),int(packet[offset+6]),int(packet[offset+7])]
		offset += ENEMY
	var combat := {"enemies":enemies,"stats":stats,"wave":int(packet[2]),"kills":int(packet[7]),"result":int(packet[3])-1,"rest":float(packet.decode_u16(10))/1000.0,"mode":Combat.MODES[packet[1]],"held":float(packet.decode_u16(12))/1000.0,"extracting":packet[6]==1,"extracted":float(packet.decode_u16(14))/1000.0,"quota":int(packet[8]),"spawned":int(packet[9])}
	if not State.valid_snapshot(positions) or not Combat.valid_snapshot(combat):
		return {}
	return {"players":positions,"combat":combat}
