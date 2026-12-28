extends VBoxContainer
## A touch-first flow for choosing parents, offspring and inherited skills.

const TouchList := preload("res://scripts/trail/touch_list.gd")
const Style := preload("res://scripts/window_style.gd")
const INK := Color("#f5eddb")
const MUTED := Color("#bdc9bd")
const GOLD := Color("#dfc28a")
const EDGE := Color("#6d8275")
const STAGES := ["親1", "親2", "子の種族", "スキル", "確認"]

var _roster: Array[Dictionary]
var _children: Callable
var _skills: Callable
var _commit: Callable
var _exit: Callable
var _level_required: int
var _stage := 0
var _first := ""
var _second := ""
var _child: Dictionary = {}
var _study: Dictionary = {}
var _selected: Array[String] = []
var _notice := ""


static func backdrop() -> StyleBoxFlat:
	return Style.frame(Vector4(19, 15, 19, 15), Color("#1b2525"), Color("#849287"), 2)


func configure(roster: Array[Dictionary], children: Callable, skills: Callable, commit: Callable, leave: Callable, minimum: int) -> void:
	_roster = roster
	_children = children
	_skills = skills
	_commit = commit
	_exit = leave
	_level_required = minimum
	add_theme_constant_override("separation", 11)
	_render()


func _render() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()

	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 9)
	add_child(bar)
	var title := _label("配合の祠", 29, GOLD)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	bar.add_child(title)
	if _stage < STAGES.size():
		for i in STAGES.size():
			var marker := _label(STAGES[i], 17, GOLD if i == _stage else MUTED)
			marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			marker.custom_minimum_size.x = 76 if i == 2 else 63
			bar.add_child(marker)

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	body.size_flags_vertical = SIZE_EXPAND_FILL
	add_child(body)
	var work := _column(body, 1.41)
	var preview := _column(body, 1.0)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 11)
	add_child(buttons)

	match _stage:
		0, 1:
			work.add_child(_label("1体目を選ぶ" if _stage == 0 else "2体目を選ぶ", 24, INK))
			var list := _list(work)
			for member: Dictionary in _roster:
				var same: bool = member["id"] == _first and _stage == 1
				var blocked: bool = same or not member["ready"]
				var detail := "Lv.%d　%s" % [member["level"], member["slot"]]
				if same:
					detail += "　選択済み"
				elif not member["ready"]:
					detail += "　Lv.%dから" % _level_required
				_list_entry(list, member, detail, _pick_parent.bind(member["id"]), blocked)
			_show_parents(preview)
			var eligible := _roster.filter(func(member: Dictionary) -> bool: return member["ready"]).size()
			if eligible < 2:
				preview.add_child(_label("配合にはLv.%d以上の仲間が2体必要です。" % _level_required, 17, MUTED))
			else:
				preview.add_child(_label("同じ種族でも、別の個体なら選べます。", 16, MUTED))
		2:
			work.add_child(_label("生まれる種族を選ぶ", 24, INK))
			var list := _list(work)
			for entry: Dictionary in _children.call(_first, _second):
				_list_entry(list, entry, "Lv.1で誕生", _pick_child.bind(entry))
			_show_parents(preview)
		3:
			work.add_child(_label("引き継ぐスキル　%d / 3" % _selected.size(), 24, INK))
			var list := _list(work)
			for skill: Dictionary in _skills.call(_first, _second, _child["id"]):
				var chosen: bool = skill["id"] in _selected
				var prefix := "✓ " if chosen else "　"
				var action := _button(prefix + skill["name"] + "　%d SP" % skill["points"], _pick_skill.bind(skill), chosen)
				action.alignment = HORIZONTAL_ALIGNMENT_LEFT
				list.add_child(action)
			_member(preview, _child, "誕生する仲間")
			if not _study.is_empty():
				preview.add_child(_label(_study["name"], 19, GOLD))
				var details := _list(preview)
				for description: String in _study["detail"]:
					details.add_child(_label(description, 15, MUTED))
			else:
				preview.add_child(_label("選んだスキルの内容がここに表示されます。", 16, MUTED))
			_append_action(buttons, "確認へ", _review, _selected.is_empty())
		4:
			work.add_child(_label("この組み合わせで配合する？", 24, INK))
			_show_parents(work)
			work.add_child(_label("確定すると、選んだ親2体は仲間からいなくなります。", 17, Color("#ffc49e")))
			_member(preview, _child, "誕生する仲間")
			for skill: Dictionary in _skills.call(_first, _second, _child["id"]):
				if skill["id"] in _selected:
					preview.add_child(_label("%s　%d SP" % [skill["name"], skill["points"]], 17, MUTED))
			_append_action(buttons, "配合を確定", _perform, false)
		_:
			work.add_child(_label("%sが仲間になった！" % _child["name"], 28, GOLD))
			_member(work, _child, "Lv.1")
			preview.add_child(_label("配合結果を保存しました。", 19, MUTED))
			_append_action(buttons, "探索に戻る", _exit, false)

	if _stage < 5:
		var back := _button("やめる" if _stage == 0 else "戻る", _back)
		buttons.add_child(back)
		buttons.move_child(back, 0)
	if not _notice.is_empty():
		var message := _label(_notice, 16, Color("#ffc49e"))
		message.size_flags_horizontal = SIZE_EXPAND_FILL
		message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		buttons.add_child(message)


func _pick_parent(id: String) -> void:
	if _stage == 0:
		_first = id
	else:
		_second = id
	_stage += 1
	_render()


func _pick_child(entry: Dictionary) -> void:
	if _child.get("id") != entry["id"]:
		_selected.clear()
		_study.clear()
	_child = entry
	_stage = 3
	_render()


func _pick_skill(entry: Dictionary) -> void:
	_study = entry
	_notice = ""
	var tree: String = entry["id"]
	if tree in _selected:
		_selected.erase(tree)
	elif _selected.size() < 3:
		_selected.append(tree)
	else:
		_notice = "受け継げるスキルは3つまでです。"
	_render()


func _review() -> void:
	_stage = 4
	_notice = ""
	_render()


func _perform() -> void:
	_notice = _commit.call(_first, _second, _child["id"], _selected)
	if _notice.is_empty():
		_stage = 5
	_render()


func _back() -> void:
	if _stage == 0 or _stage == 5:
		_exit.call()
		return
	if _stage == 2:
		_second = ""
	if _stage == 1:
		_first = ""
		_second = ""
		_child = {}
		_study = {}
		_selected.clear()
	_stage -= 1
	_notice = ""
	_render()


func _show_parents(into: VBoxContainer) -> void:
	_member(into, _find(_first), "親1")
	_member(into, _find(_second), "親2")


func _find(id: String) -> Dictionary:
	for entry in _roster:
		if entry["id"] == id:
			return entry
	return {}


func _member(into: VBoxContainer, entry: Dictionary, caption: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 11)
	into.add_child(row)
	if not entry.is_empty():
		row.add_child(_portrait(entry["texture"], 60))
	var labels := VBoxContainer.new()
	labels.alignment = BoxContainer.ALIGNMENT_CENTER
	labels.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(labels)
	labels.add_child(_label(caption, 14, GOLD))
	labels.add_child(_label(entry.get("name", "未選択"), 21, INK))
	if entry.has("level"):
		labels.add_child(_label("Lv.%d　%s" % [entry["level"], entry["species"]], 14, MUTED))


func _column(body: HBoxContainer, weight: float) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = weight
	panel.add_theme_stylebox_override("panel", Style.frame(Vector4(15, 12, 15, 12), Color("#253332"), EDGE, 1))
	body.add_child(panel)
	var contents := VBoxContainer.new()
	contents.add_theme_constant_override("separation", 9)
	panel.add_child(contents)
	return contents


func _list(parent: VBoxContainer) -> VBoxContainer:
	var scroll := TouchList.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	parent.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 6)
	scroll.add_child(rows)
	return rows


func _list_entry(list: VBoxContainer, entry: Dictionary, info: String, action: Callable, blocked := false) -> void:
	var option := _button("", action)
	option.disabled = blocked
	option.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	list.add_child(option)
	var inset := MarginContainer.new()
	inset.mouse_filter = MOUSE_FILTER_IGNORE
	inset.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	inset.add_theme_constant_override("margin_left", 11)
	inset.add_theme_constant_override("margin_right", 7)
	option.add_child(inset)
	var row := HBoxContainer.new()
	row.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	inset.add_child(row)
	row.add_child(_portrait(entry["texture"], 42))
	var label := _label(entry["name"], 20, MUTED if blocked else INK)
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(label)
	row.add_child(_label(info, 15, MUTED))


func _portrait(texture: Texture2D, length: float) -> TextureRect:
	var portrait := TextureRect.new()
	portrait.mouse_filter = MOUSE_FILTER_IGNORE
	portrait.texture = texture
	portrait.custom_minimum_size = Vector2.ONE * length
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return portrait


func _append_action(row: HBoxContainer, title: String, action: Callable, blocked: bool) -> void:
	var button := _button(title, action, true)
	button.disabled = blocked
	row.add_child(button)


func _button(title: String, action: Callable, primary := false) -> Button:
	var control := Button.new()
	control.text = title
	control.custom_minimum_size = Vector2(112, 49)
	control.add_theme_font_size_override("font_size", 19)
	control.add_theme_stylebox_override("normal", Style.frame(Vector4(13, 7, 13, 7),
		Color("#5b4933") if primary else Color("#324442"), GOLD if primary else EDGE, 1))
	control.add_theme_stylebox_override("hover", Style.frame(Vector4(13, 7, 13, 7), Color("#445950"), GOLD, 1))
	control.add_theme_stylebox_override("pressed", Style.frame(Vector4(13, 7, 13, 7), Color("#554a39"), GOLD, 1))
	control.add_theme_stylebox_override("disabled", Style.frame(Vector4(13, 7, 13, 7), Color("#28312f")))
	control.add_theme_stylebox_override("focus", Style.frame(Vector4.ZERO, Color.TRANSPARENT, GOLD, 2))
	control.add_theme_color_override("font_color", INK)
	control.add_theme_color_override("font_disabled_color", MUTED.darkened(0.25))
	control.pressed.connect(action)
	return control


func _label(content: String, points: int, tone: Color) -> Label:
	var display := Label.new()
	display.mouse_filter = MOUSE_FILTER_IGNORE
	display.text = content
	display.add_theme_font_size_override("font_size", points)
	display.add_theme_color_override("font_color", tone)
	display.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return display


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()
