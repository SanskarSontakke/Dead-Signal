extends Node

const COL_BG_DEEP := Color("0B0F14")
const COL_BG_SURFACE := Color(0.043, 0.059, 0.078, 0.90)
const COL_GUNMETAL := Color("141C26")
const COL_GUNMETAL_LIGHT := Color("1E2A38")
const COL_BORDER := Color("2A3A4E")
const COL_AMBER := Color("F5A623")
const COL_AMBER_DARK := Color("C47F12")
const COL_CYAN := Color("22D3EE")
const COL_EMERALD := Color("10B981")
const COL_DANGER := Color("EF4444")
const COL_TEXT := Color("F1F5F9")
const COL_MUTED := Color("8FA3B8")

var theme: Theme

func _ready() -> void:
	theme = _build_theme()

func make_panel_style(bg: Color = COL_BG_SURFACE, border: Color = COL_BORDER, radius: int = 3, border_w: int = 1) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	return sb

func make_btn_style(bg: Color, border: Color, radius: int = 3, border_w: int = 1) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	return sb

func style_primary_button(btn: Button) -> void:
	btn.add_theme_stylebox_override("normal", make_btn_style(COL_AMBER, Color("FBD37D"), 3, 1))
	btn.add_theme_stylebox_override("hover", make_btn_style(Color("FFB940"), Color("FFE0A3"), 3, 1))
	btn.add_theme_stylebox_override("pressed", make_btn_style(COL_AMBER_DARK, Color("FFE0A3"), 3, 2))
	btn.add_theme_color_override("font_color", Color("120D04"))
	btn.add_theme_color_override("font_hover_color", Color("120D04"))
	btn.add_theme_color_override("font_pressed_color", Color("120D04"))

func style_danger_button(btn: Button) -> void:
	btn.add_theme_stylebox_override("normal", make_btn_style(Color(0.937, 0.267, 0.267, 0.22), COL_DANGER, 3, 1))
	btn.add_theme_stylebox_override("hover", make_btn_style(Color(0.937, 0.267, 0.267, 0.36), COL_DANGER, 3, 1))
	btn.add_theme_stylebox_override("pressed", make_btn_style(Color(0.937, 0.267, 0.267, 0.50), Color("FCA5A5"), 3, 1))
	btn.add_theme_color_override("font_color", Color("FECACA"))

func _make_slider_grabber(color: Color, size: int = 18) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var half := float(size - 1) * 0.5
	var r := half - 1.0
	for y in range(size):
		for x in range(size):
			var d := Vector2(x - half, y - half).length()
			if d <= r - 2.0:
				img.set_pixel(x, y, color)
			elif d <= r:
				img.set_pixel(x, y, COL_TEXT)
			else:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	return ImageTexture.create_from_image(img)

func _build_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 12

	# Panels
	t.set_stylebox("panel", "PanelContainer", make_panel_style(COL_BG_SURFACE, COL_BORDER, 3, 1))
	t.set_stylebox("panel", "Panel", make_panel_style(COL_BG_SURFACE, COL_BORDER, 3, 1))

	# Labels
	t.set_color("font_color", "Label", COL_TEXT)
	t.set_font_size("font_size", "Label", 12)

	# Buttons
	t.set_stylebox("normal", "Button", make_btn_style(COL_GUNMETAL, COL_BORDER, 3, 1))
	t.set_stylebox("hover", "Button", make_btn_style(COL_GUNMETAL_LIGHT, COL_AMBER, 3, 1))
	t.set_stylebox("pressed", "Button", make_btn_style(Color(0.96, 0.65, 0.14, 0.25), COL_AMBER, 3, 2))
	t.set_stylebox("disabled", "Button", make_btn_style(Color(0.08, 0.10, 0.13, 0.5), Color(0.16, 0.22, 0.29, 0.5), 3, 1))
	t.set_stylebox("focus", "Button", make_btn_style(Color(0, 0, 0, 0), COL_AMBER, 3, 1))
	t.set_color("font_color", "Button", COL_TEXT)
	t.set_color("font_hover_color", "Button", COL_AMBER)
	t.set_color("font_pressed_color", "Button", COL_TEXT)
	t.set_color("font_disabled_color", "Button", COL_MUTED)
	t.set_font_size("font_size", "Button", 12)

	# Sleek HSlider (4px track, amber fill, 18px grabber)
	var track := StyleBoxFlat.new()
	track.bg_color = Color("1E293B")
	track.set_corner_radius_all(2)
	track.content_margin_top = 2
	track.content_margin_bottom = 2
	var fill := StyleBoxFlat.new()
	fill.bg_color = COL_AMBER
	fill.set_corner_radius_all(2)
	fill.content_margin_top = 2
	fill.content_margin_bottom = 2

	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	var grabber := _make_slider_grabber(COL_AMBER, 18)
	var grabber_hi := _make_slider_grabber(Color("FFE0A3"), 18)
	t.set_icon("grabber", "HSlider", grabber)
	t.set_icon("grabber_highlight", "HSlider", grabber_hi)
	t.set_icon("grabber_disabled", "HSlider", grabber)

	# LineEdit
	var edit_bg := make_btn_style(COL_BG_DEEP, COL_BORDER, 3, 1)
	var edit_focus := make_btn_style(COL_BG_DEEP, COL_CYAN, 3, 1)
	t.set_stylebox("normal", "LineEdit", edit_bg)
	t.set_stylebox("focus", "LineEdit", edit_focus)
	t.set_color("font_color", "LineEdit", COL_TEXT)
	t.set_color("font_placeholder_color", "LineEdit", COL_MUTED)

	# OptionButton
	t.set_stylebox("normal", "OptionButton", make_btn_style(COL_GUNMETAL, COL_BORDER, 3, 1))
	t.set_stylebox("hover", "OptionButton", make_btn_style(COL_GUNMETAL_LIGHT, COL_CYAN, 3, 1))
	t.set_stylebox("pressed", "OptionButton", make_btn_style(COL_GUNMETAL_LIGHT, COL_AMBER, 3, 1))
	t.set_color("font_color", "OptionButton", COL_TEXT)

	# ProgressBar
	var pb_bg := StyleBoxFlat.new()
	pb_bg.bg_color = Color(0.05, 0.08, 0.11, 0.85)
	pb_bg.set_corner_radius_all(2)
	var pb_fg := StyleBoxFlat.new()
	pb_fg.bg_color = COL_EMERALD
	pb_fg.set_corner_radius_all(2)
	t.set_stylebox("background", "ProgressBar", pb_bg)
	t.set_stylebox("fill", "ProgressBar", pb_fg)

	return t
