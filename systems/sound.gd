extends Node2D
const ROOT := "res://assets/audio/generated/"
const NAMES = ["pistol","smg","shotgun","reload","reload_smg","reload_shotgun","impact","collision","cash","zombie_0","zombie_1","zombie_2","zombie_3","step_0","step_1","step_2","step_3","wind","rain","explosion","door_open","indoor","dry_fire","rifle_alt","theme_industry","theme_hospital","theme_lab","metalstep_0","metalstep_1","metalstep_2","metalstep_3","impact_metal_0","impact_metal_1","impact_wood_0","impact_wood_1","impact_concrete_0","impact_concrete_1","zombie_4","zombie_5","zombie_6","zombie_7","zombie_8","zombie_9","zombie_10","zombie_11","rifle_heavy","reload_alt","reload_single","explosion_alt"]
var streams: Dictionary = {}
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

func play_step(at: Vector2,inside: bool,index: int) -> void:
	var key := "metalstep_%d" % (index%4)
	if not inside or not streams.has(key):
		key = "step_%d" % (index%4)
	play_at(key,at,-18.0)
var rain_mix := 0.0
var room_mix := 0.0
var last_impact := -1000
var surface_cursor := {}
var variant_cursor: Dictionary = {}
var vocal_order: Array[String] = []
var last_vocal := ""
const SAMPLE_GROUPS := {"pistol":["pistol"],"smg":["smg","rifle_alt"],"rifle_alt":["rifle_alt"],"rifle_heavy":["rifle_heavy","rifle_alt"],"reload":["reload","reload_alt"],"reload_single":["reload_single","reload"],"explosion":["explosion","explosion_alt"]}
var room_bus: StringName
var blocked_bus: StringName
var room_reverb: AudioEffectReverb
var occlusion_filter: AudioEffectLowPassFilter
var paused := false
var listener: Node2D
var duck := 0.0
var reload_cursor := 4

static func occlusion_gain(blocked: bool,distance: float) -> float:
	return -9.0 if blocked and distance>65.0 else 0.0
static func reverb_wet(mix: float) -> float:
	return lerpf(0.025,0.23,clampf(mix,0.0,1.0))

func _create_acoustic_buses() -> void:
	room_bus = StringName("COLAPSO_ROOM_"+str(get_instance_id()))
	blocked_bus = StringName("COLAPSO_BLOCKED_"+str(get_instance_id()))
	AudioServer.add_bus()
	var room_index := AudioServer.bus_count-1
	AudioServer.set_bus_name(room_index,room_bus)
	AudioServer.set_bus_send(room_index,"Master")
	room_reverb = AudioEffectReverb.new()
	room_reverb.room_size = 0.58
	room_reverb.damping = 0.62
	room_reverb.dry = 1.0
	room_reverb.wet = reverb_wet(0.0)
	AudioServer.add_bus_effect(room_index,room_reverb)
	AudioServer.add_bus()
	var blocked_index := AudioServer.bus_count-1
	AudioServer.set_bus_name(blocked_index,blocked_bus)
	AudioServer.set_bus_send(blocked_index,room_bus)
	occlusion_filter = AudioEffectLowPassFilter.new()
	occlusion_filter.cutoff_hz = 1650.0
	AudioServer.add_bus_effect(blocked_index,occlusion_filter)

func play_material(at: Vector2,material: String,volume: float=-18.0) -> void:
	var kind := material if material in ["metal","wood","concrete"] else "concrete"
	var index := int(surface_cursor.get(kind,0))
	surface_cursor[kind] = (index+1)%2
	var key := "impact_%s_%d" % [kind,index]
	play_at(key if streams.has(key) else "impact",at,volume)

func _ready() -> void:
	_create_acoustic_buses()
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
		voice.bus = room_bus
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
func mix_environment(inside: bool,delta: float,rain: float=0.0) -> void:
	room_mix = move_toward(room_mix,1.0 if inside else 0.0,delta*0.9)
	if room_reverb!=null:
		room_reverb.wet = reverb_wet(room_mix)
	duck = move_toward(duck,0.0,delta*2.8)
	var ambience_gain := 1.0-duck*0.38
	ambience.volume_db = linear_to_db(maxf(0.001,0.05*(1.0-room_mix)*ambience_gain))
	indoor_ambience.volume_db = linear_to_db(maxf(0.001,0.07*room_mix*ambience_gain))
	rain_mix = move_toward(rain_mix,clampf(rain,0.0,1.0)*(1.0-room_mix),delta*1.2)
	rain_ambience.volume_db = linear_to_db(maxf(0.001,0.10*rain_mix*ambience_gain))
	chapter_ambience.volume_db = linear_to_db(maxf(0.001,0.085*(0.45+0.55*room_mix)*ambience_gain))
func next_sample(key: String) -> String:
	if key.begins_with("zombie_"):
		if vocal_order.is_empty():
			for i in range(12):
				var candidate := "zombie_%d" % i
				if streams.has(candidate):
					vocal_order.append(candidate)
			vocal_order.shuffle()
			if vocal_order.size()>1 and vocal_order.back()==last_vocal:
				var first_clip: String = vocal_order[0]
				vocal_order[0] = vocal_order.back()
				vocal_order[vocal_order.size()-1] = first_clip
		if not vocal_order.is_empty():
			last_vocal = vocal_order.pop_back()
			return last_vocal
		return key
	if not SAMPLE_GROUPS.has(key):
		return key
	var available: Array[String] = []
	for candidate in SAMPLE_GROUPS[key]:
		if streams.has(candidate):
			available.append(candidate)
	if available.is_empty():
		return "smg" if key=="rifle_alt" or key=="rifle_heavy" else key
	var index := int(variant_cursor.get(key,0))%available.size()
	variant_cursor[key] = (index+1)%available.size()
	return available[index]

func play_at(key: String,at: Vector2,volume: float = -7.0) -> void:
	if paused:
		return
	var event_key := key
	if key=="dry_fire" and not streams.has(key):
		key = "reload"
	key = next_sample(key)
	if paused or not streams.has(key) or voices.is_empty():
		return
	if key.begins_with("impact"):
		var now := Time.get_ticks_msec()
		if now-last_impact<55:
			return
		last_impact = now
	# Reserve six voices for the player's weapon and reload. Crowds and
	# repeated impacts cannot interrupt the player's feedback.
	var weapon_sound := event_key in ["pistol","smg","rifle_alt","rifle_heavy","shotgun"]
	var reload_sound := event_key in ["reload","reload_smg","reload_shotgun","reload_single","dry_fire"]
	var combat := weapon_sound or reload_sound
	var first := 0 if weapon_sound else (4 if reload_sound else 6)
	var last := 4 if weapon_sound else (6 if reload_sound else voices.size())
	var selected := -1
	for i in range(first,last):
		if not voices[i].playing:
			selected = i
			break
	if selected<0:
		if not combat and (key.begins_with("zombie_") or key.begins_with("step_") or key.begins_with("metalstep_") or key.begins_with("impact")):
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
	voice.pitch_scale = randf_range(0.97,1.03) if weapon_sound else randf_range(0.94,1.06)
	var attenuation_db := 0.0
	var blocked := false
	if not combat and is_instance_valid(listener) and listener.global_position.distance_to(at)>65.0:
		var query := PhysicsRayQueryParameters2D.create(listener.global_position,at,1)
		blocked = not get_world_2d().direct_space_state.intersect_ray(query).is_empty()
		attenuation_db = occlusion_gain(blocked,listener.global_position.distance_to(at))
	if event_key=="explosion":
		duck = 1.0
	voice.bus = blocked_bus if blocked else room_bus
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
	vocal_order.clear()
	variant_cursor.clear()
	voices.clear()
	for name_bus in [blocked_bus,room_bus]:
		var index := AudioServer.get_bus_index(name_bus)
		if index>0:
			AudioServer.remove_bus(index)
	room_reverb = null
	occlusion_filter = null
