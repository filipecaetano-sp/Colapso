extends SceneTree
const Audio = preload("res://systems/runner/combat_audio.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var audio = Audio.new()
	root.add_child(audio)
	if audio.clips.size() != 13 or audio.voices.size() != 10:
		push_error("FAIL audio completeness or voice budget")
		quit(1)
		return
	for key in audio.clips:
		if audio.clips[key].get_length() <= 0:
			push_error("FAIL empty audio stream")
			quit(1)
			return
	for i in range(40):
		audio.shot("SMG")
		audio.advance(0.1,5.6,8.0)
	audio.reload_weapon()
	audio.stop_run()
	if audio.ambience.playing:
		push_error("FAIL ambient shutdown")
		quit(1)
		return
	for voice in audio.voices:
		if voice.playing or voice.stream != null:
			push_error("FAIL audio voice shutdown")
			quit(1)
			return
	audio.queue_free()
	await process_frame
	await process_frame
	await create_timer(0.15).timeout
	print("PASS audio sample completeness, bounded voices and shutdown")
	quit(0)
