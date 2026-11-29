@tool
extends RefCounted

const INK := Color("e4e9ee")
const MUTED := Color("99a5b2")
const ACCENT := Color("81d6b4")
const SURFACE := Color("20252c")
const LINE := Color("404953")

static func panel(bg: Color, border: Color, radius: int = 6, margin: float = 8.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		s.set_content_margin(side, margin)
	return s

static func button(b: Button, primary: bool = false) -> void:
	var base := Color("6285a5") if primary else Color("303740")
	b.add_theme_stylebox_override("normal", panel(base, base if primary else LINE, 5, 5.0))
	b.add_theme_stylebox_override("hover", panel(base.lightened(0.10), ACCENT, 5, 5.0))
	b.add_theme_stylebox_override("pressed", panel(base.darkened(0.12), ACCENT, 5, 5.0))
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_hover_color", INK)
	b.add_theme_color_override("font_pressed_color", INK)
	b.custom_minimum_size.y = 28.0

static func slider(slider_node: HSlider) -> void:
	var track := panel(Color("404953"), Color.TRANSPARENT, 3, 2.0)
	var fill := panel(Color("739bc1"), Color.TRANSPARENT, 3, 2.0)
	slider_node.add_theme_stylebox_override("slider", track)
	slider_node.add_theme_stylebox_override("grabber_area", fill)
	slider_node.add_theme_stylebox_override("grabber_area_highlight", fill)
	slider_node.custom_minimum_size.y = 24.0


static func state_color(fps: float, target: float = 60.0) -> Color:
	if fps <= 0.0 or not is_finite(fps): return MUTED
	if fps >= target: return ACCENT
	if fps >= target * 0.75: return Color("e4c16b")
	if fps >= target * 0.5: return Color("e8a064")
	return Color("f07878")

static func neutral_theme() -> Theme:
	var t := Theme.new()
	t.default_font = ThemeDB.fallback_font
	t.default_font_size = 14
	for type in ["Label", "Button", "CheckBox", "CheckButton", "OptionButton", "PopupMenu", "LineEdit", "SpinBox", "ItemList", "TabContainer"]:
		for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_selected_color", "font_hover_pressed_color"]:
			t.set_color(key, type, INK)
		t.set_color("font_disabled_color", type, Color("818b98"))
	for type in ["Button", "OptionButton", "LineEdit"]:
		for state in ["normal", "hover", "pressed", "disabled", "focus", "read_only"]:
			var bg := Color("303740") if state == "normal" else Color("3b4857")
			if state == "disabled" or state == "read_only": bg = Color("282d34")
			if state == "focus": bg = Color.TRANSPARENT
			t.set_stylebox(state, type, panel(bg, LINE if state != "focus" else Color("739bc1"), 4, 7.0))
	t.set_stylebox("panel", "PopupMenu", panel(Color("292f38"), LINE, 4, 6.0))
	t.set_stylebox("hover", "PopupMenu", panel(Color("40566e"), Color.TRANSPARENT, 3, 4.0))
	t.set_stylebox("panel", "ItemList", panel(Color("191e25"), LINE, 4, 4.0))
	for state in ["selected", "selected_focus"]:
		t.set_stylebox(state, "ItemList", panel(Color("344e68"), Color("6285a5"), 3, 4.0))
	t.set_stylebox("panel", "TabContainer", StyleBoxEmpty.new())
	return t
