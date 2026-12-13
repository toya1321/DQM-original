extends Control

const Field := preload("res://scripts/field.gd")
const BESTIARY_PAGE_SIZE := 10
const SAVE_PATH := "user://expedition.json"
const INK := Color("#e9f3e5")
const MUTED := Color("#b0c8bb")
const AMBER := Color("#f3be79")

enum Page { FIELD, BATTLE, BESTIARY, FUSION }

var catalog: Dictionary
var monsters: Dictionary
var team: Array[String] = []
var active := ""
var page := Page.FIELD
var bestiary_page := 0
var enemy := ""
var enemy_hp := 0
var ally_hp := 0
var battle_done := false
var battle_note := ""

var stack: Control
var field: Field
var panel: PanelContainer
var bestiary_button: Button
var fusion_button: Button
var save_button: Button
var status_line: Label
var guide_line: Label
var enemy_portrait: TextureRect


func _ready() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	if not parsed is Dictionary:
		push_error("The monster catalog could not be read.")
		return
	catalog = parsed
	monsters = catalog["monsters"]
	active = catalog["starter"]
	team = [active]
	_build_shell()
	_load_save()
	_show_field("道を歩いて、光る輪のまものに近づこう。")


func _build_shell() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color("#0e2022")
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)

	var shell := VBoxContainer.new()
	shell.add_theme_constant_override("separation", 11)
	margin.add_child(shell)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 9)
	shell.add_child(header)
	var title := _label("霧枝の群島", 33, AMBER)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	bestiary_button = _button("図鑑", func(): _toggle_page(Page.BESTIARY))
	fusion_button = _button("配合", func(): _toggle_page(Page.FUSION))
	save_button = _button("保存", _manual_save)
	for button in [bestiary_button, fusion_button, save_button]:
		header.add_child(button)
	status_line = _label("", 16, MUTED)
	shell.add_child(status_line)

	stack = Control.new()
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.add_child(stack)

	field = Field.new()
	for encounter in catalog["encounters"]:
		var cell: Array = encounter["cell"]
		var tile := Vector2i(int(cell[0]), int(cell[1]))
		var species: String = encounter["species"]
		if field.can_stand(tile) and monsters.has(species):
			field.encounters[tile] = species
			field.portraits[species] = _texture_of(species)
	field.encounter_requested.connect(_start_battle)
	stack.add_child(field)
	field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	guide_line = _label("", 16, AMBER)
	guide_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guide_line.custom_minimum_size.y = 46
	shell.add_child(guide_line)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or page != Page.FIELD:
		return
	var direction := Vector2i.ZERO
	match key.physical_keycode:
		KEY_W, KEY_UP:
			direction = Vector2i.UP
		KEY_S, KEY_DOWN:
			direction = Vector2i.DOWN
		KEY_A, KEY_LEFT:
			direction = Vector2i.LEFT
		KEY_D, KEY_RIGHT:
			direction = Vector2i.RIGHT
	if direction != Vector2i.ZERO:
		field.walk(direction)
		get_viewport().set_input_as_handled()


func _refresh_status() -> void:
	status_line.text = "先頭  %s     /     仲間  %d / %d" % [_name_of(active), team.size(), monsters.size()]
	bestiary_button.text = "探索に戻る" if page == Page.BESTIARY else "図鑑"
	fusion_button.text = "探索に戻る" if page == Page.FUSION else "配合"
	bestiary_button.disabled = page == Page.BATTLE
	fusion_button.disabled = page == Page.BATTLE
	save_button.disabled = page == Page.BATTLE


func _show_field(message: String) -> void:
	page = Page.FIELD
	_clear_panel()
	field.show()
	field.captured = team.duplicate()
	field.queue_redraw()
	_refresh_status()
	var movement := "隣のマスをタップ" if OS.has_feature("mobile") else "WASD・矢印キー / 隣のマスをクリック"
	guide_line.text = message + "\n移動  " + movement


func _toggle_page(target: Page) -> void:
	if page == target:
		_show_field("探索へ戻った。")
	elif target == Page.BESTIARY:
		_show_bestiary()
	else:
		_show_fusion()


func _start_battle(id: String) -> void:
	if page != Page.FIELD:
		return
	enemy = id
	enemy_hp = _stat(enemy, "hp")
	ally_hp = _stat(active, "hp")
	battle_done = false
	battle_note = "%sが現れた。" % _name_of(enemy)
	_show_battle()


func _show_battle() -> void:
	var view := _new_panel(Page.BATTLE, "野生のまもの")
	var encounter := HBoxContainer.new()
	encounter.size_flags_vertical = Control.SIZE_EXPAND_FILL
	encounter.add_theme_constant_override("separation", 18)
	view.add_child(encounter)

	var ally_card := _combat_card(active, ally_hp, "仲間", false)
	var foe_card := _combat_card(enemy, enemy_hp, "相手", true)
	encounter.add_child(ally_card)
	encounter.add_child(foe_card)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 10)
	view.add_child(actions)
	if battle_done:
		actions.add_child(_button("探索に戻る", func(): _show_field("探索を続けよう。")))
	else:
		actions.add_child(_button("攻撃", _attack))
		var recruit := _button("仲間にする", _recruit)
		recruit.disabled = enemy_hp * 2 > _stat(enemy, "hp") or enemy in team
		actions.add_child(recruit)
		actions.add_child(_button("退く", func(): _show_field("少し距離を取った。")))
	guide_line.text = battle_note
	if not battle_done and enemy not in team:
		guide_line.text += "  相手のHPが半分以下になると仲間にできる。"


func _combat_card(id: String, hp: int, role: String, is_enemy: bool) -> VBoxContainer:
	var card := VBoxContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_constant_override("separation", 7)

	var role_label := _label(role, 14, MUTED)
	role_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(role_label)
	var art := _portrait(id, Vector2(110, 132) if is_enemy else Vector2(90, 98))
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_child(art)
	if is_enemy:
		enemy_portrait = art
	var name_and_hp := _label("%s   %d / %d" % [_name_of(id), hp, _stat(id, "hp")], 18, INK)
	name_and_hp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(name_and_hp)

	var bar := ProgressBar.new()
	bar.max_value = _stat(id, "hp")
	bar.value = hp
	bar.show_percentage = false
	bar.custom_minimum_size.y = 10
	bar.add_theme_stylebox_override("background", _style(Color("#182d30"), 5))
	var hp_color := Color("#d59a6c") if is_enemy else Color("#73bda4")
	bar.add_theme_stylebox_override("fill", _style(hp_color, 5))
	card.add_child(bar)
	return card


func _attack() -> void:
	if page != Page.BATTLE or battle_done:
		return
	var damage := _stat(active, "attack")
	enemy_hp = maxi(0, enemy_hp - damage)
	battle_note = "%sに %d ダメージ。" % [_name_of(enemy), damage]
	if enemy_hp == 0:
		battle_done = true
		battle_note += " 戦闘に勝利した。"
	else:
		var counter := maxi(1, int(_stat(enemy, "attack") * 0.65))
		ally_hp = maxi(0, ally_hp - counter)
		battle_note += " 反撃で %d ダメージ。" % counter
		if ally_hp == 0:
			battle_done = true
			field.player = Field.START
			battle_note += " 先頭が倒れたので小屋へ引き返した。"
	_show_battle()
	if enemy_portrait != null:
		enemy_portrait.modulate = Color(1, 0.48, 0.38)
		create_tween().tween_property(enemy_portrait, "modulate", Color.WHITE, 0.21)


func _recruit() -> void:
	if page != Page.BATTLE or battle_done or enemy in team or enemy_hp * 2 > _stat(enemy, "hp"):
		return
	team.append(enemy)
	battle_done = true
	battle_note = "%sが仲間になった！ %s" % [_name_of(enemy), _save_feedback()]
	_show_battle()


func _show_bestiary() -> void:
	var view := _new_panel(Page.BESTIARY, "まもの図鑑")
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	view.add_child(scroll)
	var gallery := GridContainer.new()
	gallery.columns = 5
	gallery.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gallery.add_theme_constant_override("h_separation", 9)
	gallery.add_theme_constant_override("v_separation", 9)
	scroll.add_child(gallery)

	var ids := monsters.keys()
	var page_count := maxi(1, ceili(float(ids.size()) / BESTIARY_PAGE_SIZE))
	var first := bestiary_page * BESTIARY_PAGE_SIZE
	for id in ids.slice(first, first + BESTIARY_PAGE_SIZE):
		var card := VBoxContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gallery.add_child(card)
		var owned: bool = id in team
		var art := _portrait(id, Vector2(0, 65))
		if not owned:
			art.modulate = Color(0.15, 0.24, 0.24, 0.75)
		card.add_child(art)
		var caption := _label(_name_of(id) if owned else "？？？", 14, INK if owned else MUTED)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(caption)
		var select_leader := _button("先頭中" if id == active else "先頭にする", _set_active.bind(id))
		select_leader.disabled = not owned or id == active
		card.add_child(select_leader)
	if page_count > 1:
		var pagination := HBoxContainer.new()
		pagination.alignment = BoxContainer.ALIGNMENT_CENTER
		view.add_child(pagination)
		var previous := _button("前へ", _change_bestiary_page.bind(-1))
		previous.disabled = bestiary_page == 0
		var following := _button("次へ", _change_bestiary_page.bind(1))
		following.disabled = bestiary_page + 1 >= page_count
		pagination.add_child(previous)
		pagination.add_child(_label("%d / %d" % [bestiary_page + 1, page_count], 14, MUTED))
		pagination.add_child(following)
	guide_line.text = "仲間を選んで「先頭にする」を押すと、次の戦闘に出る。"


func _change_bestiary_page(step: int) -> void:
	bestiary_page += step
	_show_bestiary()


func _set_active(id: String) -> void:
	if id not in team:
		return
	active = id
	var result := _save_feedback()
	_show_bestiary()
	guide_line.text = "%sが先頭になった。 %s" % [_name_of(id), result]


func _show_fusion(message: String = "親にする2体を仲間にすると配合できる。配合後も親は仲間に残る。") -> void:
	var view := _new_panel(Page.FUSION, "配合の工房")
	for recipe in catalog["recipes"]:
		var parents: Array = recipe["parents"]
		var child: String = recipe["result"]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		view.add_child(row)
		var artwork := _portrait(child, Vector2(57, 62))
		row.add_child(artwork)
		var ready: bool = parents[0] in team and parents[1] in team
		var collected: bool = child in team
		var text := "%s ＋ %s  →  %s" % [_name_of(parents[0]), _name_of(parents[1]), _name_of(child)]
		var formula := _label(text, 17, INK if ready else MUTED)
		formula.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(formula)
		var action := "仲間済み" if collected else ("配合する" if ready else "親が未加入")
		var fuse := _button(action, _fuse.bind(child))
		fuse.disabled = not ready or collected
		row.add_child(fuse)
	guide_line.text = message


func _fuse(child: String) -> void:
	for recipe in catalog["recipes"]:
		var parents: Array = recipe["parents"]
		if recipe["result"] == child and child not in team and parents[0] in team and parents[1] in team:
			team.append(child)
			_show_fusion("%sが仲間になった。 %s" % [_name_of(child), _save_feedback()])
			return


func _new_panel(next_page: Page, title: String) -> VBoxContainer:
	page = next_page
	_clear_panel()
	field.hide()
	panel = PanelContainer.new()
	var frame := _style(Color("#193538"), 18)
	frame.border_color = Color("#3a645d")
	frame.set_border_width_all(1)
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		frame.set_content_margin(side, 15)
	panel.add_theme_stylebox_override("panel", frame)
	stack.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var view := VBoxContainer.new()
	view.add_theme_constant_override("separation", 9)
	panel.add_child(view)
	view.add_child(_label(title, 21, AMBER))
	_refresh_status()
	return view


func _clear_panel() -> void:
	if is_instance_valid(panel):
		stack.remove_child(panel)
		panel.queue_free()
	panel = null


func _portrait(id: String, min_size: Vector2) -> TextureRect:
	var art := TextureRect.new()
	art.texture = _texture_of(id)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.custom_minimum_size = min_size
	return art


func _texture_of(id: String) -> Texture2D:
	return load("res://assets/" + str(monsters[id]["art"])) as Texture2D


func _label(content: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = content
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _button(content: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = content
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(98, 36)
	if OS.has_feature("mobile"):
		button.custom_minimum_size.y = 44
	button.add_theme_color_override("font_color", INK)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_disabled_color", Color("#8aa9a0"))
	button.add_theme_stylebox_override("normal", _style(Color("#2a514d"), 8))
	button.add_theme_stylebox_override("hover", _style(Color("#376d61"), 8))
	button.add_theme_stylebox_override("pressed", _style(Color("#21413e"), 8))
	button.add_theme_stylebox_override("disabled", _style(Color("#223b3d"), 8))
	button.pressed.connect(action)
	return button


func _style(color: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	return style


func _stat(id: String, key: String) -> int:
	return int(monsters[id][key])


func _name_of(id: String) -> String:
	return str(monsters[id]["name"])


func _manual_save() -> void:
	guide_line.text = _save_feedback()


func _save_feedback() -> String:
	var data := {"version": 1, "team": team, "active": active, "tile": [field.player.x, field.player.y]}
	var temp_path := SAVE_PATH + ".tmp"
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		return "保存できなかった。"
	file.store_string(JSON.stringify(data))
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		return "保存できなかった。"
	var result := DirAccess.rename_absolute(ProjectSettings.globalize_path(temp_path), ProjectSettings.globalize_path(SAVE_PATH))
	return "保存した。" if result == OK else "保存できなかった。"


func _load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not data is Dictionary or data.get("version") != 1 or not data.get("team") is Array:
		return
	var restored: Array[String] = []
	for id in data["team"]:
		if id is String and monsters.has(id) and id not in restored:
			restored.append(id)
	if restored.is_empty():
		return
	team = restored
	active = data.get("active", "") if data.get("active", "") in team else team[0]
	var tile: Variant = data.get("tile")
	if tile is Array and tile.size() == 2 and tile[0] is float and tile[1] is float:
		var location := Vector2i(int(tile[0]), int(tile[1]))
		if field.can_stand(location) and not field.encounters.has(location):
			field.player = location
