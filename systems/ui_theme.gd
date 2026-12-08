extends RefCounted
const INK := Color("#10151b")
const SURFACE := Color("#202830")
const EDGE := Color("#4e5b65")
const TEXT := Color("#e3e7e6")
const MUTED := Color("#a9b6bf")
const ALERT := Color("#b64d44")
const GOLD := Color("#f2bd71")
const KIT := "res://assets/art/ui_kit/"
const Atlas = preload("res://systems/ui_atlas.gd")

static func skin(id: String,padding: float=9.0) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = load(KIT+id+".svg") as Texture2D
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		style.set_texture_margin(side,24.0 if side==SIDE_LEFT or side==SIDE_RIGHT else 14.0)
		style.set_content_margin(side,padding)
	return style
static func frame(fill: Color=SURFACE,edge: Color=EDGE,padding: float=12.0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(1)
	style.border_width_bottom = 3
	style.set_corner_radius_all(3)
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
	theme.set_stylebox("background","ProgressBar",frame(Color("#090e13"),Color("#596b75"),0.0))
	theme.set_stylebox("fill","ProgressBar",frame(Color("#ed622b"),Color("#ffb36d"),0.0))
	return theme
static func primary(button: Button) -> void:
	button.add_theme_stylebox_override("normal",skin("primary_normal"))
	button.add_theme_stylebox_override("hover",skin("primary_hover"))
	button.add_theme_stylebox_override("pressed",skin("primary_pressed"))
