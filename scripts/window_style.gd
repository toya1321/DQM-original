extends RefCounted

const PAPER := preload("res://assets/ui/library_paper.webp")
const PAPER_FRAME := preload("res://assets/ui/chrome/paper_frame.png")
const PANEL := preload("res://assets/ui/chrome/panel.png")
const DIAL := preload("res://assets/ui/chrome/dial.png")
const DIAL_ACTIVE := preload("res://assets/ui/chrome/dial_active.png")
const BUTTON := preload("res://assets/ui/chrome/button.png")
const BUTTON_HOVER := preload("res://assets/ui/chrome/button_hover.png")
const BUTTON_PRESSED := preload("res://assets/ui/chrome/button_pressed.png")
const BUTTON_DISABLED := preload("res://assets/ui/chrome/button_disabled.png")
const BUTTON_SELECTED := preload("res://assets/ui/chrome/button_selected.png")
const FOCUS := preload("res://assets/ui/chrome/focus.png")
const SLIDER_KNOB := preload("res://assets/ui/chrome/slider_knob.png")

const BODY_FONT := preload("res://assets/ui/fonts/MPLUS1p-Medium.ttf")
const BOLD_FONT := preload("res://assets/ui/fonts/MPLUS1p-Bold.ttf")
const INK := Color("#fffaf2")
const MUTED := Color("#f7e5cb")
const ACCENT := Color("#ffe6ae")
const DISABLED := Color("#24180f")
const PAGE_INK := Color("#2a190f")
const PAGE_MUTED := Color("#503724")
const PAGE_ACCENT := Color("#633b20")
const TRACK := Color("#332319")
const OUTLINE := Color("#25160ee0")


static func frame(padding: Vector4, fill: Color, edge := Color.TRANSPARENT, border := 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(border)
	style.set_corner_radius_all(5)
	_set_padding(style, padding)
	return style


static func plate(padding: Vector4, selected := false) -> StyleBoxTexture:
	var style := _texture(BUTTON_SELECTED if selected else PANEL, padding, 16)
	style.modulate_color = Color("#f3e9dd") if selected else Color("#e8e0da")
	return style


static func paper(padding: Vector4, framed := true) -> StyleBoxTexture:
	var style := _texture(PAPER_FRAME if framed else PAPER, padding, 16 if framed else 0)
	if framed:
		style.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	return style


static func button_style(texture: Texture2D, padding: Vector4) -> StyleBoxTexture:
	var style := _texture(texture, padding, 10)
	if texture == BUTTON_SELECTED:
		style.modulate_color = Color("#f6ebde")
		style.texture_margin_left = 16
		style.texture_margin_right = 16
	return style


static func apply_button(button: Button, padding: Vector4, primary := false) -> void:
	button.add_theme_font_override("font", BOLD_FONT)
	button.add_theme_color_override("font_outline_color", OUTLINE)
	button.add_theme_constant_override("outline_size", 0 if button.disabled else 2)
	button.add_theme_color_override("font_focus_color", ACCENT if primary else INK)
	button.add_theme_color_override("font_color", ACCENT if primary else INK)
	button.add_theme_color_override("font_hover_color", INK)
	button.add_theme_color_override("font_pressed_color", ACCENT)
	button.add_theme_color_override("font_disabled_color", DISABLED)
	button.add_theme_stylebox_override("normal", button_style(BUTTON_SELECTED if primary else BUTTON, padding))
	button.add_theme_stylebox_override("hover", button_style(BUTTON_HOVER, padding))
	button.add_theme_stylebox_override("pressed", button_style(BUTTON_PRESSED, padding))
	button.add_theme_stylebox_override("disabled", button_style(BUTTON_DISABLED, padding))
	button.add_theme_stylebox_override("focus", button_style(FOCUS, Vector4.ZERO))


static func menu_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font = BODY_FONT
	theme.default_font_size = 16
	theme.set_stylebox("panel", "TooltipPanel", plate(Vector4(8, 4, 8, 4)))
	theme.set_color("font_color", "TooltipLabel", INK)
	theme.set_stylebox("hover", "PopupMenu", button_style(BUTTON_HOVER, Vector4(5, 0, 5, 0)))
	theme.set_color("font_color", "PopupMenu", INK)
	theme.set_color("font_hover_color", "PopupMenu", INK)
	theme.set_color("font_disabled_color", "PopupMenu", MUTED)
	theme.set_stylebox("separator", "HSeparator", frame(Vector4.ZERO, Color("#ad8962")))
	var track := frame(Vector4(3, 3, 3, 3), Color("#9f7c594d"))
	for control_type in ["VScrollBar", "HScrollBar"]:
		theme.set_stylebox("scroll", control_type, track)
		theme.set_stylebox("grabber", control_type, frame(Vector4(3, 3, 3, 3), Color("#97653f")))
		theme.set_stylebox("grabber_highlight", control_type, frame(Vector4(3, 3, 3, 3), Color("#b07d4b")))
		theme.set_stylebox("grabber_pressed", control_type, frame(Vector4(3, 3, 3, 3), Color("#704628")))
	for control_type in ["VSlider", "HSlider"]:
		theme.set_stylebox("slider", control_type, track)
		theme.set_stylebox("grabber_area", control_type, track)
		theme.set_stylebox("grabber_area_highlight", control_type, track)
		for state in ["grabber", "grabber_highlight", "grabber_disabled"]:
			theme.set_icon(state, control_type, SLIDER_KNOB)
	return theme


static func _texture(texture: Texture2D, padding: Vector4, margin: float) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = texture
	style.set_texture_margin_all(margin)
	if margin > 0 and texture != FOCUS:
		style.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	_set_padding(style, padding)
	return style


static func _set_padding(style: StyleBox, padding: Vector4) -> void:
	style.content_margin_left = padding.x
	style.content_margin_top = padding.y
	style.content_margin_right = padding.z
	style.content_margin_bottom = padding.w
