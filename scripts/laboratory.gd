extends Node2D

const Operator = preload("res://scripts/operator.gd")
const TwinStick = preload("res://scripts/twin_stick.gd")
const Prop = preload("res://scripts/room_prop.gd")
var props: Array[RoomProp] = []
var door: RoomProp
var interaction_pending := false
var reload_pending := false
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

func _ready() -> void:
	var document: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://art/generated/reception.json"))
	if not document is Dictionary:
		push_error("Missing Blender spatial manifest")
		get_tree().quit(2)
		return
	var data: Dictionary = document
	assert(int(data["schema"])==3)
	y_sort_enabled = true
	world_size = Vector2(float(data["size"][0]),float(data["size"][1]))
	var backdrop := Sprite2D.new()
	backdrop.texture = load("res://art/generated/reception.png") as Texture2D
	assert(backdrop.texture != null)
	backdrop.centered = false
	backdrop.z_index = -10
	add_child(backdrop)
	for entry in data["objects"]:
		var prop := Prop.new()
		prop.name = str(entry["id"])
		add_child(prop)
		prop.configure(entry)
		props.append(prop)
		if prop.kind=="door":
			door = prop
		collider_count += 1
	operator = Operator.new()
	operator.position = Vector2(float(data["spawn"][0]),float(data["spawn"][1]))
	operator.configure(data["operator"])
	add_child(operator)
	for offset in [Vector2(0,-230),Vector2(-180,-45)]:
		var dummy := LabTarget.new()
		dummy.position = operator.position+offset
		add_child(dummy)
		targets.append(dummy)
	combat = LabCombat.new()
	combat.operator = operator
	add_child(combat)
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
	_build_hud()
	ready_for_test = true
	print("PASS laboratory loaded: ",collider_count," footprints; ",operator.frames.size()," directions; layered room and interaction")
	if OS.has_feature("android") and OS.is_debug_build() and FileAccess.file_exists("user://colapso-ci-capture.request"):
		_capture_ci_frame(str(data.get("visual_revision","missing")))

func _build_hud() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)
	sticks = TwinStick.new()
	ui.add_child(sticks)
	sticks.interact_requested.connect(_interact)
	sticks.reload_requested.connect(_reload)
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
	var subtitle := Label.new()
	subtitle.text = "LAB %s  •  combate articulado" % str(ProjectSettings.get_setting("application/config/version"))
	subtitle.add_theme_font_size_override("font_size",14)
	subtitle.modulate = Color(0.68,0.77,0.74)
	subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(subtitle)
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

func _physics_process(delta: float) -> void:
	if not ready_for_test:
		return
	var movement := sticks.movement
	var aim := sticks.aim
	if not OS.has_feature("mobile"):
		movement = Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
		aim = operator.global_position.direction_to(get_global_mouse_position())
	var visual_aim := aim
	if OS.has_feature("mobile") and sticks.right_id>=0 and aim.is_zero_approx():
		visual_aim = operator.facing
	operator.advance(delta,movement,visual_aim)
	var trigger := sticks.firing if OS.has_feature("mobile") else Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if reload_pending:
		if not combat.refill_training_supply():
			combat.request_reload()
		reload_pending = false
	combat.advance(delta,trigger,aim)
	for dummy in targets:
		dummy.advance(delta,operator.global_position)
	ammo_label.text = "FUZIL  "+combat.ammo_caption()
	status_label.text = ("RECARREGANDO  %.1fs" % combat.reload_left) if combat.reload_left>0.0 else ("Acertos: %d  /  disparos: %d" % [combat.target_hits,combat.shots])
	sticks.set_reload_caption(combat.reload_caption())
	if door!=null:
		if interaction_pending and door.distance_to_actor(operator.global_position)<145.0:
			door.toggle_door()
		interaction_pending = false
		door.advance(delta)
		sticks.set_interaction(door.distance_to_actor(operator.global_position)<145.0, "FECHAR" if door.open else "ABRIR")
	var desired_lead := (movement.limit_length()*24.0+aim.limit_length()*28.0).limit_length(42.0)
	camera_lead = camera_lead.lerp(desired_lead,1.0-exp(-delta*5.0))
	camera.position = camera_lead

func _interact() -> void:
	interaction_pending = true

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_E:
		_interact()
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_R:
		_reload()

func _reload() -> void:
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
