extends Control
# Local/direct ENet transport prototype. This scene never starts offline gameplay
# with a live peer, and never writes campaign or economy data.
const UI = preload("res://systems/ui_theme.gd")
const Atlas = preload("res://systems/ui_atlas.gd")
const Branding = preload("res://systems/branding.gd")
const PORT := 24560
const MAX_PLAYERS := 4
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

func _ready() -> void:
	theme = UI.build()
	Branding.add_backdrop(self,Branding.WALLPAPER,0.80)
	var center := CenterContainer.new()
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
	description.text = "Lobby experimental · até 4 participantes · conexão direta\nCombate cooperativo, matchmaking público e contas ainda indisponíveis."
	rows.add_child(description)
	address = LineEdit.new()
	address.placeholder_text = "IP do anfitrião (mesma rede Wi-Fi)"
	address.max_length = 253
	address.custom_minimum_size.y = 48
	rows.add_child(address)
	var actions := HBoxContainer.new()
	rows.add_child(actions)
	host_button = _button(actions,"CRIAR LOBBY LAN",_host)
	join_button = _button(actions,"ENTRAR POR IP",_join)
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
	ready_button = _button(commands,"ALTERAR PRONTO",_toggle_ready)
	leave_button = _button(commands,"DESCONECTAR",_disconnect)
	Atlas.icon(ready_button,"icon_confirm",24)
	Atlas.icon(leave_button,"icon_exit",24)
	_button(commands,"VOLTAR",_back)
	multiplayer.peer_connected.connect(_peer_joined)
	multiplayer.peer_disconnected.connect(_peer_left)
	multiplayer.connected_to_server.connect(_connected)
	multiplayer.connection_failed.connect(_failed)
	multiplayer.server_disconnected.connect(_failed)
	_refresh("Offline. Crie um lobby ou informe o IP do anfitrião.")

func _button(parent: Control, caption: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size.y = 48
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(callback)
	parent.add_child(b)
	return b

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
	_refresh("Lobby aberto na porta UDP %d. Compartilhe seu IP local." % PORT)

func _join() -> void:
	if peer != null:
		return
	var ip := address.text.strip_edges()
	if not ip.is_valid_ip_address():
		_refresh("Informe um endereço IP válido do anfitrião.")
		return
	var candidate := ENetMultiplayerPeer.new()
	var result := candidate.create_client(ip,PORT)
	if result != OK:
		_refresh("Falha ao iniciar conexão (%d)." % result)
		return
	peer = candidate
	connecting = true
	multiplayer.multiplayer_peer = peer
	_refresh("Conectando…")
	var attempt := peer
	await get_tree().create_timer(12.0).timeout
	if is_instance_valid(self) and peer == attempt and connecting:
		_failed()

func _connected() -> void:
	connecting = false
	_refresh("Conectado ao anfitrião. Aguardando lista de jogadores.")

func _peer_joined(id: int) -> void:
	if not multiplayer.is_server() or peer == null:
		return
	if members.size() >= MAX_PLAYERS:
		peer.disconnect_peer(id)
		return
	members[id] = false
	_publish()

func _peer_left(id: int) -> void:
	if multiplayer.is_server() and peer != null:
		members.erase(id)
		_publish()

func _toggle_ready() -> void:
	if peer == null or connecting:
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
	if not multiplayer.is_server() or peer == null:
		return
	var sender := multiplayer.get_remote_sender_id()
	if members.has(sender):
		members[sender] = value
		_publish()

func _publish() -> void:
	_receive_roster.rpc(members)
	_refresh("Lobby ativo · combate cooperativo ainda em desenvolvimento.")

@rpc("authority","call_remote","reliable")
func _receive_roster(snapshot: Dictionary) -> void:
	if snapshot.size() > MAX_PLAYERS:
		return
	members = snapshot.duplicate()
	_refresh("Lobby ativo · combate cooperativo ainda em desenvolvimento.")

func _refresh(message: String) -> void:
	status.text = message
	var lines: PackedStringArray = ["ESQUADRÃO  ·  %d / %d" % [members.size(),MAX_PLAYERS]]
	for id in members:
		lines.append("%s  |  %s" % ["ANFITRIÃO" if id == 1 else "OPERADOR "+str(id),"PRONTO" if members[id] else "AGUARDANDO"])
	roster.text = "\n".join(lines)
	host_button.disabled = peer != null
	join_button.disabled = peer != null
	address.editable = peer == null
	ready_button.disabled = peer == null or connecting or not members.has(multiplayer.get_unique_id())
	leave_button.disabled = peer == null

func _disconnect() -> void:
	_close_peer()
	_refresh("Desconectado. Modo offline preservado.")

func _failed() -> void:
	_close_peer()
	_refresh("Conexão interrompida ou indisponível. Você pode tentar novamente.")

func _close_peer() -> void:
	if peer != null:
		peer.close()
		multiplayer.multiplayer_peer = null
		peer = null
	connecting = false
	members.clear()

func _back() -> void:
	_close_peer()
	get_tree().change_scene_to_file("res://scenes/menu.tscn")

func _exit_tree() -> void:
	_close_peer()
