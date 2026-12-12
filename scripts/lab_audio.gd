extends Node
class_name LabAudio

# Licensed recorded gunfire; original synthesized foley for other effects and asset-free tests.
const RATE := 22050
var sounds: Dictionary = {}
var voices: Array[AudioStreamPlayer] = []
var recorded: Dictionary = {}
var variant_cursor: Dictionary = {}
const RECORDED_DIR := "res://art/weapon_audio_generated/"
var cursor := 0

func _ready() -> void:
	for key in ["shot","pistol","shotgun"]:
		var variants: Array[AudioStreamWAV] = []
		for i in range(3):
			var path: String = RECORDED_DIR+str(key)+"_"+str(i)+".wav"
			if ResourceLoader.exists(path,"AudioStreamWAV"):
				var sample := load(path) as AudioStreamWAV
				if sample!=null:
					variants.append(sample)
		if not variants.is_empty():
			recorded[key] = variants
			variant_cursor[key] = 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 911
	for name in ["shot","reload_out","reload_in","reload_ready","empty","hit","impact_metal","impact_wood","impact_stone","pistol","shotgun","knife","grenade"]:
		if recorded.has(name):
			continue
		var duration := 0.42 if name=="grenade" else (0.24 if name=="shotgun" else (0.18 if name=="shot" or name.begins_with("reload") else 0.12))
		var count := int(duration*RATE)
		var data := PackedByteArray()
		data.resize(count*2)
		var last := 0.0
		for i in range(count):
			var t := float(i)/RATE
			var noise := rng.randf_range(-1.0,1.0)
			last = lerpf(last,noise,0.22)
			var value := 0.0
			match name:
				"shot":
					value = (noise*0.58+last*0.35+sin(TAU*(112.0*t-180.0*t*t))*0.28)*exp(-t*29.0)
				"pistol":
					value = (noise*0.67+sin(TAU*180.0*t)*0.18)*exp(-t*53.0)
				"shotgun":
					value = (noise*0.48+last*0.55+sin(TAU*75.0*t)*0.33)*exp(-t*21.0)
				"knife":
					value = (noise-last)*0.42*exp(-absf(t-0.045)*48.0)
				"grenade":
					value = (last*0.70+noise*0.22+sin(TAU*48.0*t)*0.45)*exp(-t*9.0)
				"reload_out","reload_in","reload_ready":
					var freq: float = 510.0 if name=="reload_out" else (780.0 if name=="reload_in" else 1050.0)
					var env := exp(-absf(t-0.025)*125.0)+exp(-absf(t-0.085)*150.0)*0.48
					value = (noise*0.45+sin(TAU*freq*t)*0.19)*env
				"empty":
					value = (noise*0.45+sin(TAU*1100.0*t)*0.23)*exp(-t*95.0)
				"hit":
					value = (last*0.65+sin(TAU*210.0*t)*0.28)*exp(-t*48.0)
				"impact_metal":
					value = (noise*0.22+sin(TAU*1470.0*t)*0.28+sin(TAU*2140.0*t)*0.16)*exp(-t*45.0)
				"impact_wood":
					value = (last*0.52+sin(TAU*160.0*t)*0.19)*exp(-t*57.0)
				"impact_stone":
					value = (noise*0.30+last*0.45)*exp(-t*72.0)
			var sample := clampi(roundi(value*27000.0),-32768,32767)
			data.encode_s16(i*2,sample)
		var wave := AudioStreamWAV.new()
		wave.format = AudioStreamWAV.FORMAT_16_BITS
		wave.mix_rate = RATE
		wave.stereo = false
		wave.data = data
		sounds[name] = wave
	for i in range(8):
		var voice := AudioStreamPlayer.new()
		voice.volume_db = -10.0
		add_child(voice)
		voices.append(voice)

func has_sound(name: String) -> bool:
	return sounds.has(name) or (recorded.has(name) and not recorded[name].is_empty())

func play_sound(name: String) -> void:
	if not has_sound(name) or voices.is_empty():
		return
	var voice := voices[cursor]
	cursor = (cursor+1)%voices.size()
	if recorded.has(name):
		var variants: Array = recorded[name]
		var index := int(variant_cursor[name])
		voice.stream = variants[index]
		variant_cursor[name] = (index+1)%variants.size()
		voice.pitch_scale = 0.97+0.03*float(index%3)
		voice.volume_db = -7.0
	else:
		voice.stream = sounds[name]
		voice.pitch_scale = 1.0
		voice.volume_db = -10.0
	voice.play()
