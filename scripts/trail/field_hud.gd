extends Control

signal menu_toggled(open: bool)

const WindowStyle := preload("res://scripts/window_style.gd")
const Minimap := preload("res://scripts/trail/minimap.gd")
const Glyph := preload("res://scripts/trail/battle_glyph.gd")
const FieldMap := preload("res://scripts/trail/field_map.gd")

var _area: Label
var _time: Label
var _chart: Button
var _menu_button: Button
var _menu_panel: PanelContainer
var _notice: PanelContainer
var _notice_text: Label
var _notice_timer: Timer


func build(field: Node3D, chart_action: Callable, entries: Array[Dictionary]) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var plate := PanelContainer.new()
	plate.mouse_filter = MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel", WindowStyle.plate(Vector4(14, 7, 14, 9)))
	add_child(plate)
	plate.position = Vector2(26, 23)
	var location := VBoxContainer.new()
	location.add_theme_constant_override("separation", -1)
	plate.add_child(location)
	_time = _label("", 14, WindowStyle.ACCENT)
	_area = _label("", 23, WindowStyle.INK)
	location.add_child(_time)
	location.add_child(_area)

	var sidebar := VBoxContainer.new()
	sidebar.mouse_filter = MOUSE_FILTER_IGNORE
	sidebar.add_theme_constant_override("separation", 8)
	add_child(sidebar)
	sidebar.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	sidebar.grow_horizontal = GROW_DIRECTION_BEGIN
	sidebar.offset_left = -26
	sidebar.offset_right = -26
	sidebar.offset_top = 23

	_chart = _button("地図", "", chart_action)
	_chart.text = ""
	_chart.tooltip_text = "探索地図を開く"
	_chart.add_theme_stylebox_override("normal", WindowStyle.plate(Vector4.ZERO))
	var chart_stack := VBoxContainer.new()
	chart_stack.mouse_filter = MOUSE_FILTER_IGNORE
	chart_stack.add_theme_constant_override("separation", 3)
	_chart.add_child(chart_stack)
	chart_stack.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	chart_stack.offset_left = 5
	chart_stack.offset_right = -5
	chart_stack.offset_top = 5
	chart_stack.offset_bottom = -4
	var map := Minimap.new()
	map.field = field
	map.land = FieldMap.terrain_chart(field)
	map.custom_minimum_size = Vector2(150, 94)
	map.size_flags_vertical = SIZE_EXPAND_FILL
	chart_stack.add_child(map)
	var caption := _label("地図を開く", 13, WindowStyle.INK)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chart_stack.add_child(caption)
	_chart.custom_minimum_size = Vector2(160, 126)
	sidebar.add_child(_chart)

	_menu_button = _button("メニュー", "menu", func(): set_menu_open(not _menu_panel.visible))
	_menu_button.custom_minimum_size.y = 47
	sidebar.add_child(_menu_button)

	_menu_panel = PanelContainer.new()
	_menu_panel.name = "FieldMenu"
	_menu_panel.add_theme_stylebox_override("panel", WindowStyle.plate(Vector4(8, 8, 8, 8)))
	add_child(_menu_panel)
	_menu_panel.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	_menu_panel.offset_left = -383
	_menu_panel.offset_right = -198
	_menu_panel.offset_top = 23
	_menu_panel.hide()
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 5)
	_menu_panel.add_child(list)
	for entry in entries:
		var action: Callable = entry["action"]
		list.add_child(_button(entry["title"], entry["icon"], func():
			set_menu_open(false)
			action.call()
		))

	_notice = PanelContainer.new()
	_notice.name = "FieldNotice"
	_notice.mouse_filter = MOUSE_FILTER_IGNORE
	_notice.add_theme_stylebox_override("panel", WindowStyle.plate(Vector4(16, 8, 16, 8)))
	add_child(_notice)
	_notice.set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
	_notice.offset_left = -258
	_notice.offset_right = 258
	_notice.offset_top = 23
	_notice_text = _label("", 16, WindowStyle.INK)
	_notice_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notice_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.add_child(_notice_text)
	_notice_timer = Timer.new()
	_notice_timer.one_shot = true
	_notice_timer.wait_time = 3.4
	_notice_timer.timeout.connect(_notice.hide)
	add_child(_notice_timer)
	_notice.hide()


func show_notice(message: String) -> void:
	_notice_text.text = message
	_notice.visible = not message.is_empty()
	if _notice.visible:
		_notice_timer.start()
	else:
		_notice_timer.stop()


func set_menu_open(open: bool) -> void:
	if _menu_panel.visible == open:
		return
	_menu_panel.visible = open
	_menu_button.text = "閉じる" if open else "メニュー"
	WindowStyle.apply_button(_menu_button, Vector4(35, 4, 10, 4), open)
	menu_toggled.emit(open)


func refresh(region: String, clock: String) -> void:
	_area.text = region
	_time.text = clock


func blocks_pointer(point: Vector2) -> bool:
	if not is_visible_in_tree():
		return false
	return _over(_chart, point) or _over(_menu_button, point) or _over(_menu_panel, point)


func _over(control: Control, point: Vector2) -> bool:
	var local := control.get_global_transform_with_canvas().affine_inverse() * point
	return control.visible and Rect2(Vector2.ZERO, control.size).has_point(local)


func _button(title: String, icon: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size.y = 44
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override("font_size", 16)
	WindowStyle.apply_button(button, Vector4(35, 4, 10, 4))
	button.pressed.connect(action)
	if not icon.is_empty():
		var symbol := Glyph.new()
		symbol.kind = icon
		symbol.tone = WindowStyle.ACCENT
		button.add_child(symbol)
	return button


func _label(title: String, font_size: int, ink: Color) -> Label:
	var label := Label.new()
	label.text = title
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", ink)
	if ink == WindowStyle.INK or ink == WindowStyle.ACCENT or ink == WindowStyle.MUTED:
		label.add_theme_color_override("font_outline_color", WindowStyle.OUTLINE)
		label.add_theme_constant_override("outline_size", 2)
		if font_size >= 16:
			label.add_theme_font_override("font", WindowStyle.BOLD_FONT)
	return label
