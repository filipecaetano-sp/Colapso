extends Node
# Event-driven, menu-only animation. No frame loop or combat HUD hooks.
const WIRED := &"_colapso_motion_wired"
const TWEEN := &"_colapso_motion_tween"
const BASE_SCALE := &"_colapso_motion_scale"
const BASE_COLOR := &"_colapso_motion_color"

func _ready() -> void:
	get_tree().node_added.connect(_on_node_added)

func _on_node_added(node: Node) -> void:
	if node is Button or node is TextureButton:
		_attach.call_deferred(node)

func _attach(node: Node) -> void:
	if not is_instance_valid(node) or not node.is_inside_tree() or not node is BaseButton:
		return
	var button := node as BaseButton
	if button.has_meta(WIRED):
		return
	var owner_node: Node = button
	while owner_node != null:
		if not owner_node.scene_file_path.is_empty():
			if owner_node is Control and owner_node.scene_file_path.begins_with("res://scenes/"):
				break
			return
		owner_node = owner_node.get_parent()
	if owner_node == null:
		return
	button.set_meta(WIRED,true)
	button.set_meta(BASE_SCALE,button.scale)
	button.set_meta(BASE_COLOR,button.self_modulate)
	button.button_down.connect(_animate.bind(button,true))
	button.button_up.connect(_animate.bind(button,false))
	button.resized.connect(_center.bind(button))
	_center(button)

func _center(button: BaseButton) -> void:
	button.pivot_offset = button.size * 0.5

func _animate(button: BaseButton,down: bool) -> void:
	if not is_instance_valid(button) or not button.is_inside_tree():
		return
	var previous = button.get_meta(TWEEN) if button.has_meta(TWEEN) else null
	if previous is Tween and previous.is_valid():
		previous.kill()
	var base_scale: Vector2 = button.get_meta(BASE_SCALE,Vector2.ONE)
	var base_color: Color = button.get_meta(BASE_COLOR,Color.WHITE)
	var target_scale := base_scale * (0.975 if down else 1.0)
	var target_color := base_color * Color(0.83,0.87,0.92,1.0) if down else base_color
	var tween := button.create_tween().set_parallel(true)
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	button.set_meta(TWEEN,tween)
	tween.tween_property(button,"scale",target_scale,0.075 if down else 0.13)
	tween.tween_property(button,"self_modulate",target_color,0.075 if down else 0.13)
