extends Node2D
const ROOT := "res://assets/audio/generated/"
const NAMES = ["pistol","smg","shotgun","reload","reload_smg","reload_shotgun","impact","collision","cash","zombie_0","zombie_1","zombie_2","zombie_3","step_0","step_1","step_2","step_3","wind","rain","explosion"]
var streams: Dictionary = {}
var voices: Array[AudioStreamPlayer2D] = []
var cursor := 0
var ambience: AudioStreamPlayer
var last_impact := 0
var paused := false
func _ready() -> void:
	for key in NAMES:
		var path: String = ROOT+key+".wav"
		if ResourceLoader.exists(path):
			var clip = load(path)
			if clip is AudioStream:
				streams[key] = clip
	for i in range(16):
		var voice := AudioStreamPlayer2D.new()
		voice.max_distance = 1000.0
		voice.attenuation = 1.15
		add_child(voice)
		voices.append(voice)
	ambience = AudioStreamPlayer.new()
	ambience.volume_db = -26.0
	add_child(ambience)
	if streams.has("wind"):
		var loop = streams["wind"].duplicate()
		if loop is AudioStreamWAV:
			loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
			loop.loop_begin = 0
			loop.loop_end = int(loop.get_length()*loop.mix_rate)
		ambience.stream = loop
		ambience.play()
func play_at(key: String,at: Vector2,volume: float = -7.0) -> void:
	if paused or not streams.has(key) or voices.is_empty():
		return
	if key=="impact":
		var now := Time.get_ticks_msec()
		if now-last_impact<55:
			return
		last_impact = now
	var voice: AudioStreamPlayer2D = voices[cursor]
	for v in voices:
		if not v.playing:
			voice = v
			break
	cursor = (cursor+1)%voices.size()
	voice.stop()
	voice.global_position = at
	voice.stream = streams[key]
	voice.pitch_scale = randf_range(0.94,1.06)
	voice.volume_db = volume
	voice.play()
func set_paused(value: bool) -> void:
	paused = value
	if is_instance_valid(ambience):
		ambience.stream_paused = value
	if value:
		stop_all()
func stop_all() -> void:
	for voice in voices:
		voice.stop()

func _exit_tree() -> void:
	stop_all()
	if is_instance_valid(ambience):
		ambience.stop()
		ambience.stream = null
	for voice in voices:
		voice.stream = null
	streams.clear()
	voices.clear()
