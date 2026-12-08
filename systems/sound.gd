extends Node2D
const ROOT := "res://assets/audio/generated/"
const NAMES = ["pistol","smg","shotgun","reload","reload_smg","reload_shotgun","impact","collision","cash","zombie_0","zombie_1","zombie_2","zombie_3","step_0","step_1","step_2","step_3","wind","rain","explosion","door_open","indoor","dry_fire","rifle_alt","theme_industry","theme_hospital","theme_lab","metalstep_0","metalstep_1","metalstep_2","metalstep_3"]
var streams: Dictionary = {}
static var procedural_thunder: AudioStreamWAV
static var procedural_wet_step: AudioStreamWAV

# Original filtered-noise Foley, generated once per process. No external
# recording is represented as licensed or authentic thunder.
static func _make_weather_clip(thunder: bool) -> AudioStreamWAV:
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = 16000
	var length := 35200 if thunder else 2800
	var pcm := PackedByteArray()
	pcm.resize(length*2)
	var random := RandomNumberGenerator.new()
	random.seed = 80081 if thunder else 80082
	var slow := 0.0
	var fast := 0.0
	for i in range(length):
		var time := float(i)/16000.0
		var noise := random.randf_range(-1.0,1.0)
		slow = lerpf(slow,noise,0.021 if thunder else 0.12)
		fast = lerpf(fast,noise,0.16 if thunder else 0.45)
		var envelope := (1.0-exp(-time*18.0))*exp(-time*1.8) if thunder else minf(1.0,time*140.0)*exp(-time*23.0)
		var value := (slow*1.4+fast*0.35+sin(time*TAU*43.0)*0.06) if thunder else (fast*0.65+noise*0.15)
		pcm.encode_s16(i*2,roundi(clampf(value*envelope,-0.8,0.8)*32767.0))
	clip.data = pcm
	return clip

func play_thunder(inside: bool) -> void:
	if is_instance_valid(listener):
		play_at("thunder",listener.global_position,-30.0 if inside else -20.0,0.93)
var voices: Array[AudioStreamPlayer2D] = []
var combat_cursor := 0
var effect_cursor := 6
var ambience: AudioStreamPlayer
var indoor_ambience: AudioStreamPlayer
var rain_ambience: AudioStreamPlayer
var chapter_ambience: AudioStreamPlayer
var chapter_theme := -1

func set_chapter_theme(stage: int) -> void:
	chapter_theme = stage
	if not is_instance_valid(chapter_ambience):
		return
	var key: String = str({1:"theme_industry",2:"theme_hospital",3:"theme_lab",4:"theme_industry"}.get(stage,""))
	if streams.has(key):
		var stream = streams[key].duplicate()
		if stream is AudioStreamWAV:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin = 0
			stream.loop_end = int(stream.get_length()*stream.mix_rate)
		chapter_ambience.stream = stream
		chapter_ambience.play()

func play_step(at: Vector2,inside: bool,index: int,wetness: float=0.0) -> void:
	var key := "metalstep_%d" % (index%4)
	if not inside or not streams.has(key):
		key = "step_%d" % (index%4)
	play_at(key,at,-18.0)
	if not inside and wetness>0.45:
		play_at("wet_step",at,-25.0,1.0)
var rain_mix := 0.0
var room_mix := 0.0
var last_impact := 0
var paused := false
var listener: Node2D
var duck := 0.0
var reload_cursor := 4

static func occlusion_gain(blocked: bool,distance: float) -> float:
	return -9.0 if blocked and distance>65.0 else 0.0
func _ready() -> void:
	for key in NAMES:
		var path: String = ROOT+key+".wav"
		if ResourceLoader.exists(path):
			var clip = load(path)
			if clip is AudioStream:
				streams[key] = clip
	if procedural_thunder==null:
		procedural_thunder = _make_weather_clip(true)
	if procedural_wet_step==null:
		procedural_wet_step = _make_weather_clip(false)
	streams["thunder"] = procedural_thunder
	streams["wet_step"] = procedural_wet_step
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
	indoor_ambience = AudioStreamPlayer.new()
	indoor_ambience.volume_db = -60.0
	add_child(indoor_ambience)
	if streams.has("indoor"):
		var room_loop = streams["indoor"].duplicate()
		if room_loop is AudioStreamWAV:
			room_loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
			room_loop.loop_begin = 0
			room_loop.loop_end = int(room_loop.get_length()*room_loop.mix_rate)
		indoor_ambience.stream = room_loop
		indoor_ambience.play()
	chapter_ambience = AudioStreamPlayer.new()
	chapter_ambience.volume_db = -60.0
	add_child(chapter_ambience)
	rain_ambience = AudioStreamPlayer.new()
	rain_ambience.volume_db = -60.0
	add_child(rain_ambience)
	if streams.has("rain"):
		var rain_loop = streams["rain"].duplicate()
		if rain_loop is AudioStreamWAV:
			rain_loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
			rain_loop.loop_begin = 0
			rain_loop.loop_end = int(rain_loop.get_length()*rain_loop.mix_rate)
		rain_ambience.stream = rain_loop
		rain_ambience.play()
func mix_environment(inside: bool,delta: float,rain: float=0.0,wind: float=0.0) -> void:
	room_mix = move_toward(room_mix,1.0 if inside else 0.0,delta*0.9)
	duck = move_toward(duck,0.0,delta*2.8)
	var ambience_gain := 1.0-duck*0.38
	ambience.volume_db = linear_to_db(maxf(0.001,(0.05+clampf(wind,0.0,1.0)*0.09)*(1.0-room_mix)*ambience_gain))
	indoor_ambience.volume_db = linear_to_db(maxf(0.001,0.07*room_mix*ambience_gain))
	rain_mix = move_toward(rain_mix,clampf(rain,0.0,1.0)*(1.0-room_mix),delta*1.2)
	rain_ambience.volume_db = linear_to_db(maxf(0.001,0.10*rain_mix*ambience_gain))
	chapter_ambience.volume_db = linear_to_db(maxf(0.001,0.085*(0.45+0.55*room_mix)*ambience_gain))
func play_at(key: String,at: Vector2,volume: float = -7.0,pitch: float=1.0) -> void:
	if key=="dry_fire" and not streams.has(key):
		key = "reload"
	if key=="smg" and streams.has("rifle_alt"):
		key = "rifle_alt"
	if paused or not streams.has(key) or voices.is_empty():
		return
	if key=="impact":
		var now := Time.get_ticks_msec()
		if now-last_impact<55:
			return
		last_impact = now
	# Reserve six voices for the player's weapon and reload. Crowds and
	# repeated impacts cannot interrupt the player's feedback.
	var weapon_sound := key in ["pistol","smg","rifle_alt","shotgun"]
	var reload_sound := key in ["reload","reload_smg","reload_shotgun","dry_fire"]
	var combat := weapon_sound or reload_sound
	var first := 0 if weapon_sound else (4 if reload_sound else 6)
	var last := 4 if weapon_sound else (6 if reload_sound else voices.size())
	var selected := -1
	for i in range(first,last):
		if not voices[i].playing:
			selected = i
			break
	if selected<0:
		if not combat and (key.begins_with("zombie_") or key.begins_with("step_") or key.begins_with("metalstep_") or key=="impact"):
			return
		selected = combat_cursor if weapon_sound else (reload_cursor if reload_sound else effect_cursor)
	if weapon_sound:
		combat_cursor = (selected+1)%4
		duck = maxf(duck,0.85)
	elif reload_sound:
		reload_cursor = 4+(selected-4+1)%2
	else:
		effect_cursor = 6+(selected-6+1)%(voices.size()-6)
	var voice: AudioStreamPlayer2D = voices[selected]
	voice.stop()
	voice.global_position = at
	voice.stream = streams[key]
	voice.pitch_scale = (randf_range(0.97,1.03) if weapon_sound else randf_range(0.94,1.06))*clampf(pitch,0.65,1.35)
	var attenuation_db := 0.0
	if not combat and is_instance_valid(listener) and listener.global_position.distance_to(at)>65.0:
		var query := PhysicsRayQueryParameters2D.create(listener.global_position,at,1)
		var blocked := not get_world_2d().direct_space_state.intersect_ray(query).is_empty()
		attenuation_db = occlusion_gain(blocked,listener.global_position.distance_to(at))
	if key=="explosion":
		duck = 1.0
	voice.volume_db = volume+attenuation_db
	voice.play()
func set_paused(value: bool) -> void:
	paused = value
	if is_instance_valid(ambience):
		ambience.stream_paused = value
	if is_instance_valid(indoor_ambience):
		indoor_ambience.stream_paused = value
	if is_instance_valid(rain_ambience):
		rain_ambience.stream_paused = value
	if is_instance_valid(chapter_ambience):
		chapter_ambience.stream_paused = value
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
	if is_instance_valid(indoor_ambience):
		indoor_ambience.stop()
		indoor_ambience.stream = null
	if is_instance_valid(rain_ambience):
		rain_ambience.stop()
		rain_ambience.stream = null
	if is_instance_valid(chapter_ambience):
		chapter_ambience.stop()
		chapter_ambience.stream = null
	for voice in voices:
		voice.stream = null
	streams.clear()
	voices.clear()
