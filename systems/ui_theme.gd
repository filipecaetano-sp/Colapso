extends RefCounted
const INK := Color("#0d1116")
const SURFACE := Color("#151b21")
const EDGE := Color("#3e4952")
const TEXT := Color("#e3e7e6")
const MUTED := Color("#a9b6bf")
const ALERT := Color("#b64d44")
const GOLD := Color("#f2bd71")
const KIT := "res://assets/art/ui_kit/"
const Atlas = preload("res://systems/ui_atlas.gd")

static func skin(id: String,padding: float=9.0) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = load(KIT+id+".svg") as Texture2D
	# The approved orange primary asset is an isolated, text-free image.
	# Rounded neutral controls retain nine-slice vector geometry.
	if id in ["primary_normal","button_normal","button_hover","button_pressed","progress_bg"]:
		style.texture = Atlas.modern_or(id,style.texture)
	var tex_size := style.texture.get_size()
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		style.set_texture_margin(side,minf(24.0,tex_size.x*0.20) if side==SIDE_LEFT or side==SIDE_RIGHT else minf(14.0,tex_size.y*0.24))
		style.set_content_margin(side,padding)
	return style
static func frame(fill: Color=SURFACE,edge: Color=EDGE,padding: float=12.0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(1)
	style.border_width_bottom = 1
	style.set_corner_radius_all(9)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		style.set_content_margin(side,padding)
	return style
static func build() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 18
	theme.set_color("font_color","Label",TEXT)
	theme.set_color("font_color","Button",TEXT)
	theme.set_color("font_hover_color","Button",Color.WHITE)
	theme.set_color("font_pressed_color","Button",Color.WHITE)
	theme.set_color("font_disabled_color","Button",Color("#68737a"))
	theme.set_stylebox("normal","Button",skin("button_normal"))
	theme.set_stylebox("hover","Button",skin("button_hover"))
	theme.set_stylebox("pressed","Button",skin("button_pressed"))
	theme.set_stylebox("disabled","Button",skin("button_disabled"))
	var focus := frame(Color(0,0,0,0),Color("#a7c5cf"),0.0)
	focus.draw_center = false
	focus.set_border_width_all(2)
	theme.set_stylebox("focus","Button",focus)
	theme.set_stylebox("panel","PanelContainer",skin("panel",12.0))
	theme.set_stylebox("panel","PopupPanel",skin("panel",12.0))
	theme.set_stylebox("normal","LineEdit",skin("button_normal",10.0))
	theme.set_stylebox("focus","LineEdit",focus)
	for state in ["normal","hover","pressed","disabled"]:
		theme.set_stylebox(state,"OptionButton",skin("button_"+state,9.0))
	for pair in [["checked","checkbox_on"],["unchecked","checkbox_off"]]:
		var check := Atlas.modern(str(pair[1]))
		if check!=null:
			theme.set_icon(str(pair[0]),"CheckBox",check)
	theme.set_stylebox("background","ProgressBar",skin("progress_bg",0.0))
	theme.set_stylebox("fill","ProgressBar",skin("progress_fill",0.0))
	return theme
static func primary(button: Button) -> void:
	button.add_theme_stylebox_override("normal",skin("primary_normal"))
	button.add_theme_stylebox_override("hover",skin("primary_hover"))
	button.add_theme_stylebox_override("pressed",skin("primary_pressed"))
