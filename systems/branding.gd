extends RefCounted
const ROOT := "res://assets/art/branding/"
const FALLBACK = preload("res://assets/art/command_backdrop.svg")
const WALLPAPER := ROOT+"wallpaper.webp"
const LOADING := ROOT+"loading.webp"
const LOGO := ROOT+"logo.webp"
const ICON := ROOT+"icon.webp"

static func texture(path: String,fallback: Texture2D=null) -> Texture2D:
	if ResourceLoader.exists(path,"Texture2D"):
		var art := ResourceLoader.load(path,"Texture2D") as Texture2D
		if art!=null:
			return art
	return fallback

static func add_backdrop(parent: Control,path: String,shade: float=0.0) -> TextureRect:
	var bg := TextureRect.new()
	bg.texture = texture(path,FALLBACK)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if shade>0.0:
		var dim := ColorRect.new()
		dim.color = Color(0.025,0.035,0.045,shade)
		dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(dim)
		dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return bg
