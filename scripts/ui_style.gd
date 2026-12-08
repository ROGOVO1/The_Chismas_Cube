class_name UIStyle
## Petits outils pour garder le même style partout (boutons rouge et or de Noël).

const RED := Color(0.62, 0.1, 0.12)
const RED_HOVER := Color(0.78, 0.16, 0.16)
const RED_PRESSED := Color(0.45, 0.06, 0.08)
const GOLD := Color(1.0, 0.83, 0.35)
const PANEL_BG := Color(0.1, 0.05, 0.07, 0.88)


static func box(bg: Color, border := GOLD, border_width := 2, radius := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_width)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(12)
	return s


## sound : le bruitage joué quand on clique ("" pour aucun).
static func button(text: String, font_size := 26, min_size := Vector2(280, 56), sound := "click") -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", GOLD)
	b.add_theme_color_override("font_pressed_color", GOLD)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.4))
	b.add_theme_stylebox_override("normal", box(RED))
	b.add_theme_stylebox_override("hover", box(RED_HOVER))
	b.add_theme_stylebox_override("pressed", box(RED_PRESSED))
	b.add_theme_stylebox_override("disabled", box(RED.darkened(0.5), GOLD.darkened(0.5)))
	if sound != "":
		b.pressed.connect(func(): Sound.play(sound, -4.0))
	return b


static func label(text: String, font_size := 22, color := Color.WHITE, outline := 6) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", outline)
	return l


static func panel() -> PanelContainer:
	var p := PanelContainer.new()
	var s := box(PANEL_BG, GOLD, 3, 14)
	s.set_content_margin_all(28)
	p.add_theme_stylebox_override("panel", s)
	return p
