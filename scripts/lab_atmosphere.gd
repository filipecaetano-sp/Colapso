extends Node2D

const MAX_EFFECTS := 3
const UPDATE_INTERVAL := 0.10
static var beam_texture: ImageTexture
static var haze_texture: ImageTexture
var occluder_count := 0
var wetspots: Array[Vector2] = []
var active_wet: Array[Vector2] = []
var draw_elapsed := 0.0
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
	for p in spec.get("wetspots",[]):
		wetspots.append(Vector2(float(p[0]),float(p[1])))
	if haze_texture==null:
		var haze := Image.create(64,64,false,Image.FORMAT_RGBA8)
		for y in range(64):
			for x in range(64):
				var r := Vector2((x-31.5)/31.5,(y-31.5)/31.5).length()
				haze.set_pixel(x,y,Color(1.0,1.0,1.0,pow(maxf(0.0,1.0-r),2.2)))
		haze_texture = ImageTexture.create_from_image(haze)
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
	flashlight.shadow_enabled = true
	flashlight.shadow_color = Color(0,0,0,0.85)
	flashlight.shadow_filter = Light2D.SHADOW_FILTER_PCF5
	flashlight.shadow_filter_smooth = 1.0
	for wall in spec.get("occluders",[]):
		var x := float(wall[0])
		var y := float(wall[1])
		var w := float(wall[2])-x
		var h := float(wall[3])-y
		var occluder := LightOccluder2D.new()
		var polygon := OccluderPolygon2D.new()
		polygon.polygon = PackedVector2Array([Vector2.ZERO,Vector2(w,0),Vector2(w,h),Vector2(0,h)])
		occluder.occluder = polygon
		occluder.position = Vector2(x,y)
		add_child(occluder)
		occluder_count += 1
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
	draw_elapsed += delta
	if draw_elapsed>=1.0/24.0:
		draw_elapsed = 0.0
		queue_redraw()
	elapsed += delta
	if elapsed<UPDATE_INTERVAL:
		return
	elapsed = 0.0
	active.clear()
	var area := Rect2(center-size*0.5,size).grow(160.0)
	for point in hotspots:
		if area.has_point(point) and active.size()<MAX_EFFECTS:
			active.append(point)
	active_wet.clear()
	for point in wetspots:
		if area.has_point(point) and active_wet.size()<2:
			active_wet.append(point)
	queue_redraw()

func _draw() -> void:
	for index in range(active.size()):
		var center := active[index]
		var phase := clock+float(index)*1.7
		if effect=="alarm":
			var intensity := 0.035+0.04*(0.5+0.5*sin(phase*2.1))
			draw_texture_rect(haze_texture,Rect2(center-Vector2(120,120),Vector2(240,240)),false,Color(1.0,0.13,0.08,intensity*3.0))
		elif effect=="steam":
			for i in range(7):
				var age := fposmod(phase*0.22+float(i)/7.0,1.0)
				var p := center+Vector2(sin(float(i)*2.3+phase)*22.0,-age*105.0)
				var radius := 12.0+age*32.0
				draw_texture_rect(haze_texture,Rect2(p-Vector2.ONE*radius,Vector2.ONE*radius*2.0),false,Color(0.72,0.77,0.78,0.18*sin(age*PI)))
			if fposmod(phase,6.0)<0.12:
				for i in range(3):
					draw_line(center,center+Vector2(18.0+float(i)*10.0,-12.0-float(i)*7.0),Color(1.0,0.69,0.22,0.7),1.5)
		else:
			for i in range(12):
				var p := center+Vector2(sin(float(i)*12.7+phase*0.21)*145.0,cos(float(i)*5.1+phase*0.17)*100.0)
				draw_circle(p,1.2+float(i%3)*0.35,Color(tint.r,tint.g,tint.b,0.13))

	# Only nearby authored wet patches receive animation; not every floor tile.
	for index in range(active_wet.size()):
		var p := active_wet[index]
		var age := fposmod(clock*0.60+float(index)*0.37,1.0)
		if age<0.26:
			var drop := p+Vector2(0,-26.0*(1.0-age/0.26))
			draw_line(drop,drop+Vector2(0,4),Color(0.70,0.80,0.84,0.55),1.0)
		else:
			var progress := (age-0.26)/0.74
			draw_arc(p,2.0+progress*17.0,0.0,TAU,20,Color(0.57,0.72,0.77,0.27*(1.0-progress)),1.0,true)
