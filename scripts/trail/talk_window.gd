extends Control
# Message window: text appears letter by letter; tap to continue.

const WindowStyle := preload("res://scripts/window_style.gd")
const COMMAND_BG := Color("#100f10")

signal closed
signal blip

var _pages: Array = []
var _index := 0
var _shown := 0.0
var _voice_wait := 0.0
var _name := Label.new()
var _text := Label.new()
var _more := Label.new()
var _message: PanelContainer
var _plate: PanelContainer
var _choice_panel: PanelContainer
var _choices := VBoxContainer.new()
var _actions: Array[Callable] = []
var _choice_index := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_message = _panel(Rect2(0.08, 0.66, 0.84, 0.30))
	_plate = _panel(Rect2(0.10, 0.575, 0.24, 0.085))
	_choice_panel = _panel(Rect2(0.61, 0.315, 0.91 - 0.61, 0.334))
	_choice_panel.add_child(_choices)
	_choices.add_theme_constant_override("separation", 4)
	_choice_panel.hide()
	_text.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_text.add_theme_font_size_override("font_size", 24)
	_message.add_child(_text)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.add_theme_font_size_override("font_size", 19)
	_plate.add_child(_name)
	_more.text = "▼"
	_more.size_flags_horizontal = Control.SIZE_SHRINK_END
	_more.size_flags_vertical = Control.SIZE_SHRINK_END
	_message.add_child(_more)
	hide()


func _panel(area: Rect2) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := WindowStyle.frame(Vector4(20, 10, 20, 10), Color(0.03, 0.05, 0.16, 0.90), Color("#f2ead8"), 3)
	panel.add_theme_stylebox_override("panel", style)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.anchor_left = area.position.x
	panel.anchor_top = area.position.y
	panel.anchor_right = area.end.x
	panel.anchor_bottom = area.end.y
	add_child(panel)
	return panel


func open(speaker: String, pages: Array) -> void:
	_color_windows(false)
	_pages = pages
	_index = 0
	_name.text = speaker
	_name.get_parent().visible = not speaker.is_empty()
	_start()
	show()


func open_choices(speaker: String, message: String, labels: PackedStringArray, actions: Array[Callable]) -> void:
	_color_windows(true)
	_actions.assign(actions)
	for child in _choices.get_children():
		_choices.remove_child(child)
		child.queue_free()
	_name.text = speaker
	_plate.show()
	_text.text = message
	_text.visible_characters = -1
	_more.hide()
	for index in labels.size():
		var option := Button.new()
		option.name = "InnChoice%d" % index
		option.text = labels[index]
		option.alignment = HORIZONTAL_ALIGNMENT_LEFT
		option.size_flags_vertical = Control.SIZE_EXPAND_FILL
		option.custom_minimum_size.y = 50
		option.add_theme_font_size_override("font_size", 23)
		option.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		for mode: String in ["focus", "hover", "pressed"]:
			option.add_theme_stylebox_override(mode, WindowStyle.frame(Vector4(10, 4, 10, 4), Color("#3d3427"), Color("#b29260"), 1))
		option.focus_entered.connect(_highlight_choice.bind(index))
		option.pressed.connect(_select_choice.bind(index))
		_choices.add_child(option)
	_choice_panel.show()
	show()
	_highlight_choice(0)
	_choices.get_child(0).grab_focus()


func _color_windows(choices: bool) -> void:
	var fill := COMMAND_BG if choices else Color(0.03, 0.05, 0.16, 0.90)
	for panel: PanelContainer in [_message, _plate, _choice_panel]:
		panel.add_theme_stylebox_override("panel", WindowStyle.frame(Vector4(20, 10, 20, 10), fill, Color("#f2ead8"), 3))


func _highlight_choice(index: int) -> void:
	_choice_index = index
	for k in _choices.get_child_count():
		var button := _choices.get_child(k) as Button
		var title := button.text.trim_prefix("▸ ").trim_prefix("　")
		button.text = ("▸ " if k == index else "　") + title


func _select_choice(index: int) -> void:
	if not visible or index < 0 or index >= _actions.size():
		return
	var action := _actions[index]
	_actions.clear()
	_choice_panel.hide()
	hide()
	action.call()


func _start() -> void:
	_text.text = _pages[_index]
	_text.visible_characters = 0
	_shown = 0.0


func _process(delta: float) -> void:
	if not visible or not _actions.is_empty():
		return
	_shown += delta * 34.0
	_text.visible_characters = int(_shown)
	_more.visible = _shown >= _text.text.length()
	_voice_wait -= delta
	if _voice_wait <= 0.0 and _shown < _text.text.length():
		_voice_wait = 0.065
		blip.emit()


func advance() -> void:
	if not _actions.is_empty():
		return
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
	if not visible or not event.pressed or event.echo:
		return
	if not _actions.is_empty():
		if event.physical_keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_select_choice(_actions.size() - 1)
		elif event.physical_keycode == KEY_E:
			get_viewport().set_input_as_handled()
			_select_choice(_choice_index)
		return
	if event.physical_keycode in [KEY_E, KEY_SPACE, KEY_ENTER]:
		get_viewport().set_input_as_handled()
		advance()
