extends RefCounted
const INK := Color("#10151b")
const SURFACE := Color("#202830")
const EDGE := Color("#4e5b65")
const TEXT := Color("#e3e7e6")
const MUTED := Color("#a9b6bf")
const ALERT := Color("#b64d44")
const GOLD := Color("#d6b279")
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
	theme.set_stylebox("normal","Button",frame(Color("#252f39"),EDGE,9.0))
	theme.set_stylebox("hover","Button",frame(Color("#344650"),Color("#91b7c7"),9.0))
	theme.set_stylebox("pressed","Button",frame(Color("#563033"),Color("#dc7768"),9.0))
	theme.set_stylebox("disabled","Button",frame(Color("#171d23"),Color("#343c43"),9.0))
	var focus := frame(Color(0,0,0,0),Color("#a7c5cf"),0.0)
	focus.draw_center = false
	focus.set_border_width_all(2)
	theme.set_stylebox("focus","Button",focus)
	theme.set_stylebox("panel","PanelContainer",frame())
	theme.set_stylebox("background","ProgressBar",frame(Color("#11171d"),Color("#3c4851"),0.0))
	theme.set_stylebox("fill","ProgressBar",frame(Color("#9fba9d"),Color("#9fba9d"),0.0))
	return theme
static func primary(button: Button) -> void:
	button.add_theme_stylebox_override("normal",frame(Color("#743334"),Color("#cc7362"),9.0))
	button.add_theme_stylebox_override("hover",frame(Color("#92423d"),Color("#f0a98f"),9.0))
	button.add_theme_stylebox_override("pressed",frame(Color("#522c2c"),Color("#a45c50"),9.0))
