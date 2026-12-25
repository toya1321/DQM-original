extends Control

signal scout_tick(pitch: float)

const TouchList := preload("res://scripts/trail/touch_list.gd")
const ItemCatalog := preload("res://scripts/item_catalog.gd")
const ACTION_HEIGHT := 56
const ACTION_GAP := 5
const Glyph := preload("res://scripts/trail/battle_glyph.gd")
const ScoutDial := preload("res://scripts/trail/scout_dial.gd")
const WindowStyle := preload("res://scripts/window_style.gd")
const SCOUT_RISE_DURATION := 0.74
const SCOUT_TICKS := 6
const INK := WindowStyle.INK
const MUTED := WindowStyle.MUTED
const HP := Color("#7cd6aa")
const MP := Color("#82caff")
const FOE := Color("#ffa98a")
const ACCENT := WindowStyle.ACCENT
var actions: GridContainer
var _dock: VBoxContainer
const COMMAND_PLACEMENT := {
	"recruit": Vector2(118, 0),
	"tactic": Vector2(0, 50),
	"attack": Vector2(118, 50),
	"orders": Vector2(236, 50),
	"fruit": Vector2(118, 100),
}

var _cluster: Control
var _shortcut_row: HBoxContainer
var _quick_row: HBoxContainer
var _sheet: VBoxContainer
var _footer: HBoxContainer
var _preferred: Button
var _cancel: Button
var _enemy: PanelContainer
var _scout_banner: PanelContainer
var _scout_meter: ScoutDial
var _scout_tween: Tween


func build(title: String, turn: int, foes: Array[Dictionary], allies: Array[Dictionary], prompt: String, result: bool, command_root: bool) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var round_tab := _panel(Vector4(14, 7, 14, 7))
	round_tab.name = "Turn"
	add_child(round_tab)
	round_tab.position = Vector2(25, 23)
	var round_text := VBoxContainer.new()
	round_text.add_theme_constant_override("separation", 0)
	round_tab.add_child(round_text)
	round_text.add_child(_label(title, 13, ACCENT))
	round_text.add_child(_label("第 %d ターン" % turn, 20, INK))

	_enemy = _panel(Vector4(12, 8, 12, 8))
	_enemy.name = "EnemyStatus"
	_enemy.custom_minimum_size.x = 221
	_enemy.visible = not result
	add_child(_enemy)
	_enemy.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	_enemy.grow_horizontal = GROW_DIRECTION_BEGIN
	_enemy.offset_right = -25
	_enemy.offset_left = -25
	_enemy.offset_top = 23
	var enemy_stack := VBoxContainer.new()
	enemy_stack.add_theme_constant_override("separation", 4)
	_enemy.add_child(enemy_stack)
	for foe in foes:
		var card := VBoxContainer.new()
		card.add_theme_constant_override("separation", 1)
		enemy_stack.add_child(card)
		var enemy_title := HBoxContainer.new()
		enemy_title.add_theme_constant_override("separation", 7)
		card.add_child(enemy_title)
		enemy_title.add_child(_label("敵", 13, FOE))
		enemy_title.add_child(_label(foe["name"], 17, INK))
		_add_condition(card, foe.get("status", ""))
		if foe["defeated"]:
			card.modulate.a = 0.55

	_dock = VBoxContainer.new()
	_dock.name = "CommandDock"
	_dock.mouse_filter = MOUSE_FILTER_IGNORE
	_dock.add_theme_constant_override("separation", 6)
	add_child(_dock)
	_dock.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	_dock.grow_vertical = GROW_DIRECTION_BEGIN
	_dock.offset_left = 25
	_dock.offset_right = -25
	_dock.offset_top = -23
	_dock.offset_bottom = -23
	var command_row := HBoxContainer.new()
	command_row.mouse_filter = MOUSE_FILTER_IGNORE
	command_row.add_theme_constant_override("separation", 12)
	_dock.add_child(command_row)
	var party_stack := VBoxContainer.new()
	party_stack.mouse_filter = MOUSE_FILTER_IGNORE
	party_stack.size_flags_horizontal = SIZE_EXPAND_FILL
	party_stack.size_flags_vertical = SIZE_SHRINK_END
	party_stack.add_theme_constant_override("separation", 6)
	command_row.add_child(party_stack)

	var status_row := HBoxContainer.new()
	status_row.name = "PartyStatus"
	status_row.mouse_filter = MOUSE_FILTER_IGNORE
	status_row.add_theme_constant_override("separation", 6)
	party_stack.add_child(status_row)
	for member in allies:
		status_row.add_child(_ally_card(member, allies.size() > 1, true))

	if command_root:
		_cluster = Control.new()
		_cluster.name = "BattleCommands"
		_cluster.mouse_filter = MOUSE_FILTER_IGNORE
		_cluster.custom_minimum_size = Vector2(350, 145)
		var command_strip := HBoxContainer.new()
		command_strip.mouse_filter = MOUSE_FILTER_IGNORE
		_dock.add_child(command_strip)
		_dock.move_child(command_strip, 0)
		command_strip.add_child(_cluster)
		command_strip.add_spacer(false).mouse_filter = MOUSE_FILTER_IGNORE
		_quick_row = HBoxContainer.new()
		_quick_row.size_flags_vertical = SIZE_SHRINK_END
		_quick_row.add_theme_constant_override("separation", 6)
		command_strip.add_child(_quick_row)
		_shortcut_row = HBoxContainer.new()
		_shortcut_row.alignment = BoxContainer.ALIGNMENT_END
		_shortcut_row.add_theme_constant_override("separation", 6)
		_dock.add_child(_shortcut_row)
		return

	var command_window := _panel(Vector4(10, 8, 10, 8))
	command_window.name = "CommandWindow"
	command_window.size_flags_horizontal = SIZE_SHRINK_BEGIN
	command_window.custom_minimum_size.x = 570
	_dock.add_child(command_window)
	_sheet = VBoxContainer.new()
	_sheet.add_theme_constant_override("separation", 6)
	command_window.add_child(_sheet)
	_sheet.add_child(_label(prompt, 17, ACCENT))
	var scroll := TouchList.new()
	scroll.name = "CommandScroll"
	_sheet.add_child(scroll)
	actions = GridContainer.new()
	actions.columns = 2
	actions.name = "Actions"
	actions.size_flags_horizontal = SIZE_EXPAND_FILL
	actions.add_theme_constant_override("h_separation", 8)
	actions.add_theme_constant_override("v_separation", ACTION_GAP)
	scroll.add_child(actions)


func list_panel(columns: int) -> void:
	actions.columns = columns


func list_offset() -> int:
	return (actions.get_parent() as ScrollContainer).scroll_vertical


func set_list_offset(offset: int) -> void:
	actions.get_parent().set_deferred("scroll_vertical", offset)


func item_readout(texture: Texture2D, description: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	_sheet.add_child(row)
	_sheet.move_child(row, 1)
	row.add_child(ItemCatalog.icon_view(texture, 42))
	var label := _label(description, 16, INK)
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)


func readout(value: String) -> void:
	var text := _label(value, 15, INK)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sheet.add_child(text)


func footer(title: String, effect: Callable, primary := false, enabled := true) -> void:
	var button := _plain_button(title, effect, primary, enabled)
	button.size_flags_horizontal = SIZE_SHRINK_END
	if not is_instance_valid(_footer):
		_footer = HBoxContainer.new()
		_footer.alignment = BoxContainer.ALIGNMENT_END
		_footer.add_theme_constant_override("separation", 8)
		_sheet.add_child(_footer)
	_footer.add_child(button)
	if title == "戻る":
		_cancel = button


func shortcut(title: String, effect: Callable, enabled := true) -> void:
	_shortcut_row.add_child(_plain_button(title, effect, false, enabled))


func quick_toggle(title: String, effect: Callable) -> void:
	_quick_row.add_child(_plain_button(title, effect, false, true))


func _plain_button(title: String, effect: Callable, primary: bool, enabled: bool) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size = Vector2(100, 43)
	button.add_theme_font_size_override("font_size", 16)
	button.disabled = not enabled
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	WindowStyle.apply_button(button, Vector4(12, 4, 12, 4), primary)
	button.pressed.connect(effect)
	return button


func focus_commands() -> void:
	var list: Control = _cluster if is_instance_valid(_cluster) else actions
	if list == actions:
		var scroll := actions.get_parent() as ScrollContainer
		if scroll.custom_minimum_size.y <= 0 and actions.get_child_count() > 0:
			var rows := ceili(float(actions.get_child_count()) / actions.columns)
			scroll.custom_minimum_size.y = minf(216, rows * (ACTION_HEIGHT + ACTION_GAP) - ACTION_GAP)
		scroll.visible = actions.get_child_count() > 0
	if is_instance_valid(_preferred) and not _preferred.disabled:
		_preferred.grab_focus()
		if list == actions:
			(actions.get_parent() as ScrollContainer).ensure_control_visible.call_deferred(_preferred)
		return
	for child in list.get_children():
		if child is Button and not child.disabled:
			child.grab_focus()
			return
	if is_instance_valid(_cancel):
		_cancel.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(_cancel) and _cancel.is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_cancel.pressed.emit()


func command(title: String, description: String, icon: String, effect: Callable, primary := false, enabled := true, art: Texture2D = null) -> void:
	if is_instance_valid(_cluster):
		var root_button := _plain_button(title, effect, primary, enabled)
		root_button.custom_minimum_size.x = 112
		root_button.tooltip_text = description
		root_button.position = COMMAND_PLACEMENT[icon]
		root_button.size = Vector2(112, 43)
		_cluster.add_child(root_button)
		if primary:
			_preferred = root_button
		return
	var button := Button.new()
	button.text = title
	button.disabled = not enabled
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.size_flags_horizontal = SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(86, ACTION_HEIGHT)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.add_theme_font_size_override("font_size", 18)
	var text_inset := 58 if art != null else 37
	WindowStyle.apply_button(button, Vector4(text_inset, 3, 8, 21), primary)

	if art != null:
		var item_icon := ItemCatalog.icon_view(art, 46)
		button.add_child(item_icon)
		item_icon.position = Vector2(7, 5)
	else:
		var symbol := Glyph.new()
		symbol.kind = "cursor" if primary and enabled else icon
		symbol.tone = ACCENT if enabled and primary else MUTED
		button.add_child(symbol)

	if not description.is_empty():
		var subtitle_ink := MUTED if enabled else WindowStyle.DISABLED
		var subtitle := _label(description, 14, subtitle_ink)
		subtitle.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.add_child(subtitle)
		subtitle.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
		subtitle.offset_left = text_inset
		subtitle.offset_right = -8
		subtitle.offset_top = -24
		subtitle.offset_bottom = -4
	button.tooltip_text = description
	button.pressed.connect(effect)
	actions.add_child(button)
	if primary and enabled and not is_instance_valid(_preferred):
		_preferred = button


func show_action() -> void:
	_enemy.hide()
	_dock.hide()


func begin_scout(initial: float) -> void:
	show_action()
	get_node("Turn").hide()
	_scout_banner = _panel(Vector4(14, 8, 14, 8))
	add_child(_scout_banner)
	_scout_banner.set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
	_scout_banner.offset_left = -113
	_scout_banner.offset_right = 113
	_scout_banner.offset_top = 23
	var title := _label("スカウトアタック", 20, INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_scout_banner.add_child(title)

	_scout_meter = ScoutDial.new()
	_scout_meter.name = "ScoutMeter"
	_scout_meter.value = initial
	_scout_meter.visible = initial > 0.0
	add_child(_scout_meter)
	_scout_meter.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	_scout_meter.offset_left = -25 - ScoutDial.DIAL_SIZE.x
	_scout_meter.offset_right = -25
	_scout_meter.offset_top = 23
	_scout_meter.offset_bottom = 23 + ScoutDial.DIAL_SIZE.y


func show_scout_hit(chance: float) -> void:
	if not is_instance_valid(_scout_meter):
		return
	_scout_meter.show()
	if _scout_tween:
		_scout_tween.kill()
	if is_equal_approx(_scout_meter.value, chance):
		return
	_scout_tween = create_tween().set_parallel()
	_scout_tween.tween_property(_scout_meter, "value", chance, SCOUT_RISE_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for index in SCOUT_TICKS:
		var progress := float(index) / (SCOUT_TICKS - 1)
		var pitch := lerpf(0.93, 1.14, progress)
		_scout_tween.tween_callback(scout_tick.emit.bind(pitch)).set_delay(lerpf(0.09, SCOUT_RISE_DURATION - 0.07, progress))


func begin_scout_judgment() -> void:
	_scout_banner.hide()


func end_scout() -> void:
	_scout_meter.hide()
	get_node("Turn").show()


func _ally_card(member: Dictionary, compact: bool, directional: bool) -> PanelContainer:
	var card := _panel(Vector4(8, 5, 10, 5), member["selected"])
	card.name = "AllyStatus"
	card.custom_minimum_size.x = 175 if compact and directional else (207 if compact else 229)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	card.add_child(row)
	var art := TextureRect.new()
	art.texture = member["portrait"]
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.custom_minimum_size = Vector2(37, 38) if compact else Vector2(53, 50)
	art.mouse_filter = MOUSE_FILTER_IGNORE
	if member["hp"] <= 0:
		art.modulate = Color("#8e95a3")
	row.add_child(art)
	var stats := VBoxContainer.new()
	stats.size_flags_horizontal = SIZE_EXPAND_FILL
	stats.add_theme_constant_override("separation", 1)
	row.add_child(stats)
	var nameplate := HBoxContainer.new()
	nameplate.add_theme_constant_override("separation", 6)
	stats.add_child(nameplate)
	var monster := _label(member["name"], 16, INK)
	monster.size_flags_horizontal = SIZE_EXPAND_FILL
	monster.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nameplate.add_child(monster)
	nameplate.add_child(_label("Lv.%d" % member["level"], 12, MUTED))
	if member["hp"] <= 0:
		stats.add_child(_label("戦闘不能", 13, FOE))
	else:
		stats.add_child(_meter("HP", member["hp"], member["max_hp"], HP))
		stats.add_child(_meter("MP", member["mp"], member["max_mp"], MP))
		_add_condition(stats, member.get("status", ""))
	return card


func _add_condition(parent: VBoxContainer, status: String) -> void:
	if status.is_empty():
		return
	var text := _label(status, 12, Color("#edc0ff"))
	text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	text.tooltip_text = status
	parent.add_child(text)


func _meter(title: String, value: int, maximum: int, tint: Color) -> HBoxContainer:
	var meter := HBoxContainer.new()
	meter.add_theme_constant_override("separation", 6)
	var label := _label(title, 12, tint)
	label.custom_minimum_size.x = 21
	meter.add_child(label)
	var bar := ProgressBar.new()
	bar.max_value = maxi(1, maximum)
	bar.value = value
	bar.show_percentage = false
	bar.mouse_filter = MOUSE_FILTER_IGNORE
	bar.size_flags_horizontal = SIZE_EXPAND_FILL
	bar.size_flags_vertical = SIZE_SHRINK_CENTER
	bar.custom_minimum_size.y = 6
	bar.add_theme_stylebox_override("background", WindowStyle.frame(Vector4.ZERO, WindowStyle.TRACK, Color.TRANSPARENT, 0))
	bar.add_theme_stylebox_override("fill", WindowStyle.frame(Vector4.ZERO, tint, Color.TRANSPARENT, 0))
	meter.add_child(bar)
	var counter := _label("%d/%d" % [value, maximum], 12, INK)
	counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	counter.custom_minimum_size.x = 47
	meter.add_child(counter)
	return meter


func _label(text: String, size: int, tint: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", tint)
	if size >= 16:
		label.add_theme_font_override("font", WindowStyle.BOLD_FONT)
	if tint != WindowStyle.DISABLED:
		label.add_theme_color_override("font_outline_color", WindowStyle.OUTLINE)
		label.add_theme_constant_override("outline_size", 2)
	return label


func _panel(margins: Vector4, selected := false) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", WindowStyle.plate(margins, selected))
	return panel
