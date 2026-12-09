extends CanvasLayer
const Branding = preload("res://systems/branding.gd")
const UI = preload("res://systems/ui_theme.gd")
const Tips = preload("res://systems/loading_tips.gd")
const NODE_NAME := "ColapsoSceneLoader"
var destination := ""
var progress: ProgressBar
var status: Label
var retry_button: Button
var previous_scene: Node
var previous_mode: Node.ProcessMode = Node.PROCESS_MODE_INHERIT
var started := false
var finishing := false
var failed := false
var background: TextureRect
var screen: Control
var tip: Label
var indicator: Label
var elapsed := 0.0
var tip_elapsed := 0.0
var target_progress := 0.0
var indicator_phase := 0
const TIP_INTERVAL := 4.5

# Kept outside the outgoing scene; only one transition can be active.
static func go(tree: SceneTree,path: String) -> bool:
	if tree==null or tree.root.has_node(NODE_NAME) or not ResourceLoader.exists(path,"PackedScene"):
		return false
	var instance := new()
	instance.name = NODE_NAME
	instance.destination = path
	instance.previous_scene = tree.current_scene
	if is_instance_valid(instance.previous_scene):
		instance.previous_mode = instance.previous_scene.process_mode
		instance.previous_scene.process_mode = Node.PROCESS_MODE_DISABLED
	tree.root.add_child(instance)
	return true

func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	screen = Control.new()
	screen.theme = UI.build()
	screen.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background = Branding.add_backdrop(screen,Branding.LOADING)
	# The supplied loading concept already has a painted progress bar.
	# Cover it with an opaque responsive footer containing real progress.
	var footer := ColorRect.new()
	footer.mouse_filter = Control.MOUSE_FILTER_STOP
	footer.color = Color("#0c1117")
	screen.add_child(footer)
	footer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	footer.anchor_top = 0.69
	var box := MarginContainer.new()
	footer.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right"]:
		box.add_theme_constant_override("margin_"+side,48)
	for side in ["top","bottom"]:
		box.add_theme_constant_override("margin_"+side,12)
	var rows := VBoxContainer.new()
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.add_theme_constant_override("separation",8)
	box.add_child(rows)
	status = Label.new()
	status.text = "CARREGANDO..."
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size",22)
	rows.add_child(status)
	progress = ProgressBar.new()
	progress.max_value = 100.0
	progress.value = 0.0
	progress.custom_minimum_size.y = 18.0
	progress.show_percentage = false
	progress.add_theme_stylebox_override("background",UI.frame(Color("#241a1a"),Color("#75433d"),0.0))
	progress.add_theme_stylebox_override("fill",UI.frame(Color("#e74422"),Color("#ffab66"),0.0))
	rows.add_child(progress)
	indicator = Label.new()
	indicator.text = "●  ○  ○   /   DICA DE SOBREVIVÊNCIA"
	indicator.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	indicator.add_theme_font_size_override("font_size",15)
	indicator.add_theme_color_override("font_color",UI.GOLD)
	rows.add_child(indicator)
	tip = Label.new()
	tip.text = Tips.next_tip()
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size.y = 48
	tip.add_theme_font_size_override("font_size",18)
	tip.add_theme_color_override("font_color",UI.TEXT)
	rows.add_child(tip)
	footer.modulate.a = 0.8
	create_tween().tween_property(footer,"modulate:a",1.0,0.18)
	retry_button = Button.new()
	retry_button.text = "VOLTAR"
	retry_button.pressed.connect(_dismiss)
	rows.add_child(retry_button)
	retry_button.hide()
	# Draw the loading screen before requesting the heavy scene.
	await get_tree().process_frame
	await get_tree().process_frame
	if destination.is_empty():
		# Standalone preview only.
		return
	var error := ResourceLoader.load_threaded_request(destination,"PackedScene",false)
	if error!=OK and error!=ERR_BUSY:
		_fail()
		return
	started = true

func _process(delta: float) -> void:
	if failed or finishing:
		return
	elapsed += delta
	tip_elapsed += delta
	var phase := int(elapsed * 3.0) % 3
	if phase != indicator_phase:
		indicator_phase = phase
		var marks := ["●  ○  ○","○  ●  ○","○  ○  ●"]
		indicator.text = marks[phase] + "   /   DICA DE SOBREVIVÊNCIA"
	if tip_elapsed >= TIP_INTERVAL:
		tip_elapsed = 0.0
		tip.text = Tips.next_tip()
	tip.modulate.a = clampf(minf(tip_elapsed / 0.22,(TIP_INTERVAL-tip_elapsed) / 0.22),0.0,1.0)
	if not started:
		return
	var values: Array = []
	var load_state := ResourceLoader.load_threaded_get_status(destination,values)
	if load_state==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		if not values.is_empty():
			target_progress = maxf(target_progress,clampf(float(values[0])*100.0,0.0,99.0))
		progress.value = move_toward(progress.value,target_progress,delta*180.0)
		status.text = "CARREGANDO... %d%%" % int(progress.value)
	elif load_state==ResourceLoader.THREAD_LOAD_LOADED:
		finishing = true
		progress.value = 100.0
		status.text = "FINALIZANDO... 100%"
		_finish.call_deferred()
	elif load_state==ResourceLoader.THREAD_LOAD_FAILED or load_state==ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		_fail()

func _finish() -> void:
	await get_tree().process_frame
	var packed := ResourceLoader.load_threaded_get(destination) as PackedScene
	if packed==null:
		_fail()
		return
	var tree := get_tree()
	if tree.change_scene_to_packed(packed)!=OK:
		_fail()
		return
	await tree.scene_changed
	await tree.process_frame
	# Transition only after real loading and scene activation; no artificial loading timer.
	var fade := create_tween()
	fade.tween_property(screen,"modulate:a",0.0,0.15)
	await fade.finished
	queue_free()

func _fail() -> void:
	failed = true
	started = false
	status.text = "NÃO FOI POSSÍVEL CARREGAR A OPERAÇÃO"
	progress.hide()
	indicator.hide()
	tip.modulate.a = 1.0
	tip.text = "Volte ao menu anterior e tente novamente."
	retry_button.show()

func _dismiss() -> void:
	if is_instance_valid(previous_scene):
		previous_scene.process_mode = previous_mode
	queue_free()
