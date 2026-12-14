extends Control

const Field := preload("res://scripts/field.gd")
const Overworld := preload("res://scripts/trail/overworld.gd")
const TrailControls := preload("res://scripts/trail/controls.gd")
const BattleArena := preload("res://scripts/trail/arena.gd")
const BattleGlyph := preload("res://scripts/trail/battle_glyph.gd")
const Sound := preload("res://scripts/trail/sound.gd")
const BESTIARY_PAGE_SIZE := 10
const SAVE_PATH := "user://expedition.json"
const CAMERA_PREFS := "user://camera.cfg"
const PARTY_LIMIT := 3
const SUPPLY_LIMIT := 4
const SKILL_LIMIT := 2
const INK := Color("#f1ead4")
const MUTED := Color("#b9c8b7")
const AMBER := Color("#f3be79")

enum Page { FIELD, BATTLE, PARTY, BESTIARY, FUSION, CAMERA }
enum Command { ATTACK, SKILL, GUARD, HOIMI, MERA }
enum BattleMenu { PARTY, ORDERS, SKILLS, ALLY_TARGET }

var catalog: Dictionary
var monsters: Dictionary
var areas: Dictionary
var team: Array[String] = []
var party: Array[String] = []
var hp: Dictionary = {}
var xp: Dictionary = {}
var cleared: Array[String] = []
var fruit := SUPPLY_LIMIT
var area_id := "camp"
var page := Page.FIELD
var bestiary_page := 0

var battle: Dictionary = {}
var enemy := ""
var enemy_hp := 0
var enemy_max_hp := 0
var battle_turn := 1
var commands: Dictionary = {}
var skill_uses: Dictionary = {}
var battle_done := false
var battle_note := ""

var stack: Control
var field_view: HBoxContainer
var field: Field
var walk_repeat: Timer
var held_direction := Vector2i.ZERO
var panel: PanelContainer
var party_button: Button
var bestiary_button: Button
var save_button: Button
var camera_button: Button
var status_line: Label
var header: HBoxContainer
var guide_line: Label
var trail_view: SubViewportContainer
var trail: Overworld
var trail_controls: TrailControls
var battle_view: SubViewportContainer
var arena: BattleArena
var sound: Sound
var resolving := false
var transition: ColorRect
var battle_actions: VBoxContainer
var battle_menu := BattleMenu.PARTY


func _ready() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	if not parsed is Dictionary:
		push_error("The monster catalog could not be read.")
		return
	catalog = parsed
	monsters = catalog["monsters"]
	areas = catalog["areas"]
	_add_monster(catalog["starter"])
	_build_shell()
	_load_camera_options()
	_enter_area("ridge")
	_load_save()
	_show_field(_objective())


func _build_shell() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color("#142524")
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)

	var shell := VBoxContainer.new()
	shell.add_theme_constant_override("separation", 9)
	margin.add_child(shell)

	header = HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	shell.add_child(header)
	var title := _label("霧枝の群島", 31, AMBER)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	party_button = _button("編成", func(): _toggle_page(Page.PARTY))
	bestiary_button = _button("図鑑", func(): _toggle_page(Page.BESTIARY))
	camera_button = _button("カメラ設定", func(): _toggle_page(Page.CAMERA))
	camera_button.custom_minimum_size.x = 132
	save_button = _button("保存", _manual_save)
	for button in [party_button, bestiary_button, camera_button, save_button]:
		header.add_child(button)

	status_line = _label("", 17, MUTED)
	shell.add_child(status_line)

	stack = Control.new()
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.add_child(stack)
	field_view = HBoxContainer.new()
	field_view.add_theme_constant_override("separation", 11)
	stack.add_child(field_view)
	field_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	field_view.add_child(_build_direction_pad())
	field = Field.new()
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field.marker_entered.connect(_on_marker)
	field_view.add_child(field)
	walk_repeat = Timer.new()
	walk_repeat.wait_time = Field.STEP_TIME + 0.04
	walk_repeat.timeout.connect(func(): field.walk(held_direction))
	add_child(walk_repeat)

	sound = Sound.new()
	add_child(sound)
	trail_view = _viewport_view()
	stack.add_child(trail_view)
	trail_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var world_viewport := trail_view.get_child(0) as SubViewport
	trail = Overworld.new()
	world_viewport.add_child(trail)
	trail.encountered.connect(_on_marker)
	trail.exit_reached.connect(_return_to_camp)
	trail.noticed_player.connect(sound.cue.bind("alert"))
	trail_controls = TrailControls.new()
	stack.add_child(trail_controls)
	trail_controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	trail_controls.direction_changed.connect(func(value: Vector2): trail.input_direction = value)
	trail_controls.sprint_changed.connect(func(value: bool): trail.sprint = value)
	trail_controls.jump_pressed.connect(trail.queue_jump)
	trail_controls.camera_dragged.connect(trail.orbit_camera)
	transition = ColorRect.new()
	transition.color = Color("#172928")
	transition.mouse_filter = Control.MOUSE_FILTER_IGNORE
	transition.hide()
	stack.add_child(transition)
	transition.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	guide_line = _label("", 16, AMBER)
	guide_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guide_line.custom_minimum_size.y = 47
	shell.add_child(guide_line)


func _build_direction_pad() -> CenterContainer:
	var holder := CenterContainer.new()
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 3)
	holder.add_child(grid)
	var keys := {1: Vector2i.UP, 3: Vector2i.LEFT, 5: Vector2i.RIGHT, 7: Vector2i.DOWN}
	var arrows := {1: "▲", 3: "◀", 5: "▶", 7: "▼"}
	for slot in 9:
		if not keys.has(slot):
			var space := Control.new()
			space.mouse_filter = Control.MOUSE_FILTER_IGNORE
			grid.add_child(space)
			continue
		var direction: Vector2i = keys[slot]
		var button := _button(arrows[slot], Callable())
		button.custom_minimum_size = Vector2(70, 70)
		button.add_theme_font_size_override("font_size", 25)
		button.button_down.connect(_start_walking.bind(direction))
		button.button_up.connect(_release_direction.bind(direction))
		grid.add_child(button)
	return holder


func _start_walking(direction: Vector2i) -> void:
	if page != Page.FIELD:
		return
	held_direction = direction
	walk_repeat.start()
	field.walk(direction)


func _release_direction(direction: Vector2i) -> void:
	if held_direction == direction:
		_stop_repeating_walk()


func _stop_repeating_walk() -> void:
	held_direction = Vector2i.ZERO
	walk_repeat.stop()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(walk_repeat):
		_stop_repeating_walk()
		if is_instance_valid(trail_controls):
			trail_controls.reset()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or page != Page.FIELD or area_id == "ridge":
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


func _objective() -> String:
	if "ridge" not in cleared:
		return "若葉の丘で仲間を集め、丘の番人に挑もう。"
	if "shore" not in cleared:
		return "潮音の門が開いた。入り江の番人に挑もう。"
	return "ふたつの門を踏破した。図鑑の空欄は探索と配合で埋められる。"


func _refresh_status() -> void:
	header.visible = page != Page.BATTLE
	status_line.visible = page != Page.BATTLE
	var area_name: String = areas[area_id]["name"]
	status_line.text = "%s   /   出撃 %d/%d   /   仲間 %d/%d   /   木の実 %d" % [
		area_name, party.size(), PARTY_LIMIT, team.size(), monsters.size(), fruit,
	]
	party_button.text = "戻る" if page == Page.PARTY else "編成"
	bestiary_button.text = "戻る" if page == Page.BESTIARY else "図鑑"
	camera_button.text = "設定を閉じる" if page == Page.CAMERA else "カメラ設定"
	for button in [party_button, bestiary_button, camera_button, save_button]:
		button.disabled = page == Page.BATTLE


func _show_field(message: String) -> void:
	page = Page.FIELD
	_dispose_battle_view()
	_clear_panel()
	var on_trail := area_id == "ridge"
	field_view.visible = not on_trail
	trail_view.visible = on_trail
	trail_controls.visible = on_trail
	if on_trail:
		trail.resume()
		guide_line.text = message + "\n十字キーで移動  •  画面右の空いているところをスワイプでカメラ操作"
	else:
		guide_line.text = message + "\n移動   十字キーを押す・長押し"
	_refresh_status()


func _viewport_view() -> SubViewportContainer:
	var holder := SubViewportContainer.new()
	holder.stretch = true
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var viewport := SubViewport.new()
	viewport.size = Vector2i(900, 405)
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_2X
	holder.add_child(viewport)
	return holder


func _return_to_camp() -> void:
	_enter_area("camp", Vector2i(5, 3))
	_show_field("風待ちの集落に戻った。 " + _save_feedback())


func _pause_trail() -> void:
	trail_controls.reset()
	trail_controls.hide()
	trail_view.hide()
	trail.suspend()


func _transition_battle() -> void:
	stack.move_child(transition, -1)
	transition.modulate.a = 1.0
	transition.show()
	var tween := create_tween()
	tween.tween_property(transition, "modulate:a", 0.0, 0.31).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(transition.hide)


func _toggle_page(target: Page) -> void:
	if page == target:
		_show_field(_objective())
	elif target == Page.PARTY:
		_show_party()
	elif target == Page.CAMERA:
		_show_camera_options()
	else:
		_show_bestiary()


func _load_camera_options() -> void:
	var prefs := ConfigFile.new()
	if prefs.load(CAMERA_PREFS) != OK:
		return
	var height: Variant = prefs.get_value("camera", "height", Overworld.DEFAULT_CAMERA_HEIGHT)
	var inverted: Variant = prefs.get_value("camera", "invert_vertical", false)
	if height is int:
		trail.set_camera_height(height)
	if inverted is bool:
		trail.invert_vertical = inverted


func _save_camera_options() -> void:
	var prefs := ConfigFile.new()
	prefs.set_value("camera", "height", trail.camera_height)
	prefs.set_value("camera", "invert_vertical", trail.invert_vertical)
	var written := prefs.save(CAMERA_PREFS) == OK
	var message := "カメラ設定を保存した。" if written else "カメラ設定を保存できなかった。"
	_show_camera_options(message)


func _show_camera_options(message := "右側の空き部分をスワイプして視点を動かせる。") -> void:
	var view := _new_panel(Page.CAMERA, "3Dカメラ設定")
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	panel.offset_left = 14
	panel.offset_top = 14
	panel.offset_right = 406
	panel.offset_bottom = 392
	panel.add_theme_stylebox_override("panel", _battle_frame(Color("#1e3435f9"), Color("#b49968"), 8, 17))
	view.add_theme_constant_override("separation", 12)
	trail_view.visible = area_id == "ridge"
	field_view.visible = area_id != "ridge"
	view.add_child(_label("カメラの高さ", 18, INK))
	var heights := HBoxContainer.new()
	heights.add_theme_constant_override("separation", 7)
	view.add_child(heights)
	var names := ["低め", "標準", "高め"]
	for preset in names.size():
		heights.add_child(_camera_choice(names[preset], trail.camera_height == preset, _choose_camera_height.bind(preset)))
	view.add_child(_label("上下スワイプの向き", 18, INK))
	var vertical := HBoxContainer.new()
	vertical.add_theme_constant_override("separation", 7)
	view.add_child(vertical)
	vertical.add_child(_camera_choice("標準", not trail.invert_vertical, _choose_vertical_camera.bind(false)))
	vertical.add_child(_camera_choice("反転", trail.invert_vertical, _choose_vertical_camera.bind(true)))

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 7)
	view.add_child(actions)
	actions.add_child(_camera_choice("背後に戻す", false, trail.center_camera))
	actions.add_child(_camera_choice("閉じる", false, func(): _show_field(_objective())))
	guide_line.text = message


func _camera_choice(title: String, chosen: bool, effect: Callable) -> Button:
	var button := _button(title, effect)
	button.custom_minimum_size = Vector2(88, 49)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if chosen:
		button.add_theme_stylebox_override("disabled", _battle_frame(Color("#5c4a35"), Color("#e1b77d"), 6, 8))
		button.add_theme_color_override("font_disabled_color", INK)
		button.disabled = true
	return button


func _choose_camera_height(preset: int) -> void:
	trail.set_camera_height(preset)
	_save_camera_options()


func _choose_vertical_camera(inverted: bool) -> void:
	trail.invert_vertical = inverted
	_save_camera_options()


func _enter_area(id: String, arrival := Vector2i(-1, -1)) -> void:
	area_id = id
	trail.suspend()
	if id == "ridge":
		trail.configure(areas["ridge"]["markers"], "ridge" in cleared)
		trail.set_location(Overworld.START)
	var area: Dictionary = areas[id]
	var markers := {}
	for item in area["markers"]:
		var marker: Dictionary = item.duplicate()
		var kind: String = marker["kind"]
		if kind == "guardian" and id in cleared:
			continue
		if kind == "portal":
			marker["locked"] = not str(marker.get("needs", "")).is_empty() and marker["needs"] not in cleared
		if marker.has("species"):
			var species: String = marker["species"]
			field.portraits[species] = _texture_of(species)
		markers[_tile_from(marker["cell"], Vector2i.ZERO)] = marker
	var entry := _tile_from(area["entry"], Vector2i.ZERO)
	field.set_area(area, entry, markers)
	if field.can_stand(arrival) and not markers.has(arrival):
		field.player = arrival
		field.stop_walking()


func _on_marker(marker: Dictionary) -> void:
	if page != Page.FIELD:
		return
	_stop_repeating_walk()
	match marker["kind"]:
		"portal":
			if marker["locked"]:
				_show_field("丘の番人を倒すと、潮音の門が開く。")
				return
			_enter_area(marker["to"], _tile_from(marker.get("arrival"), Vector2i(-1, -1)))
			_show_field(_objective() + " " + _save_feedback())
		"rest":
			_restore_supplies()
			_show_field("仲間のHPと木の実が回復した。 " + _save_feedback())
		"fusion":
			_show_fusion()
		"wild", "guardian":
			_start_battle(marker)


func _restore_supplies() -> void:
	fruit = SUPPLY_LIMIT
	for id in team:
		hp[id] = _max_hp(id)


func _add_monster(id: String) -> void:
	if id in team:
		return
	team.append(id)
	xp[id] = 0
	hp[id] = _max_hp(id)
	if party.size() < PARTY_LIMIT:
		party.append(id)


func _start_battle(marker: Dictionary) -> void:
	var id: String = marker["species"]
	battle = marker
	enemy = id
	enemy_max_hp = int(marker.get("hp", _stat(id, "hp")))
	enemy_hp = enemy_max_hp
	battle_done = false
	battle_menu = BattleMenu.PARTY
	battle_turn = 1
	commands.clear()
	skill_uses.clear()
	for member in party:
		skill_uses[member] = SKILL_LIMIT
	if _living_party().is_empty():
		_retreat_to_camp("戦える仲間がいない。休憩所へ戻った。")
		return
	battle_note = "%sが現れた。" % _name_of(enemy)
	_dispose_battle_view()
	_show_battle()
	arena.prepare(enemy, party)
	sound.cue("encounter")
	_transition_battle()


func _living_party() -> Array[String]:
	var living: Array[String] = []
	for id in party:
		if hp[id] > 0:
			living.append(id)
	return living


func _next_member() -> String:
	for member in _living_party():
		if not commands.has(member):
			return member
	return ""


func _show_battle() -> void:
	if not is_instance_valid(battle_view):
		battle_view = _viewport_view()
		arena = BattleArena.new()
		arena.cue_requested.connect(sound.cue)
		battle_view.get_child(0).add_child(arena)
	elif battle_view.get_parent():
		battle_view.get_parent().remove_child(battle_view)
	var view := _new_panel(Page.BATTLE, "")
	var upper := HBoxContainer.new()
	upper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	upper.add_theme_constant_override("separation", 13)
	view.add_child(upper)

	var deck := PanelContainer.new()
	deck.custom_minimum_size.x = 224
	deck.add_theme_stylebox_override("panel", _battle_frame(Color("#172c32"), Color("#9b815d"), 9, 11))
	upper.add_child(deck)
	battle_actions = VBoxContainer.new()
	battle_actions.add_theme_constant_override("separation", 7)
	deck.add_child(battle_actions)
	var title := "番人との戦い" if battle["kind"] == "guardian" else "野生戦"
	var next := _next_member() if not battle_done else ""
	var heading := _label(title, 23, Color("#f3d4a0"))
	battle_actions.add_child(heading)
	var context := "戦闘結果" if battle_done else ("第 %d ターン" % battle_turn)
	if battle_menu != BattleMenu.PARTY and not next.is_empty():
		context = _name_of(next) + "の行動"
	if battle_menu == BattleMenu.ALLY_TARGET and not battle_done:
		context = "ホイミをかける味方"
	battle_actions.add_child(_label(context, 16, Color("#b7cbbd")))
	var divider := HSeparator.new()
	divider.add_theme_color_override("separator", Color("#806d54"))
	battle_actions.add_child(divider)

	var stage_shell := PanelContainer.new()
	stage_shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_shell.add_theme_stylebox_override("panel", _battle_frame(Color("#26372f"), Color("#c7a971"), 8, 3))
	upper.add_child(stage_shell)
	var stage := Control.new()
	stage.clip_contents = true
	stage.custom_minimum_size = Vector2(320, 265)
	stage_shell.add_child(stage)
	stage.add_child(battle_view)
	battle_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var enemy_plate := PanelContainer.new()
	enemy_plate.add_theme_stylebox_override("panel", _battle_frame(Color("#192f34ed"), Color("#cba373"), 7, 8))
	stage.add_child(enemy_plate)
	enemy_plate.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	enemy_plate.offset_left = -235
	enemy_plate.offset_right = -13
	enemy_plate.offset_top = 12
	var foe := VBoxContainer.new()
	foe.add_theme_constant_override("separation", 4)
	enemy_plate.add_child(foe)
	var caption := _label(_name_of(enemy), 19, INK)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foe.add_child(caption)
	var hp_line := HBoxContainer.new()
	hp_line.add_theme_constant_override("separation", 8)
	foe.add_child(hp_line)
	var enemy_bar := _hp_bar(enemy_hp, enemy_max_hp, Color("#ed9c6c"))
	enemy_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	enemy_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hp_line.add_child(enemy_bar)
	hp_line.add_child(_label("%d / %d" % [enemy_hp, enemy_max_hp], 13, MUTED))

	var roster := HBoxContainer.new()
	roster.add_theme_constant_override("separation", 9)
	view.add_child(roster)
	for member in party:
		roster.add_child(_combat_status(member, member == next and battle_menu != BattleMenu.PARTY))

	if battle_done:
		battle_actions.add_child(_battle_button("探索に戻る", "leave", func(): _show_field(_objective()), true))
	else:
		_build_battle_actions(next)
	guide_line.text = battle_note
	if not battle_done:
		match battle_menu:
			BattleMenu.PARTY:
				guide_line.text += "\n味方全員に攻撃させるか、一体ずつ行動を選べる。"
			BattleMenu.ORDERS:
				guide_line.text += "\n%sの行動を選択。" % _name_of(next)
			BattleMenu.SKILLS:
				guide_line.text += "\n技・呪文は1体につき1戦で合計2回まで。"
			BattleMenu.ALLY_TARGET:
				guide_line.text += "\nHPの減った、戦闘中の味方を選ぶ。"


func _build_battle_actions(member: String) -> void:
	match battle_menu:
		BattleMenu.PARTY:
			battle_actions.add_child(_battle_button("おまかせ攻撃", "attack", _attack_together, true))
			battle_actions.add_child(_battle_button("個別に指示", "orders", _open_orders))
			var recruit := _battle_button("仲間にする", "recruit", _recruit.bind(false))
			recruit.disabled = not _can_recruit(false)
			battle_actions.add_child(recruit)
			var use_fruit := _battle_button("木の実  ×%d" % fruit, "fruit", _recruit.bind(true))
			use_fruit.disabled = not _can_recruit(true)
			battle_actions.add_child(use_fruit)
			battle_actions.add_child(_battle_button("撤退", "leave", _escape_battle))
		BattleMenu.ORDERS:
			battle_actions.add_child(_battle_button("攻撃", "attack", _queue_command.bind(Command.ATTACK), true))
			var skill := _battle_button("技・呪文  %d" % int(skill_uses.get(member, 0)), "skill", _show_battle_menu.bind(BattleMenu.SKILLS))
			skill.disabled = skill_uses.get(member, 0) <= 0
			battle_actions.add_child(skill)
			battle_actions.add_child(_battle_button("防御", "guard", _queue_command.bind(Command.GUARD)))
			battle_actions.add_child(_battle_button("指示をやめる", "leave", _close_orders))
		BattleMenu.SKILLS:
			battle_actions.add_child(_battle_button("強打", "attack", _queue_command.bind(Command.SKILL)))
			if _knows_spell(member, "hoimi"):
				var hoimi := _battle_button("ホイミ", "heal", _show_battle_menu.bind(BattleMenu.ALLY_TARGET))
				hoimi.disabled = _healable_allies().is_empty()
				battle_actions.add_child(hoimi)
			if _knows_spell(member, "mera"):
				battle_actions.add_child(_battle_button("メラ", "flame", _queue_command.bind(Command.MERA)))
			battle_actions.add_child(_battle_button("戻る", "leave", _show_battle_menu.bind(BattleMenu.ORDERS)))
		BattleMenu.ALLY_TARGET:
			for ally in party:
				var choice := _battle_button("%s  %d/%d" % [_name_of(ally), hp[ally], _max_hp(ally)], "heal", _queue_command.bind(Command.HOIMI, ally))
				choice.disabled = not _can_heal(ally)
				battle_actions.add_child(choice)
			battle_actions.add_child(_battle_button("戻る", "leave", _show_battle_menu.bind(BattleMenu.SKILLS)))


func _show_battle_menu(next_menu: BattleMenu) -> void:
	if page != Page.BATTLE or battle_done or resolving:
		return
	sound.cue("select")
	battle_menu = next_menu
	_show_battle()


func _knows_spell(id: String, spell: String) -> bool:
	return spell in monsters[id].get("spells", [])


func _can_heal(id: String) -> bool:
	return id in party and hp.get(id, 0) > 0 and hp[id] < _max_hp(id)


func _healable_allies() -> Array[String]:
	var targets: Array[String] = []
	for ally in party:
		if _can_heal(ally):
			targets.append(ally)
	return targets


func _open_orders() -> void:
	_show_battle_menu(BattleMenu.ORDERS)


func _close_orders() -> void:
	sound.cue("select")
	commands.clear()
	battle_menu = BattleMenu.PARTY
	_show_battle()


func _attack_together() -> void:
	if resolving or battle_done:
		return
	for member in _living_party():
		commands[member] = {"action": Command.ATTACK}
	sound.cue("select")
	_resolve_turn()


func _dispose_battle_view() -> void:
	if is_instance_valid(battle_view):
		if battle_view.get_parent():
			battle_view.get_parent().remove_child(battle_view)
		battle_view.queue_free()
	battle_view = null
	arena = null


func _escape_battle() -> void:
	trail.finish_encounter("fled")
	_show_field("追ってきたまものから離れた。")


func _battle_frame(fill: Color, edge: Color, radius: int, margin: int) -> StyleBoxFlat:
	var frame := _style(fill, radius)
	frame.border_color = edge
	frame.set_border_width_all(1)
	frame.border_width_bottom = 3
	frame.shadow_color = Color("#15221fa8")
	frame.shadow_size = 3
	frame.shadow_offset = Vector2(0, 2)
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		frame.set_content_margin(side, margin)
	return frame


func _battle_button(title: String, icon: String, effect: Callable, primary := false) -> Button:
	var control := _button(title, effect)
	control.custom_minimum_size = Vector2(188, 49)
	control.alignment = HORIZONTAL_ALIGNMENT_LEFT
	control.add_theme_font_size_override("font_size", 18)
	var normal := _battle_frame(Color("#64513b") if primary else Color("#295052"), Color("#d2aa72") if primary else Color("#729287"), 7, 7)
	var hover := _battle_frame(Color("#806241") if primary else Color("#37706a"), Color("#f3d3a0"), 7, 7)
	var pressed := _battle_frame(Color("#493a29") if primary else Color("#1d3c40"), Color("#c5a77b"), 7, 7)
	var disabled := _battle_frame(Color("#21383c"), Color("#4a6867"), 7, 7)
	for style in [normal, hover, pressed, disabled]:
		style.content_margin_left = 51
	control.add_theme_stylebox_override("normal", normal)
	control.add_theme_stylebox_override("hover", hover)
	control.add_theme_stylebox_override("pressed", pressed)
	control.add_theme_stylebox_override("disabled", disabled)
	var glyph := BattleGlyph.new()
	glyph.kind = icon
	control.add_child(glyph)
	return control


func _combat_status(id: String, selected: bool) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(200, 70)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var frame := _battle_frame(Color("#4e5742") if selected else Color("#213b42"), AMBER if selected else Color("#6f9290"), 8, 6)
	frame.content_margin_left = 9
	frame.content_margin_right = 9
	frame.content_margin_top = 5
	frame.content_margin_bottom = 5
	card.add_theme_stylebox_override("panel", frame)
	var line := HBoxContainer.new()
	card.add_child(line)
	line.add_child(_portrait(id, Vector2(57, 52)))
	var stats := VBoxContainer.new()
	stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(stats)
	stats.add_child(_label("%s   Lv.%d" % [_name_of(id), _level(id)], 17, INK))
	var current: int = hp[id]
	if battle_menu == BattleMenu.ALLY_TARGET and _can_heal(id):
		card.add_theme_stylebox_override("panel", _battle_frame(Color("#25483f"), Color("#93cbb1"), 8, 6))
	var status := "HP  %d / %d" % [current, _max_hp(id)] if current > 0 else "戦闘不能"
	if not battle_done and commands.has(id):
		status += "  入力済み"
	stats.add_child(_label(status, 14, MUTED))
	stats.add_child(_hp_bar(current, _max_hp(id), Color("#9bcdb1") if current * 3 > _max_hp(id) else Color("#eeb57a")))
	return card


func _hp_bar(value: int, maximum: int, tint: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.max_value = maximum
	bar.value = value
	bar.show_percentage = false
	bar.custom_minimum_size.y = 6
	bar.add_theme_stylebox_override("background", _style(Color("#172729"), 3))
	bar.add_theme_stylebox_override("fill", _style(tint, 3))
	return bar


func _queue_command(action: Command, ally := "") -> void:
	if page != Page.BATTLE or battle_done or resolving:
		return
	var member := _next_member()
	if member.is_empty():
		return
	if action in [Command.SKILL, Command.HOIMI, Command.MERA] and skill_uses[member] <= 0:
		return
	if action == Command.HOIMI and (not _knows_spell(member, "hoimi") or not _can_heal(ally)):
		return
	if action == Command.MERA and not _knows_spell(member, "mera"):
		return
	sound.cue("select")
	commands[member] = {"action": action, "ally": ally}
	battle_menu = BattleMenu.ORDERS
	if _next_member().is_empty():
		_resolve_turn()
	else:
		_show_battle()


func _resolve_turn() -> void:
	resolving = true
	for child in battle_actions.get_children():
		if child is Button:
			child.disabled = true
	var events: Array[Dictionary] = []
	var spell_notes: PackedStringArray = []
	var dealt := 0
	var initiators := _living_party()
	for member in initiators:
		var order: Dictionary = commands[member]
		var action: Command = order["action"]
		if action == Command.GUARD:
			continue
		var level := _level(member)
		if action == Command.HOIMI:
			var ally: String = order["ally"]
			var restoration := mini(18 + (level - 1) * 3, _max_hp(ally) - int(hp[ally]))
			if restoration > 0:
				hp[ally] += restoration
				skill_uses[member] -= 1
				events.append({"from": member, "to": ally, "spell": "hoimi", "amount": restoration})
				spell_notes.append("ホイミで%sのHPが%d回復。" % [_name_of(ally), restoration])
			continue
		var damage := _stat(member, "attack") + (level - 1) * 2
		var spell := ""
		if action == Command.SKILL:
			skill_uses[member] -= 1
			damage = roundi(damage * 1.45)
		elif action == Command.MERA:
			skill_uses[member] -= 1
			damage = 17 + roundi(_stat(member, "attack") * 0.55) + (level - 1) * 3
			spell = "mera"
		var hit := mini(enemy_hp, damage)
		enemy_hp -= hit
		dealt += hit
		events.append({"from": member, "damage": hit, "spell": spell, "skill": action == Command.SKILL, "down": enemy_hp == 0})
		if action == Command.MERA:
			spell_notes.append("メラが%dダメージ。" % hit)
		if enemy_hp == 0:
			break
	var counter := 0
	var target := ""
	if enemy_hp > 0:
		target = initiators[(battle_turn - 1) % initiators.size()]
		counter = int(battle.get("attack", maxi(1, roundi(_stat(enemy, "attack") * 0.65))))
		if commands[target]["action"] == Command.GUARD:
			counter = maxi(1, ceili(counter / 2.0))
		hp[target] = maxi(0, hp[target] - counter)
		events.append({"from": target, "damage": counter, "counter": true, "down": hp[target] == 0})
	if not events.is_empty():
		await arena.present_turn(events)
	resolving = false
	var spell_log := " ".join(spell_notes)
	if enemy_hp == 0:
		_finish_battle(false, spell_log)
		return
	if _living_party().is_empty():
		_retreat_to_camp("全員が倒れた。休憩所へ戻って体勢を立て直した。")
		return
	battle_note = "%dダメージ。%sは反撃で%dダメージを受けた。" % [dealt, _name_of(target), counter]
	if not spell_log.is_empty():
		battle_note = spell_log + " " + battle_note
	commands.clear()
	battle_menu = BattleMenu.PARTY
	battle_turn += 1
	_show_battle()


func _can_recruit(with_fruit: bool) -> bool:
	if enemy in team or battle.get("kind") != "wild" or enemy_hp <= 0:
		return false
	if with_fruit and fruit <= 0:
		return false
	return enemy_hp * 100 <= enemy_max_hp * (75 if with_fruit else 45)


func _recruit(with_fruit: bool) -> void:
	if page != Page.BATTLE or battle_done or resolving or not _can_recruit(with_fruit):
		return
	if with_fruit:
		fruit -= 1
	_finish_battle(true)


func _finish_battle(recruited: bool, opening_log := "") -> void:
	var guardian: bool = battle["kind"] == "guardian"
	var reward := 15 if guardian else 8
	var leveled: Array[String] = []
	for id in _living_party():
		var before := _level(id)
		xp[id] += reward
		var gain := _level(id) - before
		if gain > 0:
			hp[id] += gain * 4
			leveled.append(_name_of(id))
	if recruited:
		_add_monster(enemy)
		if is_instance_valid(arena.enemy):
			var joined := create_tween()
			joined.tween_property(arena.enemy, "position:y", arena.enemy.position.y + 0.42, 0.20)
			joined.tween_property(arena.enemy, "scale", Vector3.ONE * 0.04, 0.29)
		sound.cue("join")
		battle_note = "%sが仲間になった！" % _name_of(enemy)
	else:
		battle_note = "%sに勝利した。" % _name_of(enemy)
		if not opening_log.is_empty():
			battle_note = opening_log + " " + battle_note
	if guardian and area_id not in cleared:
		cleared.append(area_id)
		if area_id == "ridge":
			trail.finish_encounter("guardian")
		else:
			_enter_area(area_id, field.player)
		battle_note += " " + _objective()
	battle_note += " 経験値 +%d。" % reward
	if not leveled.is_empty():
		battle_note += " %sのレベルが上がった。" % "・".join(leveled)
	trail.finish_encounter("finished")
	battle_note += " " + _save_feedback()
	battle_done = true
	commands.clear()
	_show_battle()


func _retreat_to_camp(message: String) -> void:
	trail.finish_encounter("lost")
	_enter_area("camp")
	_restore_supplies()
	_show_field(message + " " + _save_feedback())


func _show_party(message := "出撃メンバーは最大3体。外した仲間は控えに残る。") -> void:
	var view := _new_panel(Page.PARTY, "出撃メンバー")
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	view.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 6)
	scroll.add_child(rows)
	var ordered := party.duplicate()
	for id in team:
		if id not in party:
			ordered.append(id)
	for id in ordered:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		rows.add_child(row)
		row.add_child(_portrait(id, Vector2(44, 44)))
		var tag := "出撃 %d" % (party.find(id) + 1) if id in party else "控え"
		var caption := _label("%s   %s   Lv.%d    HP %d/%d" % [tag, _name_of(id), _level(id), hp[id], _max_hp(id)], 17, INK)
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(caption)
		var action := _button("外す" if id in party else "編成する", _change_party.bind(id))
		action.disabled = (party.size() == 1 if id in party else party.size() == PARTY_LIMIT)
		row.add_child(action)
	guide_line.text = message


func _change_party(id: String) -> void:
	if id not in team:
		return
	if id in party and party.size() > 1:
		party.erase(id)
	elif id not in party and party.size() < PARTY_LIMIT:
		party.append(id)
	else:
		return
	_show_party("出撃メンバーを変更した。 " + _save_feedback())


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
		if owned:
			var level_label := _label("Lv.%d" % _level(id), 14, MUTED)
			level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			card.add_child(level_label)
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
	guide_line.text = "仲間にしたまものを確認できる。出撃メンバーは「編成」で変更できる。"


func _change_bestiary_page(step: int) -> void:
	bestiary_page += step
	_show_bestiary()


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
			_add_monster(child)
			_show_fusion("%sが仲間になった。 %s" % [_name_of(child), _save_feedback()])
			return


func _new_panel(next_page: Page, title: String) -> VBoxContainer:
	page = next_page
	_clear_panel()
	_stop_repeating_walk()
	field.stop_walking()
	field_view.hide()
	_pause_trail()
	panel = PanelContainer.new()
	var frame := _battle_frame(Color("#21362e"), Color("#b29465"), 8, 12) if next_page == Page.BATTLE else _style(Color("#263b36"), 8)
	if next_page != Page.BATTLE:
		frame.border_color = Color("#758063")
	frame.set_border_width_all(1)
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		frame.set_content_margin(side, 15)
	panel.add_theme_stylebox_override("panel", frame)
	stack.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var view := VBoxContainer.new()
	view.add_theme_constant_override("separation", 9)
	panel.add_child(view)
	if not title.is_empty():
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
	var portrait_name: String = {
		"lanternfin": "wasp", "reed": "wasp", "moth": "wasp", "veil": "wasp",
		"pebble": "frog", "sprout": "frog", "nacre": "frog", "ember": "fox",
		"cinder": "wolf", "vault": "wolf",
	}.get(id, "")
	if not portrait_name.is_empty():
		return load("res://assets/portraits/" + portrait_name + ".png") as Texture2D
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
	button.custom_minimum_size = Vector2(100, 42)
	if OS.has_feature("mobile"):
		button.custom_minimum_size.y = 48
	button.add_theme_color_override("font_color", INK)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_disabled_color", Color("#8aa9a0"))
	button.add_theme_stylebox_override("normal", _style(Color("#38554b"), 5))
	button.add_theme_stylebox_override("hover", _style(Color("#48705e"), 5))
	button.add_theme_stylebox_override("pressed", _style(Color("#203a34"), 5))
	button.add_theme_stylebox_override("disabled", _style(Color("#293d38"), 5))
	if action.is_valid():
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


func _level(id: String) -> int:
	return mini(15, 1 + floori(float(xp.get(id, 0)) / 18.0))


func _max_hp(id: String) -> int:
	return _stat(id, "hp") + (_level(id) - 1) * 4


func _tile_from(value: Variant, fallback: Vector2i) -> Vector2i:
	if value is Array and value.size() == 2 and (value[0] is float or value[0] is int) and (value[1] is float or value[1] is int):
		return Vector2i(int(value[0]), int(value[1]))
	return fallback


func _manual_save() -> void:
	guide_line.text = _save_feedback()


func _save_feedback() -> String:
	var data := {
		"version": 3, "team": team, "party": party, "hp": hp, "xp": xp,
		"area": area_id, "tile": [field.player.x, field.player.y], "cleared": cleared, "fruit": fruit,
		"trail": [trail.flat_position.x, trail.flat_position.y],
	}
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
	if not data is Dictionary or not data.get("team") is Array:
		return
	var version: Variant = data.get("version")
	if version != 1 and version != 2 and version != 3:
		return
	var roster: Array[String] = []
	for id in data["team"]:
		if id is String and monsters.has(id) and id not in roster:
			roster.append(id)
	if roster.is_empty():
		return
	team = roster
	party.clear()
	hp.clear()
	xp.clear()
	var saved_xp: Dictionary = data["xp"] if data.get("xp") is Dictionary else {}
	var saved_hp: Dictionary = data["hp"] if data.get("hp") is Dictionary else {}
	for id in team:
		xp[id] = clampi(int(saved_xp.get(id, 0)), 0, 270)
		hp[id] = clampi(int(saved_hp.get(id, _max_hp(id))), 0, _max_hp(id))
	if version == 1:
		var lead: Variant = data.get("active")
		if lead in team:
			party.append(lead)
		for id in team:
			if party.size() < PARTY_LIMIT and id not in party:
				party.append(id)
		_enter_area("camp")
		return
	for id in data.get("party", []) if data.get("party") is Array else []:
		if id in team and id not in party and party.size() < PARTY_LIMIT:
			party.append(id)
	if party.is_empty():
		party.append(team[0])
	for id in data.get("cleared", []) if data.get("cleared") is Array else []:
		if id in ["ridge", "shore"] and id not in cleared:
			cleared.append(id)
	fruit = clampi(int(data.get("fruit", SUPPLY_LIMIT)), 0, SUPPLY_LIMIT)
	var saved_area: Variant = data.get("area")
	if saved_area == "shore" and "ridge" not in cleared:
		saved_area = "camp"
	if areas.has(saved_area):
		_enter_area(saved_area, _tile_from(data.get("tile"), Vector2i(-1, -1)))
		if saved_area == "ridge" and version == 3:
			var position_data: Variant = data.get("trail")
			if position_data is Array and position_data.size() == 2:
				if position_data[0] is float and position_data[1] is float:
					trail.set_location(Vector2(position_data[0], position_data[1]))
