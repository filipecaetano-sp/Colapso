extends Control
# Local/direct ENet transport prototype. This scene never starts offline gameplay
# with a live peer, and never writes campaign or economy data.
const NetState = preload("res://systems/coop_state.gd")
const Codec = preload("res://systems/coop_codec.gd")
const Link = preload("res://systems/coop_link.gd")
const Identity = preload("res://systems/server_identity.gd")
const MatchRooms = preload("res://systems/server_rooms.gd")
const Progress = preload("res://systems/server_progress.gd")
const Clans = preload("res://systems/server_clans.gd")
const Guard = preload("res://systems/server_guard.gd")
var guard := Guard.new()
var secure_transport := false
var security_clock := 0
var clan_action_picker: OptionButton
const CLAN_ACTIONS := ["clan_create","clan_invite","clan_accept","clan_decline","clan_revoke","clan_promote","clan_demote","clan_transfer","clan_kick","clan_leave","clan_disband","clan_rank_on","clan_rank_off"]
var progression := Progress.new()
var progress_view: Dictionary = {}
var progress_button: Button
var progress_dialog: AcceptDialog
var progress_text: Label
var friend_target: LineEdit
var social_rate: Dictionary = {}
var identity := Identity.new()
var match_rooms := MatchRooms.new()
var account_name: LineEdit
var account_key: LineEdit
var auth_nonce := PackedByteArray()
var auth_name := ""
var auth_mission := ""
var auth_expected := PackedByteArray()
var auth_confirmed := false
var display_names: Dictionary = {}
const PORT := 24560
const MAX_PLAYERS := 4
const DEDICATED_PORT := 24561
const START_DELAY_MS := 3000
const RESULT_DELAY_MS := 12000
@export var dedicated := false
var dedicated_remote := false
var dedicated_mission := "survival"
var start_deadline := 0
var result_deadline := 0
var online_button: Button
var server_port: SpinBox
var members: Dictionary = {}
var peer: MultiplayerPeer
var status: Label
var roster: Label
var address: LineEdit
var host_button: Button
var join_button: Button
var ready_button: Button
var leave_button: Button
var connecting := false
var pending: Dictionary = {}
var room: Control
var lobby_view: CenterContainer
var start_button: Button
var net_state := NetState.new()
var session_id := 0
var sequence := 0
var input_clock := 0.0
var snapshot_clock := 0.0
var snapshot_seq := 0
var last_snapshot_seq := -1
var room_active := false
var ready_cooldown: Dictionary = {}
var mission_picker: OptionButton
var link := Link.new()
var peer_seen: Dictionary = {}
var ping_rate: Dictionary = {}
var reload_rate: Dictionary = {}

func _ready() -> void:
	if multiplayer is SceneMultiplayer:
		multiplayer.allow_object_decoding = false
		if dedicated:
			multiplayer.server_relay = false
	multiplayer.peer_connected.connect(_peer_joined)
	multiplayer.peer_disconnected.connect(_peer_left)
	multiplayer.connected_to_server.connect(_connected)
	multiplayer.connection_failed.connect(_failed)
	multiplayer.server_disconnected.connect(_failed)
	if dedicated:
		_start_dedicated()
		return
	var UI = load("res://systems/ui_theme.gd")
	var Atlas = load("res://systems/ui_atlas.gd")
	var Branding = load("res://systems/branding.gd")
	theme = UI.build()
	Branding.add_backdrop(self,Branding.WALLPAPER,0.80)
	var center := CenterContainer.new()
	lobby_view = center
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	center.add_child(panel)
	panel.custom_minimum_size.x = 660
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation",14)
	panel.add_child(rows)
	var heading := Label.new()
	heading.text = "MULTIPLAYER / CENTRO DE CONEXÃO"
	heading.add_theme_font_size_override("font_size",26)
	rows.add_child(heading)
	var description := Label.new()
	description.text = "LAN ou servidor dedicado privado · 2–4 por sala\nAcesso dedicado mediante credencial de teste."
	rows.add_child(description)
	address = LineEdit.new()
	address.placeholder_text = "IP LAN ou wss://servidor (TLS)"
	address.max_length = 253
	address.custom_minimum_size.y = 48
	rows.add_child(address)
	var endpoint := HBoxContainer.new()
	rows.add_child(endpoint)
	var port_label := Label.new()
	port_label.text = "Porta do servidor dedicado"
	endpoint.add_child(port_label)
	server_port = SpinBox.new()
	server_port.min_value = 1024
	server_port.max_value = 65535
	server_port.value = DEDICATED_PORT
	server_port.custom_minimum_size.x = 160
	endpoint.add_child(server_port)
	var credentials := HBoxContainer.new()
	rows.add_child(credentials)
	account_name = LineEdit.new()
	account_name.placeholder_text = "Conta de teste"
	account_name.max_length = 24
	account_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	credentials.add_child(account_name)
	account_key = LineEdit.new()
	account_key.placeholder_text = "Chave de acesso (64 hex)"
	account_key.secret = true
	account_key.max_length = 64
	account_key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	credentials.add_child(account_key)
	mission_picker = OptionButton.new()
	mission_picker.add_item("SOBREVIVÊNCIA · 3 ONDAS")
	mission_picker.add_item("OPERAÇÃO SINAL · DEFESA E EXTRAÇÃO")
	mission_picker.custom_minimum_size.y = 48
	rows.add_child(mission_picker)
	var actions := HBoxContainer.new()
	rows.add_child(actions)
	host_button = _button(actions,"CRIAR LOBBY LAN",_host)
	join_button = _button(actions,"ENTRAR LAN",_join)
	online_button = _button(actions,"SERVIDOR DEDICADO",_join_dedicated)
	Atlas.icon(host_button,"radio",26)
	Atlas.icon(join_button,"icon_vip",26)
	UI.primary(host_button)
	roster = Label.new()
	roster.custom_minimum_size.y = 120
	rows.add_child(roster)
	progress_button = _button(rows,"PERFIL ONLINE / RANKING / AMIGOS / CLÃS",_show_progress)
	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size.y = 54
	rows.add_child(status)
	var commands := HBoxContainer.new()
	rows.add_child(commands)
	ready_button = _button(commands,"PRONTO",_toggle_ready)
	start_button = _button(commands,"INICIAR",_start_room)
	leave_button = _button(commands,"DESCONECTAR",_disconnect)
	Atlas.icon(ready_button,"icon_confirm",24)
	Atlas.icon(leave_button,"icon_exit",24)
	_button(commands,"VOLTAR",_back)
	_build_progress_dialog()
	_refresh("Offline. Crie um lobby ou informe o IP do anfitrião.")

func _button(parent: Control, caption: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size.y = 48
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(callback)
	parent.add_child(b)
	return b

func _start_dedicated() -> void:
	if DisplayServer.get_name()!="headless":
		push_error("Dedicated server requires headless mode")
		get_tree().quit(2)
		return
	var bind := OS.get_environment("COLAPSO_SERVER_BIND")
	if bind.is_empty():
		bind = "127.0.0.1"
	var port_text := OS.get_environment("COLAPSO_SERVER_PORT")
	var port := DEDICATED_PORT if port_text.is_empty() else int(port_text)
	var mission := OS.get_environment("COLAPSO_SERVER_MISSION")
	if not mission.is_empty():
		dedicated_mission = mission
	# Until authentication and secure transport exist, explicit private-network
	# opt-in is required for every non-loopback listener. Never ship an open default.
	if (not bind.is_valid_ip_address()) or (bind!="127.0.0.1" and bind!="::1" and OS.get_environment("COLAPSO_PRIVATE_NETWORK")!="1") or (not port_text.is_empty() and not port_text.is_valid_int()) or port<1024 or port>65535 or dedicated_mission not in NetState.Combat.MODES:
		push_error("Invalid or unsafe dedicated configuration")
		get_tree().quit(2)
		return
	if not identity.load_accounts(OS.get_environment("COLAPSO_SERVER_ACCOUNTS")):
		push_error("Dedicated account file missing or invalid")
		get_tree().quit(2)
		return
	if not progression.open_store(OS.get_environment("COLAPSO_SERVER_PROGRESS"),identity.accounts.keys()):
		push_error("Dedicated progress store missing, corrupt or unwritable")
		get_tree().quit(2)
		return
	var transport := OS.get_environment("COLAPSO_SERVER_TRANSPORT")
	if transport.is_empty():
		transport = "enet"
	var candidate: MultiplayerPeer
	var result: Error
	if transport=="wss":
		var cert := X509Certificate.new()
		var key := CryptoKey.new()
		if cert.load(OS.get_environment("COLAPSO_TLS_CERT"))!=OK or key.load(OS.get_environment("COLAPSO_TLS_KEY"))!=OK:
			push_error("Dedicated TLS credentials missing or invalid")
			get_tree().quit(2)
			return
		var socket := WebSocketMultiplayerPeer.new()
		socket.inbound_buffer_size = 65536
		socket.outbound_buffer_size = 65536
		socket.max_queued_packets = 128
		result = socket.create_server(port,bind,TLSOptions.server(key,cert))
		candidate = socket
		secure_transport = true
	elif transport=="enet":
		var enet := ENetMultiplayerPeer.new()
		enet.set_bind_ip(bind)
		result = enet.create_server(port,MatchRooms.MAX_CLIENTS)
		candidate = enet
	else:
		push_error("Unknown dedicated transport")
		get_tree().quit(2)
		return
	if result!=OK:
		push_error("Dedicated listen failed: "+str(result))
		get_tree().quit(2)
		return
	peer = candidate
	multiplayer.multiplayer_peer = peer
	members.clear()
	print("COLAPSO DEDICATED LISTENING port=%d protocol=%d transport=%s" % [port,NetState.PROTOCOL,transport])

func _host() -> void:
	if peer != null:
		return
	var candidate := ENetMultiplayerPeer.new()
	var result := candidate.create_server(PORT,MAX_PLAYERS-1)
	if result != OK:
		_refresh("Não foi possível abrir a porta UDP %d (%d)." % [PORT,result])
		return
	peer = candidate
	multiplayer.multiplayer_peer = peer
	members = {1:false}
	var local_ips: PackedStringArray = []
	for ip in IP.get_local_addresses():
		if ip.contains(".") and not ip.begins_with("127.") and not ip.begins_with("169.254."):
			local_ips.append(ip)
	_refresh("UDP %d · IP local: %s" % [PORT,", ".join(local_ips) if not local_ips.is_empty() else "consulte a rede Wi-Fi"])

func _join() -> void:
	_connect_to(PORT,false)

func _join_dedicated() -> void:
	if not Identity.valid_name(account_name.text.strip_edges()) or not Identity.valid_key(account_key.text):
		_refresh("Informe a conta e a chave de teste fornecidas pelo administrador.")
		return
	auth_name = account_name.text.strip_edges()
	auth_mission = NetState.Combat.MODES[mission_picker.selected]
	_connect_to(int(server_port.value),true)

func _connect_to(port: int,server_only: bool) -> void:
	if peer != null:
		return
	var ip := address.text.strip_edges()
	var candidate: MultiplayerPeer
	var result: Error
	if server_only and ip.begins_with("wss://"):
		# Accept only an explicit host, no credentials, path, port or query.
		var hostname := ip.trim_prefix("wss://")
		if hostname.is_empty() or hostname.length()>253 or hostname.contains(":") or hostname.contains("/") or hostname.contains("@") or hostname.contains("?") or hostname.contains("#"):
			_refresh("Informe wss:// seguido apenas do domínio; ajuste a porta no campo abaixo.")
			return
		for c in hostname:
			if not c in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.-":
				_refresh("Domínio inválido.")
				return
		var tls := TLSOptions.client()
		# Only CI/headless clients may supply a temporary private trust root.
		if DisplayServer.get_name()=="headless" and not OS.get_environment("COLAPSO_TEST_CA").is_empty():
			var cert := X509Certificate.new()
			if cert.load(OS.get_environment("COLAPSO_TEST_CA"))!=OK:
				_refresh("Certificado de teste inválido.")
				return
			tls = TLSOptions.client(cert)
		var socket := WebSocketMultiplayerPeer.new()
		socket.inbound_buffer_size = 65536
		socket.outbound_buffer_size = 65536
		socket.max_queued_packets = 128
		result = socket.create_client("wss://%s:%d" % [hostname,port],tls)
		candidate = socket
		secure_transport = true
	else:
		if not ip.is_valid_ip_address():
			_refresh("Informe um IP válido ou domínio wss:// para servidor dedicado.")
			return
		var enet := ENetMultiplayerPeer.new()
		result = enet.create_client(ip,port)
		candidate = enet
		secure_transport = false
	if result != OK:
		_refresh("Falha ao iniciar conexão (%d)." % result)
		return
	peer = candidate
	dedicated_remote = server_only
	connecting = true
	multiplayer.multiplayer_peer = peer
	_refresh("Conectando…")
	var attempt := peer
	await get_tree().create_timer(12.0).timeout
	if is_instance_valid(self) and peer == attempt and connecting:
		_failed()

func _connected() -> void:
	_refresh("Validando versão e protocolo…")
	_hello.rpc_id(1,NetState.PROTOCOL,str(ProjectSettings.get_setting("application/config/version")),dedicated_remote,auth_name if dedicated_remote else "",auth_mission if dedicated_remote else "")

func _peer_joined(id: int) -> void:
	if not multiplayer.is_server() or peer == null:
		return
	if dedicated and not guard.admit(id,_remote_address(id),Time.get_ticks_msec()):
		peer.disconnect_peer(id)
		return
	if (dedicated and match_rooms.assignments.size()+pending.size()>=MatchRooms.MAX_CLIENTS) or (not dedicated and (room_active or members.size()+pending.size()>=MAX_PLAYERS)):
		peer.disconnect_peer(id)
		return
	pending[id] = Time.get_ticks_msec()+6000

@rpc("any_peer","call_remote","reliable")
func _hello(protocol: int,version: String,server_only: bool,account: String,mission: String) -> void:
	if not multiplayer.is_server() or peer==null:
		return
	var sender := multiplayer.get_remote_sender_id()
	if not _budget(sender,"hello") or not pending.has(sender):
		return
	if protocol!=NetState.PROTOCOL or version!=str(ProjectSettings.get_setting("application/config/version")) or (room_active and not dedicated) or server_only!=dedicated:
		_reject_peer(sender)
		return
	if dedicated:
		if mission not in NetState.Combat.MODES:
			_reject_peer(sender)
			return
		var nonce := identity.begin(sender,account,mission,Time.get_ticks_msec())
		if nonce.is_empty():
			_reject_peer(sender)
			return
		_auth_challenge.rpc_id(sender,nonce)
		return
	pending.erase(sender)
	members[sender] = false
	start_deadline = 0
	_publish()

func _remote_address(id: int) -> String:
	if peer is ENetMultiplayerPeer:
		var remote := (peer as ENetMultiplayerPeer).get_peer(id)
		return remote.get_remote_address() if remote!=null else ""
	if peer is WebSocketMultiplayerPeer:
		var remote := (peer as WebSocketMultiplayerPeer).get_peer(id)
		return remote.get_connected_host() if remote!=null else ""
	return ""
func _budget(id: int,kind: String) -> bool:
	if not dedicated:
		return true
	if guard.charge(id,kind,Time.get_ticks_msec()):
		return true
	if guard.should_drop(id):
		_dedicated_leave(id)
		if peer!=null:
			peer.disconnect_peer(id)
	return false
func _reject_peer(id: int) -> void:
	guard.remove(id)
	pending.erase(id)
	identity.remove(id)
	if peer!=null:
		peer.disconnect_peer(id)

@rpc("authority","call_remote","reliable")
func _auth_challenge(nonce: PackedByteArray) -> void:
	if not dedicated_remote or not connecting or nonce.size()!=32 or not auth_nonce.is_empty() or not Identity.valid_key(account_key.text):
		return
	auth_nonce = nonce
	var key := account_key.text.hex_decode()
	var id := multiplayer.get_unique_id()
	auth_expected = Identity.proof(key,nonce,auth_name,id,auth_mission,NetState.PROTOCOL,"server")
	var response := Identity.proof(key,nonce,auth_name,id,auth_mission,NetState.PROTOCOL,"client")
	account_key.clear()
	_auth_response.rpc_id(1,response)

@rpc("any_peer","call_remote","reliable")
func _auth_response(response: PackedByteArray) -> void:
	if not dedicated or peer==null or not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	if not _budget(id,"proof") or not pending.has(id):
		return
	var verified := identity.verify(id,response,Time.get_ticks_msec(),NetState.PROTOCOL)
	if verified.is_empty():
		_reject_peer(id)
		return
	var room_id := match_rooms.join(id,verified["mission"],Time.get_ticks_msec())
	if room_id==0:
		_reject_peer(id)
		return
	pending.erase(id)
	_auth_accepted.rpc_id(id,verified["proof"])
	_send_progress(id)
	_dedicated_publish(room_id)

@rpc("authority","call_remote","reliable")
func _auth_accepted(proof: PackedByteArray) -> void:
	if not dedicated_remote or not connecting or auth_expected.size()!=32 or proof.size()!=32:
		return
	if not Crypto.new().constant_time_compare(auth_expected,proof):
		_failed()
		return
	auth_confirmed = true
	auth_expected.clear()
	auth_nonce.clear()

func _build_progress_dialog() -> void:
	progress_dialog = AcceptDialog.new()
	progress_dialog.title = "PERFIL ONLINE"
	add_child(progress_dialog)
	var rows := VBoxContainer.new()
	progress_dialog.add_child(rows)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(720,320)
	rows.add_child(scroll)
	progress_text = Label.new()
	progress_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(progress_text)
	friend_target = LineEdit.new()
	friend_target.placeholder_text = "Nome da conta ou tag do clã (3–12 caracteres)"
	friend_target.max_length = 24
	rows.add_child(friend_target)
	var commands := HBoxContainer.new()
	rows.add_child(commands)
	_button(commands,"CONVIDAR",_social.bind("request"))
	_button(commands,"ACEITAR",_social.bind("accept"))
	_button(commands,"RECUSAR",_social.bind("decline"))
	_button(commands,"REMOVER",_social.bind("remove"))
	var ranking_actions := HBoxContainer.new()
	rows.add_child(ranking_actions)
	_button(ranking_actions,"ENTRAR NO RANKING",_social.bind("rank_on"))
	_button(ranking_actions,"SAIR DO RANKING",_social.bind("rank_off"))
	_button(ranking_actions,"ATUALIZAR",_social.bind("refresh"))
	var clan_actions := HBoxContainer.new()
	rows.add_child(clan_actions)
	clan_action_picker = OptionButton.new()
	clan_action_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for caption in ["Criar clã (tag)","Convidar jogador","Aceitar convite (tag)","Recusar convite (tag)","Revogar convite","Promover oficial","Rebaixar oficial","Transferir liderança","Expulsar membro","Sair do clã","Dissolver clã (confirmar tag)","Publicar ranking do clã","Ocultar ranking do clã"]:
		clan_action_picker.add_item(caption)
	clan_actions.add_child(clan_action_picker)
	_button(clan_actions,"EXECUTAR",_clan_action)
func _clan_action() -> void:
	if clan_action_picker.selected>=0 and clan_action_picker.selected<CLAN_ACTIONS.size():
		_social(CLAN_ACTIONS[clan_action_picker.selected])
func _show_progress() -> void:
	if not auth_confirmed or peer==null:
		return
	_render_progress()
	progress_dialog.popup_centered()
	_social("refresh")
func _social(verb: String) -> void:
	if peer!=null and dedicated_remote and auth_confirmed and not room_active:
		_social_request.rpc_id(1,verb,friend_target.text.strip_edges())
func _render_progress() -> void:
	if not is_instance_valid(progress_text):
		return
	var row: Dictionary = progress_view.get("profile",{})
	if row.is_empty():
		progress_text.text = "Aguardando perfil do servidor."
		return
	var lines: PackedStringArray = ["XP %d · CRÉDITOS %d" % [int(row["xp"]),int(row["credits"])],"VITÓRIAS %d · DERROTAS %d · ABATES DA EQUIPE %d" % [int(row["wins"]),int(row["losses"]),int(row["team_kills"])],"Ranking: "+("visível" if row["ranked"] else "privado"),"AMIGOS: "+", ".join(PackedStringArray(row["friends"])),"CONVITES RECEBIDOS: "+", ".join(PackedStringArray(row["incoming"])),"","RANKING DE XP · TOP 20"]
	var number := 1
	for entry in progress_view.get("ranking",[]):
		lines.append("%d. %s · %d XP · %d vitórias" % [number,entry["name"],int(entry["xp"]),int(entry["wins"])])
		number += 1
	var clans: Dictionary = progress_view.get("clans",{})
	var mine: Dictionary = clans.get("clan",{})
	lines.append("")
	lines.append("CLÃ: "+str(mine.get("tag","sem clã")))
	if not mine.is_empty():
		lines.append("%d pontos · %d vitórias coletivas · %s" % [int(mine["score"]),int(mine["wins"]),"ranking público" if mine["ranked"] else "ranking privado"])
		for name in mine["members"]:
			lines.append("%s — %s" % [name,{"leader":"Líder","officer":"Oficial","member":"Membro"}[mine["members"][name]]])
		if mine.has("outgoing"):
			lines.append("Convites enviados: "+", ".join(PackedStringArray(mine["outgoing"])))
	lines.append("Convites de clãs: "+", ".join(PackedStringArray(clans.get("invites",[]))))
	lines.append("")
	lines.append("RANKING DE CLÃS · TOP 20")
	number = 1
	for entry in clans.get("ranking",[]):
		lines.append("%d. %s · %d pontos · %d vitórias" % [number,entry["tag"],int(entry["score"]),int(entry["wins"])])
		number += 1
	progress_text.text = "\n".join(lines)
func _send_progress(id: int) -> void:
	if identity.sessions.has(id):
		_receive_progress.rpc_id(id,progression.view(identity.sessions[id]))
@rpc("authority","call_remote","reliable")
func _receive_progress(view: Dictionary) -> void:
	if not dedicated_remote or not auth_confirmed or not view.get("profile") is Dictionary or not view.get("ranking") is Array or view["ranking"].size()>20:
		return
	var row: Dictionary = view["profile"]
	for counter in Progress.COUNTERS:
		if not Progress.valid_counter(row.get(counter,-1)):
			return
	if not row.get("ranked") is bool or not Progress.valid_links(row.get("friends"),auth_name) or not Progress.valid_links(row.get("incoming"),auth_name):
		return
	for entry in view["ranking"]:
		if not entry is Dictionary or not entry.get("name") is String or not Identity.valid_name(entry["name"]) or not Progress.valid_counter(entry.get("xp",-1)) or not Progress.valid_counter(entry.get("wins",-1)):
			return
	if not Clans.valid_view(view.get("clans"),auth_name):
		return
	progress_view = view.duplicate(true)
	_render_progress()
@rpc("any_peer","call_remote","reliable")
func _social_request(verb: String,target: String) -> void:
	if not dedicated or peer==null:
		return
	var id := multiplayer.get_remote_sender_id()
	var now := Time.get_ticks_msec()
	var group := match_rooms.group_for(id)
	if not _budget(id,"social") or not identity.sessions.has(id) or group.is_empty() or group["active"] or now-int(social_rate.get(id,-1000))<500 or verb.length()>24 or target.length()>24:
		return
	social_rate[id] = now
	var name: String = identity.sessions[id]
	if verb=="refresh":
		_send_progress(id)
	elif _social_target_busy(verb,target):
		_social_notice.rpc_id(id,"Jogador em partida. Tente depois.")
	elif progression.action(name,verb,target):
		for other in identity.sessions:
			_send_progress(other)
	else:
		_social_notice.rpc_id(id,"Solicitação não aplicada.")
func _social_target_busy(verb: String,target: String) -> bool:
	if verb not in ["clan_kick","clan_transfer","clan_promote","clan_demote"]:
		return false
	for id in identity.sessions:
		if identity.sessions[id]==target:
			return bool(match_rooms.group_for(id).get("active",false))
	return false
@rpc("authority","call_remote","reliable")
func _social_notice(message: String) -> void:
	if dedicated_remote and auth_confirmed and message.length()<=100 and is_instance_valid(progress_text):
		_render_progress()
		progress_text.text += "\n"+message
func _settle_room(group: Dictionary) -> void:
	if bool(group.get("settled",false)):
		return
	var names: Array = []
	for id in group["members"]:
		if not identity.sessions.has(id):
			return
		names.append(identity.sessions[id])
	var combat = group["state"].combat
	if progression.settle(group["match_key"],names,combat.result,combat.kills,group["mission"]):
		group["settled"] = true
		for id in group["members"]:
			_send_progress(id)
	else:
		# Fail closed: no client-side rewards, no pretend successful save.
		if not bool(group.get("save_error",false)):
			push_warning("Dedicated match result not persisted")
			group["save_error"] = true
func _dedicated_publish(room_id: int) -> void:
	var group: Dictionary = match_rooms.rooms.get(room_id,{})
	if group.is_empty():
		return
	var names := {}
	for id in group["members"]:
		names[id] = identity.sessions.get(id,"operador")
	for id in group["members"]:
		_receive_roster.rpc_id(id,group["members"],true,group["mission"],int(group["deadline"])>0,names)

func _dedicated_stop(room_id: int) -> void:
	var group: Dictionary = match_rooms.rooms.get(room_id,{})
	if group.is_empty() or not group["active"]:
		return
	for id in group["members"]:
		_end_room.rpc_id(id,group["generation"])
	print("COLAPSO DEDICATED MATCH END room=%d session=%d result=%d" % [room_id,group["generation"],group["state"].combat.result])
	match_rooms.stop(room_id,Time.get_ticks_msec())
	_dedicated_publish(room_id)

func _dedicated_leave(id: int) -> void:
	guard.remove(id)
	identity.remove(id)
	social_rate.erase(id)
	pending.erase(id)
	ready_cooldown.erase(id)
	var room_id := match_rooms.remove(id)
	var group: Dictionary = match_rooms.rooms.get(room_id,{})
	if not group.is_empty() and group["active"] and group["members"].size()<2:
		_dedicated_stop(room_id)
	else:
		_dedicated_publish(room_id)

func _peer_left(id: int) -> void:
	if dedicated:
		_dedicated_leave(id)
		return
	if multiplayer.is_server() and peer != null:
		pending.erase(id)
		ready_cooldown.erase(id)
		peer_seen.erase(id)
		ping_rate.erase(id)
		reload_rate.erase(id)
		members.erase(id)
		start_deadline = 0
		if room_active:
			net_state.remove(id)
			if members.size()<2:
				_stop_room()
				return
		_publish()

func _toggle_ready() -> void:
	if peer == null or connecting or room_active:
		return
	var id := multiplayer.get_unique_id()
	if not members.has(id):
		return
	var desired := not bool(members[id])
	if multiplayer.is_server():
		members[id] = desired
		_publish()
	else:
		_request_ready.rpc_id(1,desired)

@rpc("any_peer","call_remote","reliable")
func _request_ready(value: bool) -> void:
	if not multiplayer.is_server() or peer == null or room_active:
		return
	var sender := multiplayer.get_remote_sender_id()
	var now := Time.get_ticks_msec()
	if dedicated:
		if not _budget(sender,"ready"):
			return
		if now-int(ready_cooldown.get(sender,-1000))>=200 and match_rooms.ready(sender,value):
			ready_cooldown[sender] = now
			_dedicated_publish(int(match_rooms.assignments[sender]))
		return
	if members.has(sender) and now-int(ready_cooldown.get(sender,-1000))>=200:
		ready_cooldown[sender] = now
		members[sender] = value
		_publish()

func _publish() -> void:
	_receive_roster.rpc(members,dedicated,dedicated_mission,start_deadline>0,{})
	_refresh("Lobby ativo · marque pronto para iniciar o combate.")

@rpc("authority","call_remote","reliable")
func _receive_roster(snapshot: Dictionary,server_only: bool,mission: String,starting: bool,names: Dictionary) -> void:
	if server_only and not auth_confirmed:
		return
	if names.size()>MAX_PLAYERS:
		return
	for id in names:
		if not snapshot.has(id) or not names[id] is String or not Identity.valid_name(names[id]):
			return
	if snapshot.size()>MAX_PLAYERS or snapshot.has(1)==server_only or server_only!=dedicated_remote or not snapshot.has(multiplayer.get_unique_id()) or mission not in NetState.Combat.MODES:
		return
	for id in snapshot:
		if not id is int or id<=0 or not snapshot[id] is bool:
			return
	connecting = false
	members = snapshot.duplicate()
	display_names = names.duplicate()
	if server_only:
		mission_picker.select(NetState.Combat.MODES.find(mission))
	_refresh("Servidor dedicado · início automático em 3s." if starting else ("Servidor dedicado · confirme pronto." if server_only else "Lobby ativo · marque pronto para iniciar o combate."))

func _refresh(message: String) -> void:
	if dedicated:
		return
	status.text = message
	var lines: PackedStringArray = ["ESQUADRÃO  ·  %d / %d" % [members.size(),MAX_PLAYERS]]
	for id in members:
		lines.append("%s  |  %s" % ["ANFITRIÃO" if id == 1 else str(display_names.get(id,"OPERADOR "+str(id))),"PRONTO" if members[id] else "AGUARDANDO"])
	roster.text = "\n".join(lines)
	host_button.disabled = peer != null
	join_button.disabled = peer != null
	online_button.disabled = peer != null
	server_port.editable = peer == null
	account_name.editable = peer == null
	account_key.editable = peer == null
	progress_button.disabled = not dedicated_remote or not auth_confirmed or connecting
	address.editable = peer == null
	ready_button.disabled = peer == null or connecting or not members.has(multiplayer.get_unique_id())
	leave_button.disabled = peer == null
	start_button.disabled = not _can_start()
	mission_picker.disabled = peer!=null and (not multiplayer.is_server() or room_active)

func _can_start() -> bool:
	if peer==null or not multiplayer.is_server() or room_active or members.size()<2 or not pending.is_empty():
		return false
	for id in members:
		if not bool(members[id]):
			return false
	return true

func _start_room() -> void:
	if not _can_start():
		return
	session_id += 1
	peer.refuse_new_connections = true
	net_state.reset(members.keys(),dedicated_mission if dedicated else NetState.Combat.MODES[mission_picker.selected])
	_enter_room(session_id,net_state.snapshot())
	if dedicated:
		print("COLAPSO DEDICATED MATCH players=%d session=%d" % [members.size(),session_id])
	else:
		room.apply_combat(net_state.combat.snapshot())
	_begin_room.rpc(session_id,net_state.snapshot(),net_state.combat.snapshot())

@rpc("authority","call_remote","reliable")
func _begin_room(generation: int,initial: Dictionary,combat_snapshot: Dictionary) -> void:
	if peer==null or room_active or generation<=session_id or not NetState.valid_snapshot(initial) or not initial.has(multiplayer.get_unique_id()) or not NetState.Combat.valid_snapshot(combat_snapshot):
		return
	_enter_room(generation,initial)
	room.apply_combat(combat_snapshot)

func _enter_room(generation: int,initial: Dictionary) -> void:
	session_id = generation
	sequence = 0
	input_clock = 0.0
	snapshot_clock = 0.0
	snapshot_seq = 0
	last_snapshot_seq = -1
	room_active = true
	link.reset(Time.get_ticks_msec())
	peer_seen.clear()
	ping_rate.clear()
	reload_rate.clear()
	for id in members:
		peer_seen[id] = Time.get_ticks_msec()
	start_deadline = 0
	result_deadline = 0
	if dedicated:
		return
	if is_instance_valid(progress_dialog):
		progress_dialog.hide()
	lobby_view.hide()
	room = load("res://systems/coop_room.gd").new()
	room.local_id = multiplayer.get_unique_id()
	add_child(room)
	room.apply_snapshot(initial)
	room.leave_requested.connect(_leave_room)

func _leave_room() -> void:
	if multiplayer.is_server():
		_stop_room()
	else:
		_disconnect()

func _stop_room() -> void:
	if not room_active or not multiplayer.is_server():
		return
	_end_room.rpc(session_id)
	if dedicated:
		print("COLAPSO DEDICATED MATCH END session=%d result=%d" % [session_id,net_state.combat.result])
	_clear_room()
	peer.refuse_new_connections = false
	for id in members:
		members[id] = false
	_publish()

@rpc("authority","call_remote","reliable")
func _end_room(generation: int) -> void:
	if room_active and generation==session_id:
		_clear_room()

func _clear_room() -> void:
	room_active = false
	start_deadline = 0
	result_deadline = 0
	peer_seen.clear()
	ping_rate.clear()
	reload_rate.clear()
	if is_instance_valid(room):
		room.controls.enabled = false
		room.controls.reset()
		room.hide()
		room.queue_free()
	room = null
	net_state.reset([])
	if is_instance_valid(lobby_view):
		lobby_view.show()

@rpc("any_peer","call_remote","unreliable_ordered")
func _input_packet(generation: int,number: int,direction: Vector2,aim: Vector2,fire: bool,reload: bool,interact: bool) -> void:
	if dedicated:
		var id := multiplayer.get_remote_sender_id()
		if _budget(id,"input") and match_rooms.accepts(id,generation):
			var group := match_rooms.group_for(id)
			if group["state"].accept(id,number,direction,aim,fire,reload,interact):
				group["seen"][id] = Time.get_ticks_msec()
		return
	if not room_active or not multiplayer.is_server() or generation!=session_id:
		return
	var sender := multiplayer.get_remote_sender_id()
	if net_state.accept(sender,number,direction,aim,fire,reload,interact):
		peer_seen[sender] = Time.get_ticks_msec()

@rpc("authority","call_remote","unreliable_ordered")
func _state_packet(generation: int,number: int,packet: PackedByteArray) -> void:
	if not room_active or generation!=session_id or number<=last_snapshot_seq:
		return
	var decoded := Codec.decode(packet)
	if decoded.is_empty() or not decoded["players"].has(multiplayer.get_unique_id()) or not link.observe(number,packet.size(),Time.get_ticks_msec()):
		return
	last_snapshot_seq = number
	room.apply_snapshot(decoded["players"])
	room.apply_combat(decoded["combat"])

@rpc("any_peer","call_remote","unreliable")
func _ping(generation: int,stamp: int) -> void:
	if dedicated:
		var sender := multiplayer.get_remote_sender_id()
		var tick := Time.get_ticks_msec()
		if _budget(sender,"ping") and stamp>=0 and match_rooms.accepts(sender,generation):
			var group := match_rooms.group_for(sender)
			if tick-int(group["ping"].get(sender,-1000))>=500:
				group["ping"][sender] = tick
				_pong.rpc_id(sender,generation,stamp)
		return
	if not room_active or not multiplayer.is_server() or generation!=session_id:
		return
	var id := multiplayer.get_remote_sender_id()
	var now := Time.get_ticks_msec()
	if not members.has(id) or stamp<0 or now-int(ping_rate.get(id,-1000))<500:
		return
	ping_rate[id] = now
	_pong.rpc_id(id,generation,stamp)

@rpc("authority","call_remote","unreliable")
func _pong(generation: int,stamp: int) -> void:
	if room_active and generation==session_id:
		link.pong(stamp,Time.get_ticks_msec())

@rpc("any_peer","call_remote","reliable")
func _reload_request(generation: int) -> void:
	if dedicated:
		var sender := multiplayer.get_remote_sender_id()
		var tick := Time.get_ticks_msec()
		if _budget(sender,"reload") and match_rooms.accepts(sender,generation):
			var group := match_rooms.group_for(sender)
			if group["state"].combat.result==0 and tick-int(group["reload"].get(sender,-1000))>=250:
				group["reload"][sender] = tick
				group["state"].combat.begin_reload(sender)
		return
	if not room_active or not multiplayer.is_server() or generation!=session_id or net_state.combat.result!=0:
		return
	var id := multiplayer.get_remote_sender_id()
	var now := Time.get_ticks_msec()
	if not members.has(id) or now-int(reload_rate.get(id,-1000))<250:
		return
	reload_rate[id] = now
	net_state.combat.begin_reload(id)

func _dedicated_tick(delta: float) -> void:
	var now := Time.get_ticks_msec()
	if now-security_clock>=1000:
		security_clock = now
		guard.prune(now)
		for id in match_rooms.assignments.keys():
			var group := match_rooms.group_for(id)
			if not group.get("active",false) and guard.idle(id,now):
				_dedicated_leave(id)
				peer.disconnect_peer(id)
	for id in pending.keys():
		if now>int(pending[id]):
			_reject_peer(id)
	for room_id in match_rooms.rooms.keys():
		if not match_rooms.rooms.has(room_id):
			continue
		var group: Dictionary = match_rooms.rooms[room_id]
		if not group["active"]:
			if MatchRooms.can_start(group):
				if int(group["deadline"])==0:
					group["deadline"] = now+MatchRooms.START_MS
					_dedicated_publish(room_id)
				elif now>=int(group["deadline"]) and match_rooms.start(room_id,now):
					group["match_key"] = Crypto.new().generate_random_bytes(16).hex_encode()
					group["settled"] = false
					group["save_error"] = false
					print("COLAPSO DEDICATED MATCH players=%d room=%d session=%d mission=%s" % [group["members"].size(),room_id,group["generation"],group["mission"]])
					for id in group["members"]:
						_begin_room.rpc_id(id,group["generation"],group["state"].snapshot(),group["state"].combat.snapshot())
			continue
		for id in group["seen"].keys():
			if now-int(group["seen"][id])>Link.PEER_TIMEOUT_MS:
				_dedicated_leave(id)
				peer.disconnect_peer(id)
		if not match_rooms.rooms.has(room_id) or not group["active"]:
			continue
		group["state"].step(delta)
		if group["state"].combat.result!=0:
			if int(group["result_deadline"])==0:
				_settle_room(group)
				group["result_deadline"] = now+MatchRooms.RESULT_MS
			elif now>=int(group["result_deadline"]):
				_dedicated_stop(room_id)
				continue
		group["clock"] = float(group["clock"])+delta
		if float(group["clock"])>=NetState.SNAPSHOT_PERIOD:
			group["clock"] = fmod(float(group["clock"]),NetState.SNAPSHOT_PERIOD)
			group["seq"] += 1
			var packet := Codec.encode(group["state"].snapshot(),group["state"].combat.snapshot())
			if not packet.is_empty():
				for id in group["members"]:
					_state_packet.rpc_id(id,group["generation"],group["seq"],packet)

func _physics_process(delta: float) -> void:
	if peer==null:
		return
	if dedicated:
		_dedicated_tick(delta)
		return
	if multiplayer.is_server():
		for id in pending.keys():
			if Time.get_ticks_msec()>int(pending[id]):
				pending.erase(id)
				peer.disconnect_peer(id)
				_refresh("Conexão sem validação encerrada.")
	if not room_active:
		if dedicated:
			var tick := Time.get_ticks_msec()
			if _can_start():
				if start_deadline==0:
					start_deadline = tick+START_DELAY_MS
					_publish()
				elif tick>=start_deadline:
					_start_room()
			elif start_deadline!=0:
				start_deadline = 0
				_publish()
		return
	var now := Time.get_ticks_msec()
	if multiplayer.is_server():
		for id in peer_seen.keys():
			if id!=1 and now-int(peer_seen[id])>Link.PEER_TIMEOUT_MS:
				peer_seen.erase(id)
				peer.disconnect_peer(id)
				if not room_active:
					return
	else:
		if link.timed_out(now):
			_failed()
			return
		if link.should_ping(now):
			_ping.rpc_id(1,session_id,link.start_ping(now))
		room.network_ping = link.ping_ms
		room.network_gaps = link.gap_percent()
	if not dedicated:
		input_clock += delta
	if not dedicated and input_clock>=NetState.INPUT_PERIOD:
		input_clock = fmod(input_clock,NetState.INPUT_PERIOD)
		sequence += 1
		var direction: Vector2 = room.movement()
		var aim: Vector2 = room.aim_direction()
		var fire: bool = room.firing()
		var reload: bool = room.take_reload()
		var interact: bool = room.interacting()
		if multiplayer.is_server():
			net_state.accept(1,sequence,direction,aim,fire,reload,interact)
		else:
			_input_packet.rpc_id(1,session_id,sequence,direction,aim,fire,reload,interact)
			if reload:
				_reload_request.rpc_id(1,session_id)
	if multiplayer.is_server():
		net_state.step(delta)
		if dedicated and net_state.combat.result!=0:
			if result_deadline==0:
				result_deadline = now+RESULT_DELAY_MS
			elif now>=result_deadline:
				_stop_room()
				return
		snapshot_clock += delta
		if snapshot_clock>=NetState.SNAPSHOT_PERIOD:
			snapshot_clock = fmod(snapshot_clock,NetState.SNAPSHOT_PERIOD)
			snapshot_seq += 1
			var snapshot := net_state.snapshot()
			var combat_snapshot: Dictionary = net_state.combat.snapshot()
			if not dedicated:
				room.apply_snapshot(snapshot)
				room.apply_combat(combat_snapshot)
			var packet := Codec.encode(snapshot,combat_snapshot)
			if not packet.is_empty():
				if not dedicated:
					room.network_payload = packet.size()
				_state_packet.rpc(session_id,snapshot_seq,packet)

func _disconnect() -> void:
	_close_peer()
	_refresh("Desconectado. Modo offline preservado.")

func _failed() -> void:
	_close_peer()
	_refresh("Conexão interrompida ou indisponível. Você pode tentar novamente.")

func _close_peer() -> void:
	_clear_room()
	var old_peer := peer
	peer = null
	if old_peer != null:
		multiplayer.multiplayer_peer = null
		old_peer.close()
	connecting = false
	dedicated_remote = false
	secure_transport = false
	auth_confirmed = false
	auth_nonce.clear()
	auth_expected.clear()
	auth_name = ""
	auth_mission = ""
	display_names.clear()
	progress_view.clear()
	if is_instance_valid(progress_dialog):
		progress_dialog.hide()
	session_id = 0
	pending.clear()
	ready_cooldown.clear()
	members.clear()

func _back() -> void:
	_close_peer()
	get_tree().change_scene_to_file("res://scenes/menu.tscn")

func _exit_tree() -> void:
	_close_peer()
