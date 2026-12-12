extends Node2D

const MAX_EFFECTS := 3
const UPDATE_INTERVAL := 0.10
static var beam_texture: ImageTexture
var hotspots: Array[Vector2] = []
var active: Array[Vector2] = []
var lamps: Array[AudioStreamPlayer2D] = []
var flashlight: PointLight2D
var effect := "dust"
var tint := Color.WHITE
var elapsed := 0.0
var clock := 0.0
var fading := false

func configure(spec: Dictionary) -> void:
	z_index = 4
	effect = str(spec.get("effect","dust"))
	var raw: Array = spec.get("color",[200,210,220])
	tint = Color(float(raw[0])/255.0,float(raw[1])/255.0,float(raw[2])/255.0)
	for p in spec.get("hotspots",[]):
		hotspots.append(Vector2(float(p[0]),float(p[1])))
	if beam_texture==null:
		var image := Image.create(192,192,false,Image.FORMAT_RGBA8)
		for y in range(192):
			for x in range(192):
				var p := Vector2((x-96.0)/95.0,(y-96.0)/95.0)
				var r := p.length()
				var cone := smoothstep(0.60,0.94,p.normalized().x)
				var alpha := maxf(0.0,1.0-r)*cone if r>0.02 else 0.0
				image.set_pixel(x,y,Color(alpha,alpha,alpha,1.0))
		beam_texture = ImageTexture.create_from_image(image)
	flashlight = PointLight2D.new()
	flashlight.texture = beam_texture
	flashlight.texture_scale = 4.0
	flashlight.energy = 0.42
	flashlight.color = Color(0.94,0.96,0.90)
	flashlight.shadow_enabled = false
	flashlight.z_index = 0
	add_child(flashlight)
	var sound_path := str(spec.get("audio",""))
	if not sound_path.is_empty():
		var stream := load(sound_path) as AudioStreamWAV
		if stream!=null:
			stream = stream.duplicate() as AudioStreamWAV
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_end = int(stream.data.size()/2.0)
			for i in range(mini(2,hotspots.size())):
				var voice := AudioStreamPlayer2D.new()
				voice.stream = stream
				voice.position = hotspots[i*3]
				voice.max_distance = 1300.0
				voice.attenuation = 1.25
				voice.volume_db = -45.0
				add_child(voice)
				voice.play()
				lamps.append(voice)

func fade_out() -> void:
	fading = true

func update_view(actor: Vector2,direction: Vector2,center: Vector2,size: Vector2,delta: float) -> void:
	if flashlight!=null:
		flashlight.position = actor
		if direction.length_squared()>0.01:
			flashlight.rotation = lerp_angle(flashlight.rotation,direction.angle(),1.0-exp(-12.0*delta))
	for voice in lamps:
		voice.volume_db = move_toward(voice.volume_db,-55.0 if fading else -22.0,delta*18.0)
	clock += delta
	elapsed += delta
	if elapsed<UPDATE_INTERVAL:
		return
	elapsed = 0.0
	active.clear()
	var area := Rect2(center-size*0.5,size).grow(160.0)
	for point in hotspots:
		if area.has_point(point) and active.size()<MAX_EFFECTS:
			active.append(point)
	queue_redraw()

func _draw() -> void:
	for index in range(active.size()):
		var center := active[index]
		var phase := clock+float(index)*1.7
		if effect=="alarm":
			var intensity := 0.035+0.04*(0.5+0.5*sin(phase*2.1))
			for ring in range(4):
				draw_circle(center,42.0+float(ring)*22.0,Color(1.0,0.13,0.08,intensity*0.25))
		elif effect=="steam":
			for i in range(7):
				var age := fposmod(phase*0.22+float(i)/7.0,1.0)
				var p := center+Vector2(sin(float(i)*2.3+phase)*22.0,-age*105.0)
				draw_circle(p,7.0+age*19.0,Color(0.72,0.77,0.78,0.055*sin(age*PI)))
			if fposmod(phase,6.0)<0.12:
				for i in range(3):
					draw_line(center,center+Vector2(18.0+float(i)*10.0,-12.0-float(i)*7.0),Color(1.0,0.69,0.22,0.7),1.5)
		else:
			for i in range(12):
				var p := center+Vector2(sin(float(i)*12.7+phase*0.21)*145.0,cos(float(i)*5.1+phase*0.17)*100.0)
				draw_circle(p,1.2+float(i%3)*0.35,Color(tint.r,tint.g,tint.b,0.13))
