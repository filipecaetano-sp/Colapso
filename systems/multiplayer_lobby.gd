extends Control
# Local/direct ENet transport prototype. This scene never starts offline gameplay
# with a live peer, and never writes campaign or economy data.
const NetState = preload("res://systems/coop_state.gd")
const Codec = preload("res://systems/coop_codec.gd")
const Link = preload("res://systems/coop_link.gd")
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
var peer: ENetMultiplayerPeer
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
	description.text = "LAN ou servidor dedicado de teste · 2–4 operadores\nServidor público e contas ainda indisponíveis."
	rows.add_child(description)
	address = LineEdit.new()
	address.placeholder_text = "IP do anfitrião LAN ou servidor dedicado"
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
	var candidate := ENetMultiplayerPeer.new()
	candidate.set_bind_ip(bind)
	var result := candidate.create_server(port,MAX_PLAYERS)
	if result!=OK:
		push_error("Dedicated listen failed: "+str(result))
		get_tree().quit(2)
		return
	peer = candidate
	multiplayer.multiplayer_peer = peer
	members.clear()
	print("COLAPSO DEDICATED LISTENING port=%d protocol=%d mission=%s" % [port,NetState.PROTOCOL,dedicated_mission])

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
	_connect_to(int(server_port.value),true)

func _connect_to(port: int,server_only: bool) -> void:
	if peer != null:
		return
	var ip := address.text.strip_edges()
	if not ip.is_valid_ip_address():
		_refresh("Informe um endereço IP válido do anfitrião.")
		return
	var candidate := ENetMultiplayerPeer.new()
	var result := candidate.create_client(ip,port)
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
	_hello.rpc_id(1,NetState.PROTOCOL,str(ProjectSettings.get_setting("application/config/version")),dedicated_remote)

func _peer_joined(id: int) -> void:
	if not multiplayer.is_server() or peer == null:
		return
	if room_active or members.size()+pending.size()>=MAX_PLAYERS:
		peer.disconnect_peer(id)
		return
	pending[id] = Time.get_ticks_msec()+6000

@rpc("any_peer","call_remote","reliable")
func _hello(protocol: int,version: String,server_only: bool) -> void:
	if not multiplayer.is_server() or peer==null:
		return
	var sender := multiplayer.get_remote_sender_id()
	if not pending.has(sender):
		return
	pending.erase(sender)
	if protocol!=NetState.PROTOCOL or version!=str(ProjectSettings.get_setting("application/config/version")) or room_active or server_only!=dedicated:
		peer.disconnect_peer(sender)
		return
	members[sender] = false
	start_deadline = 0
	_publish()

func _peer_left(id: int) -> void:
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
	if members.has(sender) and now-int(ready_cooldown.get(sender,-1000))>=200:
		ready_cooldown[sender] = now
		members[sender] = value
		_publish()

func _publish() -> void:
	_receive_roster.rpc(members,dedicated,dedicated_mission,start_deadline>0)
	_refresh("Lobby ativo · marque pronto para iniciar o combate.")

@rpc("authority","call_remote","reliable")
func _receive_roster(snapshot: Dictionary,server_only: bool,mission: String,starting: bool) -> void:
	if snapshot.size()>MAX_PLAYERS or snapshot.has(1)==server_only or server_only!=dedicated_remote or not snapshot.has(multiplayer.get_unique_id()) or mission not in NetState.Combat.MODES:
		return
	for id in snapshot:
		if not id is int or id<=0 or not snapshot[id] is bool:
			return
	connecting = false
	members = snapshot.duplicate()
	if server_only:
		mission_picker.select(NetState.Combat.MODES.find(mission))
	_refresh("Servidor dedicado · início automático em 3s." if starting else ("Servidor dedicado · confirme pronto." if server_only else "Lobby ativo · marque pronto para iniciar o combate."))

func _refresh(message: String) -> void:
	if dedicated:
		return
	status.text = message
	var lines: PackedStringArray = ["ESQUADRÃO  ·  %d / %d" % [members.size(),MAX_PLAYERS]]
	for id in members:
		lines.append("%s  |  %s" % ["ANFITRIÃO" if id == 1 else "OPERADOR "+str(id),"PRONTO" if members[id] else "AGUARDANDO"])
	roster.text = "\n".join(lines)
	host_button.disabled = peer != null
	join_button.disabled = peer != null
	online_button.disabled = peer != null
	server_port.editable = peer == null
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
	if not room_active or not multiplayer.is_server() or generation!=session_id or net_state.combat.result!=0:
		return
	var id := multiplayer.get_remote_sender_id()
	var now := Time.get_ticks_msec()
	if not members.has(id) or now-int(reload_rate.get(id,-1000))<250:
		return
	reload_rate[id] = now
	net_state.combat.begin_reload(id)

func _physics_process(delta: float) -> void:
	if peer==null:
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
	session_id = 0
	pending.clear()
	ready_cooldown.clear()
	members.clear()

func _back() -> void:
	_close_peer()
	get_tree().change_scene_to_file("res://scenes/menu.tscn")

func _exit_tree() -> void:
	_close_peer()
