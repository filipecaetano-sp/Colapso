extends Node
# Imported sample playback only. Missing assets stay silent; the build verifies completeness.
const ROOT := "res://assets/audio/generated/"
const NAMES := ["pistol","shotgun","smg","reload","zombie_0","zombie_1","zombie_2","zombie_3","step_0","step_1","step_2","step_3","wind","rain","impact","collision","cash"]
const VOICES := 10
var clips: Dictionary = {}
var voices: Array[AudioStreamPlayer] = []
var ambience: AudioStreamPlayer
var rainfall: AudioStreamPlayer
var weather_mix := 0.0
var wind_mix := 0.0
var impact_timer := 0.0
var rng := RandomNumberGenerator.new()
var foot_timer := 0.0
var zombie_timer := 0.0
var step_index := 0
var next_voice := 0

func _ready() -> void:
	rng.randomize()
	for name in NAMES:
		var path: String = ROOT+name+".wav"
		if ResourceLoader.exists(path):
			var clip := load(path) as AudioStreamWAV
			if clip != null:
				clips[name] = clip
	for i in range(VOICES):
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		voices.append(voice)
	ambience = _loop("wind",-25.0)
	rainfall = _loop("rain",-65.0)

func _loop(name: String, volume: float) -> AudioStreamPlayer:
	var voice := AudioStreamPlayer.new()
	add_child(voice)
	voice.volume_db = volume
	if clips.has(name):
		var loop := (clips[name] as AudioStreamWAV).duplicate() as AudioStreamWAV
		loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
		loop.loop_begin = 0
		loop.loop_end = int(loop.get_length()*loop.mix_rate)
		voice.stream = loop
		voice.play()
	return voice

func mix_weather(delta: float, mode: String, intensity: float) -> void:
	var strength: float = clampf(intensity,0.0,1.0)
	weather_mix = move_toward(weather_mix,strength if mode == "rain" else 0.0,delta*0.8)
	wind_mix = move_toward(wind_mix,strength if mode == "wind" else 0.0,delta*0.8)
	rainfall.volume_db = lerpf(-65.0,-21.0,sqrt(weather_mix))
	ambience.volume_db = lerpf(-29.0,-18.0,wind_mix) - weather_mix*4.0

func hit(distance: float) -> void:
	if impact_timer > 0.0:
		return
	impact_timer = 0.085
	cue("impact",lerpf(-15.0,-31.0,clampf(distance/20.0,0.0,1.0)),rng.randf_range(0.90,1.10))

func collision() -> void:
	cue("collision",-12.0,rng.randf_range(0.94,1.04))

func pickup() -> void:
	cue("cash",-16.0,rng.randf_range(0.94,1.08))

func cue(name: String, volume: float, pitch: float = 1.0) -> void:
	if not clips.has(name) or voices.is_empty():
		return
	var selected: AudioStreamPlayer = voices[next_voice]
	for i in range(voices.size()):
		var index: int = (next_voice+i)%voices.size()
		if not voices[index].playing:
			selected = voices[index]
			next_voice = index
			break
	next_voice = (next_voice+1)%voices.size()
	selected.stop()
	selected.stream = clips[name]
	selected.volume_db = volume
	selected.pitch_scale = pitch
	selected.play()

func shot(kind: String) -> void:
	var name := "pistol"
	match kind:
		"ESCOPETA": name = "shotgun"
		"SMG": name = "smg"
		"FUZIL": name = "pistol"
		"RIFLE DE PRECISÃO": name = "shotgun"
	var pitch: float = 0.84 if kind == "FUZIL" else (0.78 if kind == "RIFLE DE PRECISÃO" else 1.0)
	cue(name,-12.0 if name == "smg" else -9.0,pitch*rng.randf_range(0.96,1.04))

func reload_weapon() -> void:
	cue("reload",-15.0)

func advance(delta: float, speed: float, closest_enemy: float) -> void:
	impact_timer = maxf(0.0,impact_timer-delta)
	foot_timer -= delta
	zombie_timer -= delta
	if speed > 0.1 and foot_timer <= 0:
		foot_timer = clampf(2.0/speed,0.30,0.65)
		cue("step_%d"%step_index,-26.0,rng.randf_range(0.94,1.06))
		step_index = (step_index+1)%4
	if closest_enemy < 18.0 and zombie_timer <= 0:
		zombie_timer = rng.randf_range(2.5,4.5)
		cue("zombie_%d"%rng.randi_range(0,3),lerpf(-29,-16,1.0-clampf(closest_enemy/18.0,0,1)),rng.randf_range(0.93,1.07))

func stop_run() -> void:
	if ambience != null:
		ambience.stop()
		ambience.stream = null
	if rainfall != null:
		rainfall.stop()
		rainfall.stream = null
	for voice in voices:
		voice.stop()
		voice.stream = null

func _exit_tree() -> void:
	stop_run()
	clips.clear()
	voices.clear()
