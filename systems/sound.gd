extends Node2D
const ROOT := "res://assets/audio/generated/"
const NAMES = ["pistol","smg","shotgun","reload","impact","collision","cash","zombie_0","zombie_1","zombie_2","zombie_3","step_0","step_1","step_2","step_3","wind","rain"]
var streams: Dictionary = {}
var voices: Array[AudioStreamPlayer2D] = []
var cursor := 0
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
func play_at(key: String,at: Vector2,volume: float = -7.0) -> void:
	if not streams.has(key) or voices.is_empty():
		return
	var voice: AudioStreamPlayer2D = voices[cursor]
	cursor = (cursor+1)%voices.size()
	voice.stop()
	voice.global_position = at
	voice.stream = streams[key]
	voice.pitch_scale = randf_range(0.94,1.06)
	voice.volume_db = volume
	voice.play()
func stop_all() -> void:
	for voice in voices:
		voice.stop()

func _exit_tree() -> void:
	stop_all()
	for voice in voices:
		voice.stream = null
	streams.clear()
	voices.clear()
