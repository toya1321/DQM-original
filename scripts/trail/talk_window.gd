extends Control
# Message window: text appears letter by letter; tap to continue.

signal closed
signal blip

var _pages: Array = []
var _index := 0
var _shown := 0.0
var _voice_wait := 0.0
var _name := Label.new()
var _text := Label.new()
var _more := Label.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var panel := _panel(Rect2(0.08, 0.66, 0.84, 0.30))
	var plate := _panel(Rect2(0.10, 0.575, 0.24, 0.085))
	_text.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_text.add_theme_font_size_override("font_size", 24)
	panel.add_child(_text)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.add_theme_font_size_override("font_size", 19)
	plate.add_child(_name)
	_more.text = "▼"
	_more.size_flags_horizontal = Control.SIZE_SHRINK_END
	_more.size_flags_vertical = Control.SIZE_SHRINK_END
	panel.add_child(_more)
	hide()


func _panel(area: Rect2) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.05, 0.16, 0.90)
	style.border_color = Color("#f2ead8")
	style.set_border_width_all(3)
	style.set_corner_radius_all(10)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", style)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.anchor_left = area.position.x
	panel.anchor_top = area.position.y
	panel.anchor_right = area.end.x
	panel.anchor_bottom = area.end.y
	add_child(panel)
	return panel


func open(speaker: String, pages: Array) -> void:
	_pages = pages
	_index = 0
	_name.text = speaker
	_name.get_parent().visible = not speaker.is_empty()
	_start()
	show()


func _start() -> void:
	_text.text = _pages[_index]
	_text.visible_characters = 0
	_shown = 0.0


func _process(delta: float) -> void:
	if not visible:
		return
	_shown += delta * 34.0
	_text.visible_characters = int(_shown)
	_more.visible = _shown >= _text.text.length()
	_voice_wait -= delta
	if _voice_wait <= 0.0 and _shown < _text.text.length():
		_voice_wait = 0.065
		blip.emit()


func advance() -> void:
	if _shown < _text.text.length():
		_shown = _text.text.length()
		return
	_index += 1
	if _index < _pages.size():
		_start()
		return
	hide()
	closed.emit()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		advance()


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.pressed and not event.echo and event.physical_keycode in [KEY_E, KEY_SPACE, KEY_ENTER]:
		get_viewport().set_input_as_handled()
		advance()
