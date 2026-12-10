extends Node2D

const Operator = preload("res://scripts/operator.gd")
const TwinStick = preload("res://scripts/twin_stick.gd")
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
	assert(int(data["schema"])==2)
	world_size = Vector2(float(data["size"][0]),float(data["size"][1]))
	var backdrop := Sprite2D.new()
	backdrop.texture = load("res://art/generated/reception.png") as Texture2D
	assert(backdrop.texture != null)
	backdrop.centered = false
	backdrop.z_index = -10
	add_child(backdrop)
	for entry in data["colliders"]:
		var body := StaticBody2D.new()
		body.name = str(entry["name"]).validate_node_name()
		body.collision_layer = 1
		body.collision_mask = 0
		var collider := CollisionPolygon2D.new()
		var points := PackedVector2Array()
		for p in entry["polygon"]:
			points.append(Vector2(float(p[0]),float(p[1])))
		collider.polygon = points
		body.add_child(collider)
		add_child(body)
		collider_count += 1
	operator = Operator.new()
	operator.position = Vector2(float(data["spawn"][0]),float(data["spawn"][1]))
	operator.configure(data["operator"])
	add_child(operator)
	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 9.0
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(world_size.x)
	camera.limit_bottom = int(world_size.y)
	operator.add_child(camera)
	camera.make_current()
	_build_hud()
	ready_for_test = true
	print("PASS laboratory loaded: ",collider_count," footprints; ",operator.frames.size()," directions; articulated locomotion")

func _build_hud() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)
	sticks = TwinStick.new()
	ui.add_child(sticks)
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
	subtitle.text = "LAB 0.0.2  •  locomoção articulada"
	subtitle.add_theme_font_size_override("font_size",14)
	subtitle.modulate = Color(0.68,0.77,0.74)
	subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(subtitle)

func _physics_process(delta: float) -> void:
	if not ready_for_test:
		return
	var movement := sticks.movement
	var aim := sticks.aim
	if not OS.has_feature("mobile"):
		movement = Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
		aim = operator.global_position.direction_to(get_global_mouse_position())
	operator.advance(delta,movement,aim)
	var desired_lead := (movement.limit_length()*24.0+aim.limit_length()*28.0).limit_length(42.0)
	camera_lead = camera_lead.lerp(desired_lead,1.0-exp(-delta*5.0))
	camera.position = camera_lead
