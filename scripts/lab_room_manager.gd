extends Node
class_name LabRoomManager

signal transition_finished(success: bool)
var lab
var run := LabRunState.new()
var transitioning := false
var error_text := ""
var request_serial := 0
const LOAD_TIMEOUT_MS := 20000

func request_transition(destination: String) -> bool:
	if transitioning or not run.can_visit(destination):
		return false
	if lab.encounter.state!="won" or lab.encounter.health<=0:
		return false
	transitioning = true
	error_text = ""
	request_serial += 1
	lab._freeze_for_transition()
	# Defer tree/physics mutations out of the input or physics callback.
	_load_destination.call_deferred(destination)
	return true

func _load_destination(destination: String) -> void:
	var data := LabRoomCatalog.read_manifest(destination)
	if data.is_empty():
		_fail("Ambiente indisponível")
		return
	var paths: Array[String] = [str(LabRoomCatalog.definition(destination)["backdrop"])]
	for obj in data["objects"]:
		paths.append(str(obj["path"]))
	# Keep references until RoomProp obtains them from the shared ResourceLoader cache.
	# Do not request unchosen room resources or run two room simulations.
	var retained: Array[Texture2D] = []
	for path in paths:
		if not ResourceLoader.exists(path,"Texture2D"):
			_fail("Recurso ausente")
			return
		var error := ResourceLoader.load_threaded_request(path,"Texture2D")
		if error!=OK:
			_fail("Falha ao iniciar carregamento")
			return
		var start := Time.get_ticks_msec()
		while ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			if Time.get_ticks_msec()-start>LOAD_TIMEOUT_MS:
				_fail("Tempo de carregamento excedido")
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
	run.capture(int(lab.encounter.health),lab.combat)
	if not run.can_visit(destination):
		_fail("Rota inválida")
		return
	lab._replace_room(destination,data,run.health)
	assert(run.commit_visit(destination))
	retained.clear()
	transitioning = false
	lab._resume_after_transition()
	transition_finished.emit(true)
	print("PASS room transition ",destination)

func _fail(reason: String) -> void:
	error_text = reason
	transitioning = false
	lab._resume_after_transition()
	transition_finished.emit(false)
