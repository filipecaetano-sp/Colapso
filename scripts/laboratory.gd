extends Node2D

const Operator = preload("res://scripts/operator.gd")
const TwinStick = preload("res://scripts/twin_stick.gd")
const Prop = preload("res://scripts/room_prop.gd")
var props: Array[RoomProp] = []
var door: RoomProp
var interaction_pending := false
var reload_pending := false
var switch_pending := false
var grenade_pending := false
var combat: LabCombat
var targets: Array[LabTarget] = []
var ammo_label: Label
var status_label: Label
var operator: LabOperator
var sticks: LabTwinStick
var collider_count := 0
var ready_for_test := false
var world_size := Vector2.ZERO
var camera: Camera2D
var camera_lead := Vector2.ZERO
var encounter: LabEncounter
var encounter_pending := false
var encounter_button: Button
var encounter_label: Label
var room_label: Label
var room_root: Node2D
var room_manager: LabRoomManager
var loading_label: Label
var route_panel: PanelContainer
var route_options: VBoxContainer
var route_confirm: Button
var route_selected := ""
var route_buttons: Dictionary = {}
var route_cancel: Button
var checkpoint_enabled := true
var checkpoint_path := "user://quarantine_checkpoint"
var checkpoint: LabCheckpoint
var saved_boundary := ""
var save_notice := ""
var save_retry_at := 0

func _ready() -> void:
	assert(LabRoomCatalog.validate_graph())
	var reception_data := LabRoomCatalog.read_manifest("reception")
	if reception_data.is_empty():
		push_error("Missing Blender spatial manifest")
		get_tree().quit(2)
		return
	y_sort_enabled = true
	room_manager = LabRoomManager.new()
	room_manager.lab = self
	add_child(room_manager)
	checkpoint = LabCheckpoint.new(checkpoint_path)
	var restored: Dictionary = checkpoint.read_latest() if checkpoint_enabled else {}
	var initial_status := "idle"
	if not restored.is_empty():
		assert(room_manager.run.restore(restored))
		initial_status = str(restored["status"])
		saved_boundary = initial_status
		save_notice = "Backup recuperado" if checkpoint.recovered else "Checkpoint recuperado"
	elif not checkpoint.last_error.is_empty():
		save_notice = checkpoint.last_error
	var id := room_manager.run.current_id
	var data: Dictionary = reception_data if id=="reception" else LabRoomCatalog.read_manifest(id)
	if data.is_empty():
		push_error("Saved room manifest unavailable; checkpoint preserved")
		get_tree().quit(2)
		return
	_create_room(id,data)
	operator = Operator.new()
	operator.position = Vector2(float(data["spawn"][0]),float(data["spawn"][1]))
	operator.configure(reception_data["operator"])
	add_child(operator)
	_create_targets()
	combat = LabCombat.new()
	combat.operator = operator
	add_child(combat)
	if not restored.is_empty():
		assert(combat.restore_supply(room_manager.run.arsenal))
	camera = Camera2D.new()
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 9.0
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(world_size.x)
	camera.limit_bottom = int(world_size.y)
	operator.add_child(camera)
	camera.make_current()
	camera.reset_smoothing()
	operator.reset_physics_interpolation()
	LabInfected.warm_art()
	_create_encounter(room_manager.run.health)
	encounter.state = initial_status
	_build_hud()
	room_label.text = str(LabRoomCatalog.definition(id)["title"])+"  •  "+str(ProjectSettings.get_setting("application/config/version"))
	ready_for_test = true
	if restored.is_empty() and checkpoint_enabled and not checkpoint.had_files:
		_save_boundary("idle")
	print("PASS laboratory loaded: ",collider_count," footprints; ",operator.frames.size()," directions; layered room and interaction")
	if OS.has_feature("android") and OS.is_debug_build() and FileAccess.file_exists("user://colapso-ci-capture.request"):
		_capture_ci_frame(str(data.get("visual_revision","missing")))

func _create_room(id: String,data: Dictionary) -> void:
	world_size = Vector2(float(data["size"][0]),float(data["size"][1]))
	room_root = Node2D.new()
	room_root.name = "Room_"+id
	room_root.y_sort_enabled = true
	add_child(room_root)
	var backdrop := Sprite2D.new()
	backdrop.texture = load(str(LabRoomCatalog.definition(id)["backdrop"])) as Texture2D
	assert(backdrop.texture!=null)
	backdrop.centered = false
	backdrop.z_index = -10
	room_root.add_child(backdrop)
	for entry in data["objects"]:
		var prop := Prop.new()
		prop.name = str(entry["id"])
		room_root.add_child(prop)
		prop.configure(entry)
		props.append(prop)
		if prop.kind=="door":
			door = prop
		collider_count += 1

func _create_targets() -> void:
	for offset in [Vector2(0,-230),Vector2(-180,-45)]:
		var dummy := LabTarget.new()
		dummy.position = operator.position+offset
		room_root.add_child(dummy)
		targets.append(dummy)

func _create_encounter(life: int) -> void:
	encounter = LabEncounter.new()
	encounter.lab = self
	encounter.health = life
	room_root.add_child(encounter)

func _freeze_for_transition() -> void:
	route_panel.hide()
	route_selected = ""
	sticks.reset()
	sticks.set_process_input(false)
	operator.velocity = Vector2.ZERO
	interaction_pending = false
	reload_pending = false
	switch_pending = false
	grenade_pending = false
	encounter_pending = false
	loading_label.visible = true
	loading_label.text = "CARREGANDO PRÓXIMO AMBIENTE..."

func _replace_room(id: String,data: Dictionary,life: int) -> void:
	combat.clear_room_effects()
	var old := room_root
	# Remove the whole room at once: bodies, targets, enemies, navigation,
	# warning markers, texture-owning sprites and their signals.
	props.clear()
	targets.clear()
	door = null
	encounter = null
	collider_count = 0
	remove_child(old)
	old.queue_free()
	_create_room(id,data)
	operator.position = Vector2(float(data["spawn"][0]),float(data["spawn"][1]))
	operator.velocity = Vector2.ZERO
	operator.update_animation(0.0,Vector2.ZERO,Vector2.UP)
	operator.reset_physics_interpolation()
	camera_lead = Vector2.ZERO
	camera.position = Vector2.ZERO
	camera.limit_right = int(world_size.x)
	camera.limit_bottom = int(world_size.y)
	camera.reset_smoothing()
	camera.reset_physics_interpolation()
	_create_targets()
	_create_encounter(life)
	room_label.text = str(LabRoomCatalog.definition(id)["title"])+"  •  "+str(ProjectSettings.get_setting("application/config/version"))

func _resume_after_transition() -> void:
	sticks.reset()
	sticks.set_process_input(true)
	loading_label.visible = false

func _build_hud() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)
	sticks = TwinStick.new()
	ui.add_child(sticks)
	sticks.interact_requested.connect(_interact)
	sticks.reload_requested.connect(_reload)
	sticks.switch_requested.connect(_switch_weapon)
	sticks.grenade_requested.connect(_grenade)
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.position = Vector2(18,18)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025,0.04,0.04,0.87)
	style.corner_radius_top_left = 5
	style.corner_radius_top_right = 5
	style.corner_radius_bottom_left = 5
	style.corner_radius_bottom_right = 5
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 9
	style.content_margin_bottom = 9
	panel.add_theme_stylebox_override("panel",style)
	ui.add_child(panel)
	var text := VBoxContainer.new()
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(text)
	var title := Label.new()
	title.text = "COLAPSO  /  QUARENTENA"
	title.add_theme_font_size_override("font_size",20)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(title)
	room_label = Label.new()
	room_label.text = "RECEPÇÃO  •  "+str(ProjectSettings.get_setting("application/config/version"))
	room_label.add_theme_font_size_override("font_size",14)
	room_label.modulate = Color(0.68,0.77,0.74)
	room_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(room_label)
	ammo_label = Label.new()
	ammo_label.text = "FUZIL  30 / 090"
	ammo_label.add_theme_font_size_override("font_size",19)
	ammo_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(ammo_label)
	status_label = Label.new()
	status_label.text = "Alvos: 0 / 0"
	status_label.add_theme_font_size_override("font_size",13)
	status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(status_label)
	encounter_label = Label.new()
	encounter_label.text = "VIDA 100  |  Treino livre"
	encounter_label.add_theme_font_size_override("font_size",14)
	encounter_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(encounter_label)
	encounter_button = Button.new()
	ui.add_child(encounter_button)
	encounter_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	encounter_button.offset_left = -220
	encounter_button.offset_right = -18
	encounter_button.offset_top = 18
	encounter_button.offset_bottom = 68
	encounter_button.text = "INICIAR HORDAS"
	encounter_button.focus_mode = Control.FOCUS_NONE
	encounter_button.pressed.connect(_request_encounter)
	loading_label = Label.new()
	ui.add_child(loading_label)
	loading_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	loading_label.offset_left = -220
	loading_label.offset_right = 220
	loading_label.offset_top = -30
	loading_label.offset_bottom = 30
	loading_label.add_theme_font_size_override("font_size",20)
	loading_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	loading_label.visible = false
	_build_route_panel(ui)

func _physics_process(delta: float) -> void:
	if not ready_for_test or room_manager.transitioning or route_panel.visible:
		return
	if encounter_pending:
		encounter_pending = false
		if encounter.state=="lost" or (encounter.state=="won" and LabRoomCatalog.next_rooms(room_manager.run.current_id).is_empty()):
			if _prepare_new_run():
				get_tree().reload_current_scene.call_deferred()
			return
		elif encounter.state=="idle":
			if _save_boundary("idle"):
				encounter.start(int(LabRoomCatalog.definition(room_manager.run.current_id)["waves"]),false)
	var movement := sticks.movement
	var aim := sticks.aim
	if not OS.has_feature("mobile"):
		movement = Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
		aim = operator.global_position.direction_to(get_global_mouse_position())
	var visual_aim := aim
	if OS.has_feature("mobile") and sticks.right_id>=0 and aim.is_zero_approx():
		visual_aim = operator.facing
	operator.advance(delta,movement,visual_aim)
	var trigger := sticks.firing if OS.has_feature("mobile") else (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not encounter_button.get_global_rect().has_point(get_viewport().get_mouse_position()))
	if switch_pending:
		if encounter.state!="lost":
			combat.cycle_weapon()
		switch_pending = false
	if grenade_pending:
		if encounter.state!="lost":
			combat.throw_grenade(aim if aim.length_squared()>0.25 else operator.facing)
		grenade_pending = false
	if reload_pending:
		if encounter.state!="lost":
			combat.request_reload()
		reload_pending = false
	combat.advance(delta,trigger and encounter.state!="lost",aim)
	encounter.advance(delta)
	_apply_room_reward()
	# Save terminal boundaries once, retry failures at most once per second.
	if encounter.state in ["won","lost"] and saved_boundary!=encounter.state and Time.get_ticks_msec()>=save_retry_at:
		_save_boundary(encounter.state)
	var has_next := not LabRoomCatalog.next_rooms(room_manager.run.current_id).is_empty()
	encounter_button.disabled = encounter.state in ["active","rest"] or (encounter.state=="won" and has_next)
	encounter_button.text = "EM COMBATE" if encounter.state=="active" else ("INTERVALO" if encounter.state=="rest" else ("INICIAR COMBATE" if encounter.state=="idle" else ("ÁREA LIBERADA" if encounter.state=="won" and has_next else "REINICIAR")))
	match encounter.state:
		"active": encounter_label.text = "VIDA %d  |  ONDA %d/%d  |  %d/%d" % [encounter.health,encounter.wave,encounter.total_waves,encounter.wave_kills,encounter.wave_total]
		"rest": encounter_label.text = "VIDA %d  |  Próxima onda em %.0fs" % [encounter.health,ceilf(encounter.rest_left)]
		"won": encounter_label.text = ("VIDA %d  |  SAÍDA LIBERADA" % encounter.health) if has_next else ("PROTÓTIPO CONCLUÍDO  |  VIDA %d" % encounter.health)
		"idle": encounter_label.text = "VIDA %d  |  Inicie o combate" % encounter.health
		"lost": encounter_label.text = "VIDA 0  |  Derrotado — reinicie"
		"blocked": encounter_label.text = "Sem espaço — mova-se e tente novamente"
	for dummy in targets:
		dummy.advance(delta,operator.global_position)
	ammo_label.text = combat.weapon_caption()+"  "+combat.ammo_caption()
	status_label.text = ("RECARREGANDO  %.1fs" % combat.reload_left) if combat.reload_left>0.0 else ("Acertos: %d  /  disparos: %d" % [combat.target_hits+combat.infected_hits,combat.shots])
	sticks.set_reload_caption("SEM MUNIÇÃO" if not combat.is_melee() and combat.ammo==0 and combat.reserve==0 else combat.reload_caption())
	sticks.set_arsenal_caption(combat.weapon_caption(),combat.grenade_count)
	if not room_manager.error_text.is_empty():
		status_label.text = room_manager.error_text+" — tente novamente"
	elif not save_notice.is_empty():
		status_label.text = save_notice
	if door!=null:
		var near_exit := door.distance_to_actor(operator.global_position)<145.0
		var can_exit := near_exit and encounter.state=="won" and has_next
		if interaction_pending and near_exit:
			if can_exit and door.open and not door.moving:
				_show_route_choice()
			else:
				door.toggle_door()
		door.advance(delta)
		var caption := "FECHAR" if door.open else "ABRIR"
		if can_exit and door.open and not door.moving:
			caption = "ESCOLHER ROTA"
		sticks.set_interaction(near_exit,caption)
	else:
		sticks.set_interaction(false,"")
	interaction_pending = false
	var desired_lead := (movement.limit_length()*24.0+aim.limit_length()*28.0).limit_length(42.0)
	camera_lead = camera_lead.lerp(desired_lead,1.0-exp(-delta*5.0))
	camera.position = camera_lead

func _write_checkpoint(payload: Dictionary) -> bool:
	if not checkpoint_enabled:
		return true
	if not checkpoint.write(payload):
		save_notice = checkpoint.last_error
		save_retry_at = Time.get_ticks_msec()+1000
		return false
	save_notice = "CHECKPOINT SALVO"
	return true

func _save_boundary(status: String) -> bool:
	if not checkpoint_enabled:
		return true
	if not status in ["idle","won","lost"] or encounter.state!=status:
		return false
	if status=="won":
		_apply_room_reward()
	room_manager.run.capture(encounter.health,combat)
	if not _write_checkpoint(room_manager.run.serialize(status)):
		return false
	saved_boundary = status
	return true

func _prepare_new_run() -> bool:
	# Never revive a defeated run by falling back to its previous entry checkpoint
	# after an intentional restart. Publish a new initial state before reloading.
	if not checkpoint_enabled:
		return true
	if encounter.state=="lost" and not _save_boundary("lost"):
		return false
	var fresh := LabRunState.new()
	fresh.arsenal = LabCombat.initial_supply()
	return _write_checkpoint(fresh.serialize("idle"))

func _notification(what: int) -> void:
	if not ready_for_test or not checkpoint_enabled:
		return
	if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_WM_CLOSE_REQUEST:
		# Mid-fight state is deliberately not persisted: resume at entry.
		# During a transition the manager owns the durable transaction.
		if not room_manager.transitioning and encounter.state in ["idle","won","lost"]:
			_save_boundary(encounter.state)

func _apply_room_reward() -> void:
	if encounter.state!="won":
		return
	encounter.health = room_manager.run.claim_health_reward(encounter.health)

func _build_route_panel(ui: CanvasLayer) -> void:
	route_panel = PanelContainer.new()
	ui.add_child(route_panel)
	route_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	route_panel.offset_left = -240
	route_panel.offset_right = 240
	route_panel.offset_top = -170
	route_panel.offset_bottom = 170
	var skin := StyleBoxFlat.new()
	skin.bg_color = Color(0.025,0.05,0.05,0.98)
	skin.border_color = Color(0.48,0.66,0.58)
	skin.set_border_width_all(2)
	skin.set_corner_radius_all(6)
	skin.content_margin_left = 18
	skin.content_margin_right = 18
	skin.content_margin_top = 16
	skin.content_margin_bottom = 16
	route_panel.add_theme_stylebox_override("panel",skin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",10)
	route_panel.add_child(column)
	var heading := Label.new()
	heading.text = "CORREDOR — ESCOLHA SEU DESTINO"
	heading.add_theme_font_size_override("font_size",20)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(heading)
	var note := Label.new()
	note.text = "Após confirmar, não será possível retornar."
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(note)
	route_options = VBoxContainer.new()
	route_options.add_theme_constant_override("separation",8)
	column.add_child(route_options)
	route_confirm = Button.new()
	route_confirm.text = "CONFIRMAR ROTA"
	route_confirm.custom_minimum_size.y = 50
	route_confirm.disabled = true
	route_confirm.pressed.connect(_confirm_route)
	column.add_child(route_confirm)
	route_cancel = Button.new()
	route_cancel.text = "CANCELAR ESCOLHA"
	route_cancel.custom_minimum_size.y = 42
	route_cancel.pressed.connect(_cancel_route)
	column.add_child(route_cancel)
	route_panel.hide()

func _show_route_choice() -> bool:
	if room_manager.transitioning or route_panel.visible or encounter.state!="won" or door==null or not door.open or door.moving:
		return false
	if door.distance_to_actor(operator.global_position)>=145.0:
		return false
	var options := LabRoomCatalog.next_rooms(room_manager.run.current_id)
	if options.is_empty():
		return false
	route_selected = ""
	route_confirm.disabled = true
	route_confirm.text = "CONFIRMAR ROTA"
	for child in route_options.get_children():
		route_options.remove_child(child)
		child.queue_free()
	route_buttons.clear()
	for destination in options:
		var id := str(destination)
		if not room_manager.run.can_visit(id):
			continue
		var spec := LabRoomCatalog.definition(id)
		var button := Button.new()
		button.text = str(spec["title"])+"  |  "+str(spec["risk"])+"\n"+str(spec["description"])
		button.custom_minimum_size.y = 62
		button.toggle_mode = true
		button.pressed.connect(_choose_route.bind(id))
		route_options.add_child(button)
		route_buttons[id] = button
	if route_buttons.is_empty():
		return false
	sticks.reset()
	sticks.set_process_input(false)
	operator.velocity = Vector2.ZERO
	switch_pending = false
	reload_pending = false
	grenade_pending = false
	encounter_pending = false
	interaction_pending = false
	route_panel.show()
	return true

func _choose_route(id: String) -> void:
	if not route_panel.visible or not route_buttons.has(id) or not room_manager.run.can_visit(id):
		return
	route_selected = id
	for key in route_buttons:
		var button: Button = route_buttons[key]
		button.set_pressed_no_signal(key==id)
	route_confirm.text = "AVANÇAR: "+str(LabRoomCatalog.definition(id)["title"])
	route_confirm.disabled = false

func _confirm_route() -> void:
	if route_panel.visible and not route_selected.is_empty():
		room_manager.request_transition(route_selected)

func _cancel_route() -> void:
	if not route_panel.visible or room_manager.transitioning:
		return
	route_panel.hide()
	route_selected = ""
	sticks.reset()
	sticks.set_process_input(true)

func _interact() -> void:
	if not room_manager.transitioning and not route_panel.visible:
		interaction_pending = true

func _unhandled_key_input(event: InputEvent) -> void:
	if route_panel.visible:
		if event is InputEventKey and event.pressed and event.physical_keycode==KEY_ESCAPE:
			_cancel_route()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_E:
		_interact()
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_R:
		_reload()
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_F:
		_request_encounter()
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_Q:
		_switch_weapon()
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_G:
		_grenade()

func _switch_weapon() -> void:
	if not room_manager.transitioning and not route_panel.visible:
		switch_pending = true

func _grenade() -> void:
	if not room_manager.transitioning and not route_panel.visible:
		grenade_pending = true

func _request_encounter() -> void:
	if not room_manager.transitioning and not route_panel.visible:
		encounter_pending = true

func _reload() -> void:
	if not room_manager.transitioning and not route_panel.visible:
		reload_pending = true

# Opt-in, one-shot private framebuffer readback for CI only. Normal players
# incur no readback cost, no automatic screenshots and no new permissions.
func _capture_ci_frame(revision: String) -> void:
	var request := FileAccess.get_file_as_string("user://colapso-ci-capture.request").strip_edges()
	if request.is_empty():
		return
	await get_tree().create_timer(2.0).timeout
	await RenderingServer.frame_post_draw
	var viewport := get_viewport()
	var image := viewport.get_texture().get_image()
	if image==null or image.is_empty():
		push_error("CI frame readback returned no pixels")
		return
	var transform := viewport.get_canvas_transform()
	var logical := viewport.get_visible_rect().size
	var metadata := {
		"request":request,
		"revision":revision,
		"version":str(ProjectSettings.get_setting("application/config/version")),
		"viewport":[logical.x,logical.y],
		"image":[image.get_width(),image.get_height()],
		"canvas":[transform.x.x,transform.x.y,transform.y.x,transform.y.y,transform.origin.x,transform.origin.y],
		"props":props.size(),
		"directions":operator.frames.size()
	}
	if image.save_png("user://colapso-ci-frame.png")!=OK:
		push_error("CI frame PNG could not be saved")
		return
	var report := FileAccess.open("user://colapso-ci-frame.json",FileAccess.WRITE)
	if report==null:
		push_error("CI frame report could not be saved")
		return
	report.store_string(JSON.stringify(metadata))
	report.close()
	DirAccess.remove_absolute("user://colapso-ci-capture.request")
	print("PASS CI viewport frame ",request," ",revision," ",image.get_size())
