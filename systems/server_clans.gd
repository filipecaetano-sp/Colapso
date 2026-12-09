extends RefCounted
# All changes operate on a candidate server store. Caller commits atomically.
const Identity = preload("res://systems/server_identity.gd")
const MAX_CLANS := 128
const MAX_MEMBERS := 12
const MAX_INVITES := 12
const MAX_SCORE := 1000000000
static func valid_tag(tag: String) -> bool:
	return tag.length()>=3 and tag.length()<=12 and Identity.valid_name(tag)
static func counter(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value)>=0.0 and float(value)<=MAX_SCORE and floorf(float(value))==float(value)
static func membership(clans: Dictionary,name: String) -> String:
	for tag in clans:
		if clans[tag]["members"].has(name):
			return tag
	return ""
static func valid(clans: Variant,profiles: Dictionary) -> bool:
	if not clans is Dictionary or clans.size()>MAX_CLANS:
		return false
	var seen := {}
	for tag in clans:
		if not tag is String or not valid_tag(tag):
			return false
		var clan = clans[tag]
		if not clan is Dictionary or not clan.get("members") is Dictionary or not clan.get("invites") is Array or not clan.get("ranked") is bool or not counter(clan.get("score",-1)) or not counter(clan.get("wins",-1)):
			return false
		var members: Dictionary = clan["members"]
		if members.is_empty() or members.size()>MAX_MEMBERS or clan["invites"].size()>MAX_INVITES:
			return false
		var leaders := 0
		for name in members:
			if not name is String or not profiles.has(name) or seen.has(name) or members[name] not in ["leader","officer","member"]:
				return false
			seen[name] = true
			if members[name]=="leader":
				leaders += 1
		if leaders!=1:
			return false
		var invited := {}
		for name in clan["invites"]:
			if not name is String or not profiles.has(name) or members.has(name) or invited.has(name):
				return false
			invited[name] = true
	return true
static func action(clans: Dictionary,allowed: Dictionary,owner: String,verb: String,target: String) -> bool:
	if not allowed.has(owner):
		return false
	var tag := membership(clans,owner)
	if verb=="clan_create":
		if not tag.is_empty() or not valid_tag(target) or clans.has(target) or clans.size()>=MAX_CLANS:
			return false
		clans[target] = {"members":{owner:"leader"},"invites":[],"score":0,"wins":0,"ranked":false}
		for other in clans:
			clans[other]["invites"].erase(owner)
		return true
	if verb=="clan_accept" or verb=="clan_decline":
		if not clans.has(target) or not clans[target]["invites"].has(owner):
			return false
		if verb=="clan_decline":
			clans[target]["invites"].erase(owner)
			return true
		if not tag.is_empty() or clans[target]["members"].size()>=MAX_MEMBERS:
			return false
		clans[target]["members"][owner] = "member"
		for other in clans:
			clans[other]["invites"].erase(owner)
		return true
	if tag.is_empty():
		return false
	var clan: Dictionary = clans[tag]
	var members: Dictionary = clan["members"]
	var role: String = members[owner]
	match verb:
		"clan_invite":
			if role=="member" or owner==target or not allowed.has(target) or not membership(clans,target).is_empty() or clan["invites"].has(target) or clan["invites"].size()>=MAX_INVITES or members.size()>=MAX_MEMBERS:
				return false
			clan["invites"].append(target)
		"clan_revoke":
			if role=="member" or not clan["invites"].has(target):
				return false
			clan["invites"].erase(target)
		"clan_promote":
			if role!="leader" or members.get(target)!="member":
				return false
			members[target] = "officer"
		"clan_demote":
			if role!="leader" or members.get(target)!="officer":
				return false
			members[target] = "member"
		"clan_transfer":
			if role!="leader" or owner==target or not members.has(target) or not allowed.has(target):
				return false
			members[target] = "leader"
			members[owner] = "officer"
		"clan_kick":
			if owner==target or not members.has(target) or members[target]=="leader" or role=="member" or (role=="officer" and members[target]!="member"):
				return false
			members.erase(target)
		"clan_leave":
			if role=="leader":
				return false
			members.erase(owner)
		"clan_disband":
			if role!="leader" or members.size()!=1 or target!=tag:
				return false
			clans.erase(tag)
		"clan_rank_on","clan_rank_off":
			if role!="leader":
				return false
			clan["ranked"] = verb=="clan_rank_on"
		_:
			return false
	return true
static func award(clans: Dictionary,names: Array,kills: int,mission: String) -> void:
	var counts := {}
	for name in names:
		var tag := membership(clans,name)
		if not tag.is_empty():
			counts[tag] = int(counts.get(tag,0))+1
	for tag in counts:
		# At least two clan members finish together; one score per clan per match.
		if int(counts[tag])>=2:
			clans[tag]["score"] = mini(MAX_SCORE,int(clans[tag]["score"])+100+kills*2+(40 if mission=="relay" else 0))
			clans[tag]["wins"] = mini(MAX_SCORE,int(clans[tag]["wins"])+1)
static func view(clans: Dictionary,owner: String) -> Dictionary:
	var tag := membership(clans,owner)
	var mine := {}
	if not tag.is_empty():
		var clan: Dictionary = clans[tag]
		mine = {"tag":tag,"members":clan["members"].duplicate(),"score":int(clan["score"]),"wins":int(clan["wins"]),"ranked":clan["ranked"]}
		if clan["members"][owner]!="member":
			mine["outgoing"] = clan["invites"].duplicate()
	var incoming: Array = []
	var ranking: Array = []
	for other in clans:
		var clan: Dictionary = clans[other]
		if clan["invites"].has(owner):
			incoming.append(other)
		if clan["ranked"]:
			ranking.append({"tag":other,"score":int(clan["score"]),"wins":int(clan["wins"])})
	ranking.sort_custom(func(a,b): return a["tag"]<b["tag"] if a["score"]==b["score"] else a["score"]>b["score"])
	if ranking.size()>20:
		ranking.resize(20)
	return {"clan":mine,"invites":incoming,"ranking":ranking}
static func valid_view(value: Variant,owner: String) -> bool:
	if not value is Dictionary or not value.get("clan") is Dictionary or not value.get("invites") is Array or not value.get("ranking") is Array or value["invites"].size()>MAX_CLANS or value["ranking"].size()>20:
		return false
	var mine: Dictionary = value["clan"]
	if not mine.is_empty():
		if not mine.get("tag") is String or not valid_tag(mine["tag"]) or not mine.get("members") is Dictionary or not mine["members"].has(owner) or mine["members"].size()>MAX_MEMBERS or not counter(mine.get("score",-1)) or not counter(mine.get("wins",-1)) or not mine.get("ranked") is bool:
			return false
		for name in mine["members"]:
			if not name is String or not Identity.valid_name(name) or mine["members"][name] not in ["leader","officer","member"]:
				return false
		if mine.has("outgoing"):
			if not mine["outgoing"] is Array or mine["outgoing"].size()>MAX_INVITES:
				return false
			for name in mine["outgoing"]:
				if not name is String or not Identity.valid_name(name):
					return false
	for tag in value["invites"]:
		if not tag is String or not valid_tag(tag):
			return false
	for row in value["ranking"]:
		if not row is Dictionary or not row.get("tag") is String or not valid_tag(row["tag"]) or not counter(row.get("score",-1)) or not counter(row.get("wins",-1)):
			return false
	return true
