extends Node
class_name LabRoomManager

signal transition_finished(success: bool)
var lab
var run := LabRunState.new()
var transitioning := false
var error_text := ""
var request_serial := 0
var transition_started := 0
var last_transition_ms := 0
var completed_transitions := 0
var draining_path := ""
const LOAD_TIMEOUT_MS := 20000

func request_transition(destination: String) -> bool:
	if transitioning or not draining_path.is_empty() or not run.can_visit(destination):
		return false
	if lab.encounter.state!="won" or lab.encounter.health<=0:
		return false
	# Persist the cleared source before beginning a potentially interrupted load.
	if not lab._save_boundary("won"):
		error_text = "Não foi possível salvar a saída"
		return false
	transitioning = true
	error_text = ""
	request_serial += 1
	transition_started = Time.get_ticks_msec()
	lab._freeze_for_transition()
	# Defer tree/physics mutations out of the input or physics callback.
	_load_destination.call_deferred(destination)
	return true

func _load_destination(destination: String) -> void:
	var data := LabRoomCatalog.read_manifest(destination,bool(lab.compact_fixture))
	if data.is_empty():
		_fail("Ambiente indisponível")
		return
	var paths: Array[String] = []
	var spawn := Vector2(float(data["spawn"][0]),float(data["spawn"][1]))
	var view_size := LabTestPolicy.view_size(lab.get_viewport().get_visible_rect().size,bool(lab.compact_fixture))
	var world := Vector2(float(data["size"][0]),float(data["size"][1]))
	spawn = LabTestPolicy.camera_center(spawn,world,view_size)
	var streamed := data.has("chunks")
	if streamed:
		paths = LabChunkStream.initial_paths(data["chunks"],spawn,view_size)
	else:
		paths.append(str(LabRoomCatalog.definition(destination)["backdrop"]))
	for obj in data["objects"]:
		var path := str(obj["path"])
		# Verify distant assets exist, but don't load them until needed.
		if not ResourceLoader.exists(path,"Texture2D"):
			_fail("Recurso ausente")
			return
		if not paths.has(path) and (not streamed or LabPropStream.initial_needed(obj,spawn,view_size)):
			paths.append(path)
	# Keep references until RoomProp obtains them from the shared ResourceLoader cache.
	# Do not request unchosen room resources or run two room simulations.
	for path in paths:
		if not ResourceLoader.exists(path,"Texture2D"):
			_fail("Recurso ausente")
			return
	var retained: Array[Texture2D] = []
	var start: int = Time.get_ticks_msec()
	for path in paths:
		if Time.get_ticks_msec()-start>LOAD_TIMEOUT_MS:
			_fail("Tempo de carregamento excedido")
			return
		var error := ResourceLoader.load_threaded_request(path,"Texture2D")
		if error!=OK:
			_fail("Falha ao iniciar carregamento")
			return
		while ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			if Time.get_ticks_msec()-start>LOAD_TIMEOUT_MS:
				draining_path = path
				_fail("Carregamento excedido; aguarde recuperação")
				_drain_request.call_deferred(path)
				return
			await get_tree().process_frame
		if ResourceLoader.load_threaded_get_status(path)!=ResourceLoader.THREAD_LOAD_LOADED:
			_fail("Falha ao carregar textura")
			return
		var texture := ResourceLoader.load_threaded_get(path) as Texture2D
		if texture==null:
			_fail("Textura inválida")
			return
		retained.append(texture)
	# Wait until processing rather than physics flushing.
	await get_tree().process_frame
	run.capture(int(lab.encounter.health),lab.combat,int(lab.encounter.armor))
	if not run.can_visit(destination):
		_fail("Rota inválida")
		return
	# Commit destination durably before discarding the old room. If interrupted
	# after this write, startup restores the destination rather than the source.
	var checkpoint := run.destination_payload(destination)
	if checkpoint.is_empty() or not lab._write_checkpoint(checkpoint):
		_fail("Não foi possível salvar o destino")
		return
	lab._replace_room(destination,data,run.health)
	assert(run.commit_visit(destination))
	lab.saved_boundary = "idle"
	last_transition_ms = Time.get_ticks_msec()-transition_started
	completed_transitions += 1
	retained.clear()
	transitioning = false
	lab._resume_after_transition()
	transition_finished.emit(true)
	print("PASS room transition ",destination)

# ResourceLoader has no public cancellation API. Drain late completion without
# blocking the main thread, then allow retry from the unchanged old room.
func _drain_request(path: String) -> void:
	while ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	if ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_LOADED:
		var discarded: Resource = ResourceLoader.load_threaded_get(path)
		discarded = null
	draining_path = ""
	error_text = "Carregamento excedido"

func _fail(reason: String) -> void:
	error_text = reason
	transitioning = false
	lab._resume_after_transition()
	transition_finished.emit(false)
