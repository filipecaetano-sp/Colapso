extends SceneTree
const Audio = preload("res://systems/runner/combat_audio.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var audio = Audio.new()
	root.add_child(audio)
	if audio.clips.size() != 17 or audio.voices.size() != 10:
		push_error("FAIL audio completeness or voice budget")
		quit(1)
		return
	for key in audio.clips:
		if audio.clips[key].get_length() <= 0:
			push_error("FAIL empty audio stream")
			quit(1)
			return
	audio.mix_weather(2.0,"rain",1.0)
	if audio.rainfall.stream == null or not is_equal_approx(audio.weather_mix,1.0) or audio.rainfall.volume_db < -22.0:
		push_error("FAIL weather audio blend")
		quit(1)
		return
	audio.mix_weather(2.0,"wind",1.0)
	if audio.weather_mix != 0.0 or audio.wind_mix != 1.0 or audio.rainfall.volume_db > -60.0:
		push_error("FAIL weather audio transition")
		quit(1)
		return
	for i in range(40):
		audio.shot("SMG")
		audio.hit(8.0)
		audio.advance(0.1,5.6,8.0)
	audio.reload_weapon()
	audio.pickup()
	audio.collision()
	audio.stop_run()
	if audio.ambience.playing or audio.rainfall.playing or audio.rainfall.stream != null:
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
	print("PASS dynamic weather audio and event feedback")
	print("PASS audio sample completeness, bounded voices and shutdown")
	quit(0)
