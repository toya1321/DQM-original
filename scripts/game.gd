extends Control

const TouchList := preload("res://scripts/trail/touch_list.gd")
const ItemCatalog := preload("res://scripts/item_catalog.gd")
const City := preload("res://scripts/trail/capital_layout.gd")
const Town := preload("res://scripts/trail/town_layout.gd")
const FieldLayout := preload("res://scripts/trail/field_layout.gd")
const FieldMap := preload("res://scripts/trail/field_map.gd")
const FieldHUD := preload("res://scripts/trail/field_hud.gd")
const Overworld := preload("res://scripts/trail/overworld.gd")
const TrailControls := preload("res://scripts/trail/controls.gd")
const BattleArena := preload("res://scripts/trail/arena.gd")
const BattleHUD := preload("res://scripts/trail/battle_hud.gd")
const EncounterShader := preload("res://scripts/trail/encounter.gdshader")
const Sound := preload("res://scripts/trail/sound.gd")
const WindowStyle := preload("res://scripts/window_style.gd")
const MonsterTraining := preload("res://scripts/monster_training.gd")
const MonsterDetails := preload("res://scripts/monster_details.gd")
const BestiaryView := preload("res://scripts/bestiary.gd")
const FusionView := preload("res://scripts/fusion_view.gd")
const SAVE_PATH := "user://expedition.json"
const SAVE_VERSION := 6
const CAMERA_PREFS := "user://camera.cfg"
const PREVIOUS_TITLE := "霧枝の群島"
const MAX_NAME_LENGTH := 12
const PARTY_LIMIT := 4
const ITEM_LIMIT := 99
const MEALS_PER_FOE := 3
const MEAT_RANK_SCALE := {"G": 1.0, "F": 0.8, "E": 0.4, "D": 0.4, "C": 0.3, "B": 0.2}
const LEVEL_CAP := MonsterTraining.MAX_LEVEL
const XP_PER_LEVEL := 18
const STAT_LABELS := {
	"hp": "最大HP", "mp": "最大MP", "attack": "攻撃力",
	"defense": "守備力", "agility": "すばやさ", "wisdom": "かしこさ",
}
const INK := WindowStyle.INK
const MUTED := WindowStyle.MUTED
const AMBER := WindowStyle.ACCENT
const NO_BATTLE_DRAG := -2
const BATTLE_MOUSE_DRAG := -1
const INN_MORNING := 6 * 60
const INN_NIGHT := 20 * 60
const FUSION_LEVEL := 10

enum Page { FIELD, BATTLE, PARTY, BESTIARY, FUSION, CAMERA, STATS, TRAINING, MAP, BAG, RELEASE, EXCHANGE, ARCHIVE }
enum Command { ATTACK, SKILL, GUARD, HOIMI, MERA, SLIME_STRIKE, DEIN, PIORA, DAZZLE, BEHOIMI, HYADO, ICE_SLASH, SNOWBALL, COOL_BREATH, RARIHO, HYADARUKO }
enum BattleMenu { PARTY, ORDERS, ALLY_TARGET, FOE_TARGET, REVIEW, TACTICS, RETREAT, ITEM_LIST, ITEM_TARGET, ITEM_FOE, SWAP, SCOUT, SWAP_PICK, TACTIC_PICK, TECH_FREQUENCY, DETAILS, COMBATANT }
enum Tactic { PHYSICAL, MAGIC, RECOVERY, WEAKEN, SUPPORT }
enum RecruitStep { NONE, JOINED, NAME_CHOICE }

const TACTIC_NAMES := {
	Tactic.MAGIC: "ガンガンいこうぜ",
	Tactic.WEAKEN: "せんりょくうばえ", Tactic.SUPPORT: "サポートたのむぞ",
	Tactic.RECOVERY: "いのちだいじに", Tactic.PHYSICAL: "とくぎつかうな",
}
const TACTIC_HINTS := {
	Tactic.MAGIC: "攻撃する特技を優先",
	Tactic.WEAKEN: "敵への状態異常を優先", Tactic.SUPPORT: "味方を強化",
	Tactic.RECOVERY: "HPが減った仲間を回復", Tactic.PHYSICAL: "通常攻撃でMP温存",
}
const COMMAND_NAMES := {
	Command.ATTACK: "攻撃", Command.SKILL: "強打", Command.GUARD: "防御",
	Command.HOIMI: "ホイミ", Command.MERA: "メラ", Command.SLIME_STRIKE: "スライムたたき",
	Command.DEIN: "デイン", Command.PIORA: "ピオラ", Command.DAZZLE: "まぶしい光", Command.BEHOIMI: "ベホイミ",
	Command.HYADO: "ヒャド", Command.ICE_SLASH: "ひょうけつ斬り", Command.SNOWBALL: "ゆきだま",
	Command.COOL_BREATH: "つめたい息", Command.RARIHO: "ラリホー", Command.HYADARUKO: "ヒャダルコ",
}

const COMMAND_TECHNIQUE := {
	Command.MERA: "mera", Command.HOIMI: "hoimi", Command.SLIME_STRIKE: "slime_strike", Command.DEIN: "dein",
	Command.PIORA: "piora", Command.DAZZLE: "dazzle", Command.BEHOIMI: "behoimi",
	Command.HYADO: "hyado", Command.ICE_SLASH: "ice_slash", Command.SNOWBALL: "snowball",
	Command.COOL_BREATH: "cool_breath", Command.RARIHO: "rariho", Command.HYADARUKO: "hyadaruko",
}
const BattleEffects := preload("res://scripts/battle_effects.gd")
const ENEMY_SLOT := BattleEffects.ENEMY
var catalog: Dictionary
var monsters: Dictionary
var available_species: Array
var team: Array[String] = []
var party: Array[String] = []
var hp: Dictionary = {}
var mp: Dictionary = {}
var xp: Dictionary = {}
var nicknames: Dictionary = {}
var training: Dictionary = {}
var individual_rng := RandomNumberGenerator.new()
var battle_rng := RandomNumberGenerator.new()
var cleared: Array[String] = []
var inventory := ItemCatalog.CAMP_SUPPLIES.duplicate()
var field_collected: Array[String] = []
const TalkWindow := preload("res://scripts/trail/talk_window.gd")
const TownFolk := preload("res://scripts/trail/town_folk.gd")
const ResidentDialogue := preload("res://scripts/resident_dialogue.gd")
var resident_dialogue := ResidentDialogue.new()
var talk_window: TalkWindow
var battle_bait: Dictionary = {}
var battle_feed_count: Dictionary = {}
var bag_group := "HP・MP回復"
var selected_battle_item := ""
var release_candidate := ""
var scout_rng := RandomNumberGenerator.new()
var page := Page.FIELD
var bestiary_selected := ""
var seen_species: Array[String] = []

var battle: Dictionary = {}
var foes: Dictionary = {}
var scout_target := ENEMY_SLOT
var battle_turn := 1
var commands: Dictionary = {}
var battle_done := false
var battle_note := ""
var recruit_step := RecruitStep.NONE
var recruited_member := ""
var recruit_rewards := ""
var ally_technique := Command.HOIMI
var foe_technique := Command.ATTACK
var effects := BattleEffects.new()

var shell_margin: MarginContainer
var shell: VBoxContainer
var message_window: PanelContainer
var battle_ui: VBoxContainer
var battle_hud_slot: Control
var stack: Control
var panel: PanelContainer
var party_button: Button
var bestiary_button: Button
var save_button: Button
var camera_button: Button
var map_button: Button
var bag_button: Button
var status_line: Label
var header: HBoxContainer
var guide_line: Label
var trail_view: SubViewportContainer
var stage_frame: Panel
var trail: Overworld
var trail_controls: TrailControls
var field_hud: FieldHUD
var _battle_drag := NO_BATTLE_DRAG
var _inventory_scroll := 0
var battle_layer: Control
var arena: BattleArena
var sound: Sound
var resolving := false
var transition: ColorRect
var entering_battle := false
var changing_area := false
var battle_hud: BattleHUD
var battle_menu := BattleMenu.PARTY
var tactic := Tactic.PHYSICAL
var member_tactics: Dictionary = {}
var technique_preferences: Dictionary = {}
var battle_selection := ""
var battle_auto := false
var battle_speed := 1


func _ready() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	if not parsed is Dictionary:
		push_error("The monster catalog could not be read.")
		return
	catalog = parsed
	monsters = catalog["monsters"]
	available_species = catalog["available"]
	_build_shell()
	_import_previous_title_data()
	_load_camera_options()
	_load_save()
	_ensure_field_party()
	trail.set_collected(field_collected)
	trail.configure(catalog["encounters"], cleared)
	_show_field()


func _ensure_field_party() -> void:
	party.assign(party.filter(func(id: String): return _species_of(id) in available_species))
	if not party.is_empty():
		return
	var candidates := _party_roster()
	if candidates.is_empty():
		_add_monster(catalog["starter"])
		return
	var ready := candidates.filter(func(id: String): return hp[id] > 0)
	party.append(candidates[0] if ready.is_empty() else ready[0])


func _build_shell() -> void:
	theme = WindowStyle.menu_theme()
	var backdrop := Panel.new()
	backdrop.add_theme_stylebox_override("panel", WindowStyle.paper(Vector4.ZERO, false))
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	shell_margin = MarginContainer.new()
	add_child(shell_margin)
	shell_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	shell = VBoxContainer.new()
	shell.add_theme_constant_override("separation", 9)
	shell_margin.add_child(shell)

	var header_board := PanelContainer.new()
	header_board.add_theme_stylebox_override("panel", WindowStyle.plate(Vector4(13, 5, 7, 6)))
	shell.add_child(header_board)
	header = HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	header_board.add_child(header)
	var title := _label(str(ProjectSettings.get_setting("application/config/name")), 31, AMBER)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	party_button = _button("編成", func(): _toggle_page(Page.PARTY))
	bestiary_button = _button("図鑑", func(): _toggle_page(Page.BESTIARY))
	camera_button = _button("カメラ設定", func(): _toggle_page(Page.CAMERA))
	camera_button.custom_minimum_size.x = 132
	save_button = _button("保存", _manual_save)
	map_button = _button("地図", func(): _toggle_page(Page.MAP))
	bag_button = _button("道具", func(): _toggle_page(Page.BAG))
	for button in [party_button, bestiary_button, map_button, bag_button, camera_button, save_button]:
		header.add_child(button)

	status_line = _label("", 16, WindowStyle.PAGE_MUTED)
	shell.add_child(status_line)

	stack = Control.new()
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.add_child(stack)

	sound = Sound.new()
	add_child(sound)
	trail_view = _viewport_view()
	stack.add_child(trail_view)
	trail_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var world_viewport := trail_view.get_child(0) as SubViewport
	trail = Overworld.new()
	trail.fusion_enabled = not available_species.is_empty()
	world_viewport.add_child(trail)
	var stage_trim := WindowStyle.plate(Vector4.ZERO)
	stage_trim.draw_center = false
	stage_frame = Panel.new()
	stage_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_frame.add_theme_stylebox_override("panel", stage_trim)
	stack.add_child(stage_frame)
	stage_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	trail_view.visibility_changed.connect(func(): stage_frame.visible = trail_view.visible and page == Page.CAMERA)
	trail.time_changed.connect(func():
		if page == Page.FIELD:
			_refresh_status()
	)
	trail.encountered.connect(_on_marker)
	trail.noticed_player.connect(sound.cue.bind("alert"))
	trail_controls = TrailControls.new()
	stack.add_child(trail_controls)
	trail_controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	trail_controls.direction_changed.connect(func(value: Vector2): trail.input_direction = value)
	trail_controls.sprint_changed.connect(func(value: bool): trail.sprint = value)
	trail_controls.jump_pressed.connect(trail.queue_jump)
	trail_controls.camera_dragged.connect(trail.orbit_camera)
	trail.site_changed.connect(trail_controls.set_interaction)
	trail.region_changed.connect(func(_label_text: String): _refresh_status())
	trail.interacted.connect(_use_site)
	trail_controls.interact_pressed.connect(trail.interact)
	field_hud = FieldHUD.new()
	stack.add_child(field_hud)
	field_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	field_hud.build(trail, _show_exploration_map, [
		{"title": "編成", "icon": "party", "action": _show_party},
		{"title": "図鑑", "icon": "book", "action": _show_bestiary},
		{"title": "地図", "icon": "map", "action": _show_exploration_map},
		{"title": "道具", "icon": "fruit", "action": _show_bag},
		{"title": "カメラ設定", "icon": "camera", "action": _show_camera_options},
		{"title": "保存", "icon": "save", "action": _manual_save},
	])
	field_hud.menu_toggled.connect(_set_field_menu)
	trail_controls.blocks_pointer = field_hud.blocks_pointer
	transition = ColorRect.new()
	transition.color = Color("#38271e")
	transition.mouse_filter = Control.MOUSE_FILTER_STOP
	transition.hide()
	stack.add_child(transition)
	transition.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	message_window = PanelContainer.new()
	message_window.name = "MessageWindow"
	message_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	message_window.add_theme_stylebox_override("panel", WindowStyle.plate(Vector4(16, 7, 16, 7)))
	shell.add_child(message_window)
	guide_line = _label("", 17, INK)
	guide_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guide_line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	guide_line.custom_minimum_size.y = 31
	message_window.add_child(guide_line)
	resized.connect(_refresh_layout)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(trail_controls):
		trail_controls.reset()


func _objective() -> String:
	if is_instance_valid(trail) and (trail.area_id == City.ID or City.is_room(trail.area_id)):
		return "市場の広場から坂を上ると王宮前。東門の先には海沿いの街道が続く。"
	if "ridge" not in cleared:
		return "セリカ村を出て若葉の丘へ。西の静寂の森には、古い聖堂が眠っている。"
	if "shore" not in cleared:
		return "池の東を回って、小川のほとりの番人に挑もう。"
	return "石碑の谷の東橋を渡ると王都グランディアへ。東門から海沿いの街道をたどると灯台が見える。"


func _refresh_status() -> void:
	var page_has_header := page not in [Page.FIELD, Page.BATTLE, Page.BESTIARY, Page.STATS, Page.FUSION]
	header.get_parent().visible = page_has_header
	status_line.visible = page_has_header
	if is_instance_valid(guide_line):
		guide_line.get_parent().visible = page not in [Page.FIELD, Page.BESTIARY, Page.STATS, Page.FUSION]
	var area_name: String = trail.region_label
	if page == Page.FIELD:
		field_hud.refresh(area_name, trail.clock_text())
		return
	status_line.text = "%s   /   %s   /   出撃 %d/%d   /   仲間 %d体" % [
		area_name, trail.clock_text(), party.size(), PARTY_LIMIT, team.filter(func(id: String): return _species_of(id) in available_species).size(),
	]
	party_button.text = "戻る" if page == Page.PARTY else "編成"
	bestiary_button.text = "戻る" if page == Page.BESTIARY else "図鑑"
	map_button.text = "戻る" if page == Page.MAP else "地図"
	bag_button.text = "戻る" if page == Page.BAG else "道具"
	camera_button.text = "設定を閉じる" if page == Page.CAMERA else "カメラ設定"
	for button in [party_button, bestiary_button, map_button, bag_button, camera_button, save_button]:
		button.disabled = page == Page.BATTLE


func _show_field(message := "") -> void:
	page = Page.FIELD
	effects.reset()
	sound.end_battle()
	_dispose_battle_view()
	_clear_panel()
	trail_view.show()
	trail_controls.show()
	field_hud.show()
	trail.set_party(party)
	trail.resume()
	trail_controls.set_interaction(trail.nearby_site)
	field_hud.show_notice(message)
	_refresh_status()
	_refresh_layout()


func _refresh_layout() -> void:
	var full_world := page in [Page.FIELD, Page.BATTLE]
	var safe := _display_insets()
	var positions := ["left", "top", "right", "bottom"]
	for i in positions.size():
		shell_margin.add_theme_constant_override("margin_" + positions[i], 0 if full_world else maxi(24, ceili(safe[i]) + 8))
	var world_margin := 0.0 if full_world else 4.0
	_inset_control(trail_view, Vector4.ONE * world_margin)
	_inset_control(field_hud, safe)
	_inset_control(trail_controls, safe)
	stage_frame.visible = trail_view.visible and page == Page.CAMERA
	if is_instance_valid(battle_ui):
		_inset_control(battle_ui, safe + Vector4(0, 0, 0, 12))


func _display_insets() -> Vector4:
	if not OS.has_feature("mobile"):
		return Vector4.ZERO
	var physical := Rect2i(Vector2i.ZERO, get_window().size)
	var usable := physical.intersection(DisplayServer.get_display_safe_area())
	if not usable.has_area():
		return Vector4.ZERO
	var scale_factor := get_viewport().get_final_transform().get_scale()
	var far_edge := physical.end - usable.end
	return Vector4(usable.position.x / scale_factor.x, usable.position.y / scale_factor.y,
		far_edge.x / scale_factor.x, far_edge.y / scale_factor.y)


func _inset_control(control: Control, sides: Vector4) -> void:
	control.offset_left = sides.x
	control.offset_top = sides.y
	control.offset_right = -sides.z
	control.offset_bottom = -sides.w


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


func _pause_trail() -> void:
	field_hud.hide()
	field_hud.set_menu_open(false)
	trail_controls.reset()
	trail_controls.hide()
	trail_view.hide()
	trail.suspend()


func _enter_encounter(marker: Dictionary) -> void:
	entering_battle = true
	field_hud.hide()
	field_hud.set_menu_open(false)
	trail.suspend()
	trail_controls.reset()
	trail_controls.hide()
	for button in [party_button, bestiary_button, map_button, bag_button, camera_button, save_button]:
		button.disabled = true
	sound.cue("encounter")
	var blur := ShaderMaterial.new()
	blur.shader = EncounterShader
	blur.set_shader_parameter("field_view", (trail_view.get_child(0) as SubViewport).get_texture())
	blur.set_shader_parameter("center", trail.show_encounter_notice())
	transition.material = blur
	stack.move_child(transition, -1)
	transition.modulate.a = 1.0
	transition.show()
	var intro := create_tween()
	intro.tween_method(func(phase: float): blur.set_shader_parameter("phase", phase), 0.0, 1.0, 0.44) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	await intro.finished
	transition.material = null
	_start_battle(marker)
	var combat := arena
	if is_instance_valid(combat):
		battle_hud.hide()
		combat.frame_encounter_enemy()
	stack.move_child(transition, -1)
	var reveal := create_tween()
	reveal.tween_property(transition, "modulate:a", 0.0, 0.20)
	await reveal.finished
	transition.hide()
	if is_instance_valid(combat):
		await combat.present_entrance()
		if arena == combat and is_instance_valid(battle_hud):
			battle_hud.show()
	entering_battle = false
	if battle_auto:
		_run_auto_battle()


func _toggle_page(target: Page) -> void:
	if page == target:
		_show_field()
	elif target == Page.PARTY:
		_show_party()
	elif target == Page.CAMERA:
		_show_camera_options()
	elif target == Page.MAP:
		_show_exploration_map()
	elif target == Page.BAG:
		_show_bag()
	else:
		_show_bestiary()


func _set_field_menu(open: bool) -> void:
	if page != Page.FIELD or entering_battle or changing_area:
		return
	sound.cue("select")
	trail_controls.reset()
	trail_controls.visible = not open
	if open:
		trail.suspend()
	else:
		trail.resume()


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
	panel.add_theme_stylebox_override("panel", WindowStyle.paper(Vector4(17, 17, 17, 17)))
	view.add_theme_constant_override("separation", 12)
	trail_view.show()
	view.add_child(_label("カメラの高さ", 18, WindowStyle.PAGE_INK))
	var heights := HBoxContainer.new()
	heights.add_theme_constant_override("separation", 7)
	view.add_child(heights)
	var names := ["低め", "標準", "高め"]
	for preset in names.size():
		heights.add_child(_camera_choice(names[preset], trail.camera_height == preset, _choose_camera_height.bind(preset)))
	view.add_child(_label("上下スワイプの向き", 18, WindowStyle.PAGE_INK))
	var vertical := HBoxContainer.new()
	vertical.add_theme_constant_override("separation", 7)
	view.add_child(vertical)
	vertical.add_child(_camera_choice("標準", not trail.invert_vertical, _choose_vertical_camera.bind(false)))
	vertical.add_child(_camera_choice("反転", trail.invert_vertical, _choose_vertical_camera.bind(true)))

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 7)
	view.add_child(actions)
	actions.add_child(_camera_choice("背後に戻す", false, trail.center_camera))
	actions.add_child(_camera_choice("閉じる", false, func(): _show_field()))
	guide_line.text = message


func _camera_choice(title: String, chosen: bool, effect: Callable) -> Button:
	var button := _button(title, effect)
	button.custom_minimum_size = Vector2(88, 49)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if chosen:
		button.add_theme_stylebox_override("disabled", WindowStyle.button_style(WindowStyle.BUTTON_SELECTED, Vector4(8, 8, 8, 8)))
		button.add_theme_color_override("font_disabled_color", AMBER)
		button.disabled = true
	return button


func _choose_camera_height(preset: int) -> void:
	trail.set_camera_height(preset)
	_save_camera_options()


func _choose_vertical_camera(inverted: bool) -> void:
	trail.invert_vertical = inverted
	_save_camera_options()


func _on_marker(marker: Dictionary) -> void:
	if page == Page.FIELD and not entering_battle:
		_enter_encounter(marker)


func _use_site(site: String) -> void:
	if page != Page.FIELD or changing_area or entering_battle:
		return
	if site == Town.City.KEEP_ENTRY_SITE or site == "leave_room" or site.begins_with("door:") or site.begins_with("gate:") or site.begins_with("go:"):
		_fade_to_area(site)
		return
	if talk_window != null and talk_window.visible:
		return
	if site.begins_with("talk:"):
		var who: Dictionary = trail.folk.spot(site)
		if not who.is_empty():
			trail.folk.face(site, trail.traveler.position)
			_talk_resident(site, who)
		return
	if site.begins_with("search:"):
		_search(site)
		return
	if site.begins_with("loot:"):
		_collect_item(site.get_slice(":", 1))
		return
	match site:
		"inn", "royal_inn":
			_show_inn()
		"royal_shop":
			_show_exchange()
		"royal_archive":
			_show_royal_archive()
		"royal_fusion":
			_show_fusion()
		"royal_tavern":
			_talk("酒場の主人", ["東門から崖沿いを下ると灯台だ。海へ向かうなら、日があるうちに出るといい。"])
		"fusion":
			_show_fusion()
		"church":
			for id in _party_roster():
				hp[id] = _max_hp(id)
				mp[id] = _stat(id, "mp")
			_show_field("教会で祈りを捧げた。仲間のHPとMPが回復した。 " + _save_feedback())
		"keeper":
			_show_party("セリカ村のモンスター預かり所。出撃メンバーと控えを入れ替えられる。")
		"elder":
			_talk("村長", ["森の古聖堂には、この村ができるずっと前の祈りが残っておる。見に行くなら、小川を渡らず西の森へ入りなさい。"])


		"weaver":
			_talk("織り手", ["そこの足踏み織り機で、この敷物を織ったの。糸は静寂の森の草で染めているのよ。"])
		"farmer":
			_talk("農夫", ["村の小川の水で育った作物だよ。草原へ出るなら、日が暮れる前に戻っておいで。"])


func _fade_to_area(site: String) -> void:
	changing_area = true
	trail_controls.reset()
	trail.suspend()
	field_hud.set_menu_open(false)
	stack.move_child(transition, -1)
	transition.material = null
	transition.modulate.a = 0.0
	transition.show()
	var gate := site.begins_with("gate:")
	var castle_door := site == Town.City.KEEP_ENTRY_SITE or (site == "leave_room" and trail.area_id == "royal_keep")
	if gate or castle_door:
		sound.cue("town_steps")
	var fade := create_tween()
	fade.tween_property(transition, "modulate:a", 1.0, 0.45 if gate or castle_door else 0.14)
	await fade.finished
	trail.travel_through(site)
	if gate or castle_door:
		await get_tree().create_timer(0.7 if gate else 0.32).timeout
	_refresh_status()
	fade = create_tween()
	fade.tween_property(transition, "modulate:a", 0.0, 0.4 if gate or castle_door else 0.16)
	await fade.finished
	transition.hide()
	changing_area = false
	trail.resume()


func _show_exploration_map() -> void:
	var heading := "始まりの緑野と東街道" if trail.area_id.is_empty() else Town.title(trail.area_id)
	var view := _new_panel(Page.MAP, "探索地図　" + heading)
	var layout := HBoxContainer.new()
	layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_theme_constant_override("separation", 18)
	view.add_child(layout)
	var chart := FieldMap.new()
	chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(chart)
	chart.configure(trail)
	var notes := VBoxContainer.new()
	notes.custom_minimum_size.x = 290
	notes.add_theme_constant_override("separation", 12)
	layout.add_child(notes)
	notes.add_child(_label("現在地  " + trail.region_label, 20, WindowStyle.PAGE_INK))
	notes.add_child(_label("▲  主人公の位置・向き", 17, WindowStyle.PAGE_MUTED))
	if trail.area_id.is_empty():
		notes.add_child(_label("茶の線  道　　太い線  橋", 17, WindowStyle.PAGE_MUTED))
		notes.add_child(_label("小さな梯子印  登り口", 17, WindowStyle.PAGE_MUTED))
		notes.add_child(_label("回収した場所  %d / %d" % [field_collected.size(), FieldLayout.LOOT.size()], 17, WindowStyle.PAGE_INK))
	elif trail.area_id in [Town.VILLAGE,City.ID]:
		var signs: Dictionary = City.ICONS if trail.area_id == City.ID else Town.SERVICE_SIGNS
		for facility: String in signs:
			var row := HBoxContainer.new()
			var icon := TextureRect.new()
			icon.texture = signs[facility]
			icon.custom_minimum_size = Vector2(29, 29)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			row.add_child(icon)
			row.add_child(_label(Town.title(facility), 18, WindowStyle.PAGE_INK))
			notes.add_child(row)
	else:
		var indoor := trail.map_room()
		if indoor and indoor.castle and indoor.castle.floors.size() > 1:
			var floor_title: String = indoor.castle.NAMES[indoor.storey] if trail.area_id == "royal_keep" else "%d階" % (indoor.storey + 1)
			notes.add_child(_label(floor_title, 21, WindowStyle.PAGE_INK))
			notes.add_child(_label("階段の矢印  上り・下り", 17, WindowStyle.PAGE_MUTED))
		if not indoor or indoor.storey == 0:
			notes.add_child(_label("金色の線  出入り口", 17, WindowStyle.PAGE_MUTED))
	notes.add_child(_button("探索に戻る", func(): _show_field()))
	guide_line.text = _objective()


func _item_count(item: String) -> int:
	return int(inventory.get(item, 0))


func _set_item_count(item: String, count: int) -> void:
	inventory[item] = clampi(count, 0, ITEM_LIMIT)


func _collect_item(id: String) -> void:
	if not FieldLayout.LOOT.has(id) or id in field_collected or trail.nearby_site != "loot:" + id:
		return
	var entry: Dictionary = FieldLayout.LOOT[id]
	var item: String = entry["item"]
	var label: String = ItemCatalog.ITEMS[item]["name"]
	var amount := int(entry["count"]) if entry.get("chest", false) else 1
	var previous := _item_count(item)
	var total := previous + amount
	if total > ITEM_LIMIT:
		field_hud.show_notice("%sをこれ以上持てない。" % label)
		return
	_set_item_count(item, total)
	field_collected.append(id)
	var result := _save_feedback()
	if result != "保存した。":
		_set_item_count(item, previous)
		field_collected.erase(id)
		field_hud.show_notice(result)
		return
	trail.set_collected(field_collected)
	sound.cue("select")
	field_hud.show_notice("%sを%d個手に入れた。" % [label, amount])


func _show_bag(message := "道具ごとの効果と使い方を確認できる。") -> void:
	var view := _new_panel(Page.BAG, "道具")
	var tab_bar := HBoxContainer.new()
	tab_bar.add_theme_constant_override("separation", 8)
	view.add_child(tab_bar)
	var scroll := TouchList.new()
	scroll.name = "InventoryScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	view.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	for group in ItemCatalog.GROUPS:
		var tab := _button(group, _show_bag_group.bind(group, tab_bar, list))
		tab_bar.add_child(tab)
	_show_bag_group(bag_group, tab_bar, list)
	view.add_child(_button("探索に戻る", _show_field))
	guide_line.text = message


func _show_bag_group(group: String, tab_bar: HBoxContainer, list: VBoxContainer) -> void:
	bag_group = group
	for tab: Button in tab_bar.get_children():
		WindowStyle.apply_button(tab, Vector4(12, 5, 12, 5), tab.text == group)
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	list.get_parent().scroll_vertical = 0
	for item: String in ItemCatalog.GROUPS[group]:
		if _item_count(item) == 0:
			continue
		var data: Dictionary = ItemCatalog.ITEMS[item]
		var row := _menu_row(list)
		var art := ItemCatalog.icon_view(ItemCatalog.icon(item), 62)
		art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(art)
		var copy := VBoxContainer.new()
		copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		copy.add_theme_constant_override("separation", 0)
		row.add_child(copy)
		var item_title := _label("%s  ×%d" % [data["name"], _item_count(item)], 20, WindowStyle.PAGE_INK)
		item_title.add_theme_font_override("font", WindowStyle.BOLD_FONT)
		copy.add_child(item_title)
		copy.add_child(_label(ItemCatalog.effect_text(item), 16, WindowStyle.PAGE_ACCENT))
		var detail := _label(data["description"], 15, WindowStyle.PAGE_MUTED)
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		copy.add_child(detail)
		if data.get("field", false):
			var use := _button("使う", _show_field_targets.bind(item))
			use.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			use.disabled = not party.any(func(id: String): return _can_receive_item(item, id))
			row.add_child(use)
		else:
			var usage := _label("戦闘中", 15, WindowStyle.PAGE_MUTED)
			usage.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			row.add_child(usage)
	if list.get_child_count() == 0:
		var empty := _menu_row(list)
		empty.add_child(_label("この種類の道具は持っていません。", 16, WindowStyle.PAGE_INK))


func _show_field_targets(item: String) -> void:
	var data: Dictionary = ItemCatalog.ITEMS[item]
	if page != Page.BAG or not data.get("field", false) or _item_count(item) == 0:
		return
	var view := _new_panel(Page.BAG, "%sを使う仲間を選ぶ" % data["name"])
	var summary := HBoxContainer.new()
	summary.add_theme_constant_override("separation", 12)
	view.add_child(summary)
	summary.add_child(ItemCatalog.icon_view(ItemCatalog.icon(item), 52))
	var effect := _label(ItemCatalog.effect_text(item), 17, WindowStyle.PAGE_ACCENT)
	effect.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	summary.add_child(effect)
	for member in party:
		var target := _button("%s    HP %d/%d    MP %d/%d" % [_name_of(member), hp[member], _max_hp(member), mp[member], _stat(member, "mp")],
			_use_field_item.bind(item, member))
		target.disabled = not _can_receive_item(item, member)
		view.add_child(target)
	view.add_child(_button("道具へ戻る", _show_bag))


func _use_field_item(item: String, member: String) -> void:
	var previous := _item_count(item)
	if page != Page.BAG or previous < 1 or not ItemCatalog.ITEMS[item].get("field", false) or not _can_receive_item(item, member):
		return
	var old_hp: int = hp[member]
	var old_mp: int = mp[member]
	var event := _apply_recovery_item(item, member)
	_set_item_count(item, previous - 1)
	var result := _save_feedback()
	if result != "保存した。":
		hp[member] = old_hp
		mp[member] = old_mp
		_set_item_count(item, previous)
	_show_bag(event["message"] if result == "保存した。" else result)


func _show_exchange(message := "道具屋では、まもののエサを回復道具に交換できる。") -> void:
	var view := _new_panel(Page.EXCHANGE, City.LOTS["royal_shop"]["name"])
	view.add_child(_label(message, 20, WindowStyle.PAGE_INK))
	view.add_child(_label("まもののエサの所持数  %d" % _item_count("monster_bait"), 19, WindowStyle.PAGE_MUTED))
	for offer: Array in [["herb",1],["magic_water",3]]:
		var label: String = ItemCatalog.ITEMS[offer[0]]["name"]
		var button := _button("%s 1個と交換（まもののエサ %d個）" % [label,offer[1]],_exchange_at_capital.bind(offer[0],offer[1]))
		button.disabled = _item_count("monster_bait")<offer[1] or _item_count(offer[0])>=ITEM_LIMIT
		view.add_child(button)
	view.add_child(_button("店を出る",func(): _show_field()))


func _exchange_at_capital(item: String, cost: int) -> void:
	if page!=Page.EXCHANGE or trail.area_id!="royal_shop" or _item_count("monster_bait")<cost or _item_count(item)>=ITEM_LIMIT:
		return
	var old_bait := _item_count("monster_bait")
	var old_item := _item_count(item)
	_set_item_count("monster_bait",old_bait-cost)
	_set_item_count(item,old_item+1)
	var saved := _save_feedback()
	if saved!="保存した。":
		_set_item_count("monster_bait",old_bait)
		_set_item_count(item,old_item)
		_show_exchange(saved)
	else:
		_show_exchange("%sを1個受け取った。" % ItemCatalog.ITEMS[item]["name"])


func _show_royal_archive() -> void:
	var view := _new_panel(Page.ARCHIVE, City.LOTS["royal_archive"]["name"])
	view.add_child(_label("『中央王領の街道誌』",24,WindowStyle.PAGE_INK))
	view.add_child(_label("西門の外にある丘からは、城壁と王宮を一度に見渡せる。",19,WindowStyle.PAGE_MUTED))
	view.add_child(_label("東門から海へ下る道の先に、夜も灯る古い灯台がある。",19,WindowStyle.PAGE_MUTED))
	view.add_child(_label("『騎士団の記録』",24,WindowStyle.PAGE_INK))
	view.add_child(_label("騎士たちは王宮西の演習場に集まり、遠征に備えてきた。",19,WindowStyle.PAGE_MUTED))
	view.add_child(_button("本を閉じる",func(): _show_field()))


func _show_inn() -> void:
	if page != Page.FIELD or trail.area_id not in ["inn", "royal_inn"]:
		return
	_prepare_talk()
	var host := "月桂亭の女将" if trail.area_id == "royal_inn" else "宿屋の主人"
	talk_window.open_choices(host, "いらっしゃい。朝までお泊まりですか？　夜までの休憩もできますよ。",
		PackedStringArray(["朝まで寝る", "夜まで休む", "やめる"]),
		[_stay_at_inn.bind(INN_MORNING), _stay_at_inn.bind(INN_NIGHT), _end_talk])


func _stay_at_inn(minutes: int) -> void:
	if page != Page.FIELD or changing_area or trail.area_id not in ["inn", "royal_inn"] or minutes not in [INN_MORNING, INN_NIGHT]:
		return
	changing_area = true
	stack.move_child(transition, -1)
	transition.material = null
	var former_color := transition.color
	transition.color = Color.BLACK
	transition.modulate.a = 0.0
	transition.show()
	var fade := create_tween()
	fade.tween_property(transition, "modulate:a", 1.0, 0.30)
	await fade.finished
	for id in team:
		if int(hp.get(id, 0)) > 0:
			hp[id] = _max_hp(id)
			mp[id] = _stat(id, "mp")
	trail.set_field_minutes(minutes)
	var result := _save_feedback()
	fade = create_tween()
	fade.tween_interval(0.24)
	fade.tween_property(transition, "modulate:a", 0.0, 0.34)
	await fade.finished
	transition.hide()
	transition.color = former_color
	changing_area = false
	var when := "朝" if minutes == INN_MORNING else "夜"
	_show_field("%sまで休んだ。HPとMPが回復した。 %s" % [when, result])


func _restore_supplies() -> void:
	for item in ItemCatalog.CAMP_SUPPLIES:
		_set_item_count(item, maxi(_item_count(item), ItemCatalog.CAMP_SUPPLIES[item]))
	for id in team:
		hp[id] = _max_hp(id)
		mp[id] = _stat(id, "mp")


func _add_monster(id: String, profile := {}) -> void:
	if id in team:
		return
	team.append(id)
	if MonsterTraining.SPECIES.has(_species_of(id)):
		training[id] = profile if not profile.is_empty() else MonsterTraining.restore_profile(null, id, 1)
		if id == "slime" and profile.is_empty():
			training[id] = MonsterTraining.starter_profile("defense")
	xp[id] = 0
	hp[id] = _max_hp(id)
	mp[id] = _stat(id, "mp")
	if party.size() < PARTY_LIMIT:
		party.append(id)


func _start_battle(marker: Dictionary) -> void:
	battle = marker
	_prepare_foes(marker)
	scout_target = ENEMY_SLOT
	recruit_step = RecruitStep.NONE
	recruited_member = ""
	recruit_rewards = ""
	battle_done = false
	battle_menu = BattleMenu.PARTY
	battle_turn = 1
	battle_bait.clear()
	battle_feed_count.clear()
	effects.reset()
	commands.clear()
	if _living_party().is_empty():
		_retreat_to_village("戦える仲間がいない。セリカ村の宿屋へ戻った。")
		return
	var foe_names := PackedStringArray()
	for key in foes:
		var species := _combatant_species(key)
		foe_names.append(_combatant_name(key))
		if monsters[species].has("bestiary") and species not in seen_species:
			seen_species.append(species)
	battle_note = "%sが現れた。" % "・".join(foe_names)
	_dispose_battle_view()
	_show_battle()
	arena.prepare(trail.level, trail.flat_position, trail.camera_yaw, party, hp, battle["kind"] == "guardian", foes)
	sound.start_battle()


func _prepare_foes(marker: Dictionary) -> void:
	foes.clear()
	var records: Array = [marker]
	records.append_array(marker.get("companions", []))
	for i in mini(3, records.size()):
		var record: Dictionary = records[i]
		var key := ENEMY_SLOT if i == 0 else "<enemy%d>" % (i + 1)
		foes[key] = {"data": record, "hp": 0, "max_hp": 0}
		var maximum := _enemy_stat("hp", key)
		foes[key]["hp"] = maximum
		foes[key]["max_hp"] = maximum


func _living_foes() -> Array[String]:
	var alive: Array[String] = []
	for id in foes:
		if foes[id]["hp"] > 0:
			alive.append(id)
	return alive


func _choose_foe(id := "") -> String:
	var alive := _living_foes()
	return id if id in alive else (alive[0] if not alive.is_empty() else "")


func _foe_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for id in foes:
		rows.append({"name": _combatant_name(id), "defeated": _combatant_hp(id) == 0, "status": " ".join(effects.labels(id))})
	return rows


func _multi_target(action: Command) -> bool:
	return action in [Command.DAZZLE, Command.COOL_BREATH, Command.HYADARUKO]


func _order_foe(action: Command) -> void:
	if _next_member().is_empty():
		return
	foe_technique = action
	_show_battle_menu(BattleMenu.FOE_TARGET)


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
	if not is_instance_valid(battle_layer):
		page = Page.BATTLE
		_clear_panel()
		field_hud.hide()
		field_hud.set_menu_open(false)
		trail_controls.reset()
		trail_controls.hide()
		trail_view.show()
		trail.show_battle_formation()
		_refresh_status()
		panel = PanelContainer.new()
		panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		stack.add_child(panel)
		panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		battle_layer = Control.new()
		battle_layer.clip_contents = true
		battle_layer.gui_input.connect(_battle_camera_input)
		panel.add_child(battle_layer)
		_build_battle_ui()
		_refresh_layout()
		arena = BattleArena.new()
		arena.cue_requested.connect(sound.cue)
		arena.spell_started.connect(func(spell: String):
			guide_line.text = "%sを となえた！" % spell
		)
		arena.scout_hit.connect(func(chance: float, _hit: int, _total: int):
			battle_hud.show_scout_hit(chance)
		)
		trail.add_child(arena)
	elif is_instance_valid(battle_hud):
		battle_hud.hide()
		battle_hud.queue_free()

	battle_hud = BattleHUD.new()
	battle_hud.scout_tick.connect(func(pitch: float): sound.cue("scout_tick", pitch))
	battle_hud_slot.add_child(battle_hud)
	battle_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var member := _next_member() if not battle_done else ""
	var allies: Array[Dictionary] = []
	for id in party:
		allies.append({
			"name": _name_of(id), "level": _level(id), "portrait": _texture_of(id),
			"hp": hp[id], "max_hp": _max_hp(id), "mp": mp[id], "max_mp": _stat(id, "mp"),
			"status": " ".join(effects.labels(id)),
			"selected": id == member and battle_menu in [BattleMenu.ORDERS, BattleMenu.ALLY_TARGET, BattleMenu.FOE_TARGET],
		})
	var title := "番人戦" if battle["kind"] == "guardian" else "野生戦"
	var prompt := "戦闘結果" if battle_done else _battle_prompt(member)
	if recruit_step == RecruitStep.JOINED:
		prompt = "スカウト成功"
	elif recruit_step == RecruitStep.NAME_CHOICE:
		prompt = "名前をつける"
	battle_hud.build(title, battle_turn, _foe_rows(), allies, prompt, battle_done, battle_menu == BattleMenu.PARTY and not battle_done)
	guide_line.text = battle_note
	if not battle_done and battle_menu in [BattleMenu.ITEM_TARGET, BattleMenu.ITEM_FOE]:
		battle_hud.item_readout(ItemCatalog.icon(selected_battle_item), ItemCatalog.effect_text(selected_battle_item))
		guide_line.text = "%s。%s" % [ItemCatalog.effect_text(selected_battle_item), ItemCatalog.ITEMS[selected_battle_item]["description"]]
	if battle_done:
		_build_battle_result_actions()
	else:
		_build_battle_actions(member)
	battle_hud.focus_commands()
	if not battle_done and battle_menu == BattleMenu.ITEM_LIST:
		battle_hud.set_list_offset(_inventory_scroll)


func _build_battle_ui() -> void:
	battle_ui = VBoxContainer.new()
	battle_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	battle_ui.add_theme_constant_override("separation", 0)
	battle_layer.add_child(battle_ui)
	battle_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	battle_hud_slot = Control.new()
	battle_hud_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	battle_hud_slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	battle_ui.add_child(battle_hud_slot)

	var message_margin := MarginContainer.new()
	message_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	message_margin.add_theme_constant_override("margin_left", 25)
	message_margin.add_theme_constant_override("margin_right", 25)
	battle_ui.add_child(message_margin)
	message_window.reparent(message_margin, false)


func _build_battle_result_actions() -> void:
	match recruit_step:
		RecruitStep.JOINED:
			battle_hud.command("つぎへ", "名前の設定へ", "confirm", _prompt_recruit_name, true)
		RecruitStep.NAME_CHOICE:
			battle_hud.command("はい", "名前を入力する", "confirm", _enter_recruit_name, true)
			battle_hud.command("いいえ", "%sのまま進む" % _default_name(recruited_member), "leave", _complete_recruitment.bind(""))
		_:
			battle_hud.command("探索に戻る", "フィールドへ", "leave", _show_field, true)


func _battle_prompt(member: String) -> String:
	match battle_menu:
		BattleMenu.ORDERS:
			return "%sに指示" % _name_of(member)
		BattleMenu.ALLY_TARGET:
			return "%sの対象を選ぶ" % COMMAND_NAMES[ally_technique]
		BattleMenu.FOE_TARGET:
			return "%sの対象を選ぶ" % COMMAND_NAMES[foe_technique]
		BattleMenu.REVIEW:
			return "指示を確認"
		BattleMenu.TACTIC_PICK:
			return "作戦を変える仲間"
		BattleMenu.TACTICS:
			return "%sの作戦" % _name_of(battle_selection)
		BattleMenu.TECH_FREQUENCY:
			return "%sの使用特技設定" % _name_of(battle_selection)
		BattleMenu.DETAILS:
			return "モンスター詳細"
		BattleMenu.COMBATANT:
			return _combatant_name(battle_selection)
		BattleMenu.RETREAT:
			return "戦闘からにげる？"
		BattleMenu.ITEM_LIST:
			return "どうぐ"
		BattleMenu.ITEM_TARGET, BattleMenu.ITEM_FOE:
			return "%sを使う相手" % ItemCatalog.ITEMS[selected_battle_item]["name"]
		BattleMenu.SWAP_PICK:
			return "交代する仲間"
		BattleMenu.SWAP:
			return "%sと交代する控え" % _name_of(battle_selection)
		BattleMenu.SCOUT:
			return "スカウトする？"
	return "行動を選ぶ"


func _build_battle_actions(member: String) -> void:
	match battle_menu:
		BattleMenu.PARTY:
			battle_hud.command("たたかう", "仲間ごとの作戦で行動", "attack", _attack_together, true)
			battle_hud.command("めいれい", "仲間に行動を指定", "orders", _open_orders)
			battle_hud.command("どうぐ", "道具を使う", "fruit", _open_battle_items)
			battle_hud.command("さくせん", "仲間ごとの作戦", "tactic", _show_battle_menu.bind(BattleMenu.TACTIC_PICK))
			battle_hud.command("スカウト", "野生のまものを誘う", "recruit", _show_battle_menu.bind(BattleMenu.SCOUT), false, _can_scout())
			battle_hud.shortcut("モンスター詳細", _show_battle_menu.bind(BattleMenu.DETAILS))
			battle_hud.shortcut("いれかえ", _show_battle_menu.bind(BattleMenu.SWAP_PICK), not _battle_reserves().is_empty())
			battle_hud.shortcut("にげる", _show_battle_menu.bind(BattleMenu.RETREAT))
			battle_hud.quick_toggle("速度 ×%d" % battle_speed, _toggle_battle_speed)
			battle_hud.quick_toggle("おまかせ %s" % ("ON" if battle_auto else "OFF"), _toggle_battle_auto)
		BattleMenu.ORDERS:
			battle_hud.command("攻撃", "敵を攻撃", "attack", _order_foe.bind(Command.ATTACK), true)
			battle_hud.command("ぼうぎょ", "受けるダメージを軽減", "guard", _queue_command.bind(Command.GUARD))
			for action in COMMAND_TECHNIQUE:
				if _knows_spell(member, COMMAND_TECHNIQUE[action]):
					_add_technique_action(action, member)
			battle_hud.footer("戻る", _back_one_order)
		BattleMenu.SWAP_PICK:
			for ally in party:
				battle_hud.command(_name_of(ally), _combatant_summary(ally), "orders", _choose_battle_member.bind(ally, BattleMenu.SWAP))
			battle_hud.footer("戻る", _show_battle_menu.bind(BattleMenu.PARTY))
		BattleMenu.SWAP:
			for reserve in _battle_reserves():
				battle_hud.command(_name_of(reserve), "HP %d / %d" % [hp[reserve], _max_hp(reserve)], "orders", _swap_fighter.bind(battle_selection, reserve))
			battle_hud.footer("戻る", _show_battle_menu.bind(BattleMenu.SWAP_PICK))
		BattleMenu.FOE_TARGET:
			if _multi_target(foe_technique):
				for id in _living_foes():
					battle_hud.readout("%s   %s" % [_combatant_name(id), _target_hint(foe_technique, id)])
				battle_hud.command("敵全体", "この特技を選ぶ", "attack", _queue_command.bind(foe_technique), true)
			else:
				for id in _living_foes():
					battle_hud.command(_combatant_name(id), _target_hint(foe_technique, id), "attack", _queue_command.bind(foe_technique, "", id))
			battle_hud.footer("戻る", _show_battle_menu.bind(BattleMenu.ORDERS))
		BattleMenu.ALLY_TARGET:
			var kind: String = MonsterTraining.TECHNIQUES[COMMAND_TECHNIQUE[ally_technique]]["kind"]
			for ally in party:
				var eligible: bool = _can_heal(ally) if kind == "heal" else hp[ally] > 0
				battle_hud.command(_name_of(ally), "HP %d / %d" % [hp[ally], _max_hp(ally)], "heal",
					_queue_command.bind(ally_technique, ally), eligible, eligible)
			battle_hud.footer("戻る", _show_battle_menu.bind(BattleMenu.ORDERS))
		BattleMenu.REVIEW:
			guide_line.text = _orders_summary()
			battle_hud.command("実行", "この指示で戦う", "confirm", _execute_orders, true)
			battle_hud.command("指示を変更", "最後の仲間から選び直す", "orders", _back_one_order)
			battle_hud.footer("戻る", _close_orders)
		BattleMenu.TACTIC_PICK:
			for ally in party:
				battle_hud.command(_name_of(ally), TACTIC_NAMES[_tactic_for(ally)], "tactic", _choose_battle_member.bind(ally, BattleMenu.TACTICS))
			battle_hud.footer("戻る", _show_battle_menu.bind(BattleMenu.PARTY))
		BattleMenu.TACTICS:
			for option in TACTIC_NAMES:
				battle_hud.command(TACTIC_NAMES[option], TACTIC_HINTS[option], "tactic",
					_select_tactic.bind(option), _tactic_for(battle_selection) == option)
			battle_hud.command("使用特技設定", "特技ごとの使用頻度", "skill", _show_battle_menu.bind(BattleMenu.TECH_FREQUENCY))
			battle_hud.footer("戻る", _show_battle_menu.bind(BattleMenu.TACTIC_PICK))
		BattleMenu.TECH_FREQUENCY:
			for action in COMMAND_TECHNIQUE:
				var key: String = COMMAND_TECHNIQUE[action]
				if _knows_spell(battle_selection, key):
					var value := _technique_frequency(battle_selection, key)
					battle_hud.command("%s  %s" % [["×", "○", "◎"][value], COMMAND_NAMES[action]], ["使わない", "ふつう", "優先"][value], "skill", _cycle_technique.bind(key), value == 2)
			battle_hud.footer("戻る", _show_battle_menu.bind(BattleMenu.TACTICS))
		BattleMenu.DETAILS:
			for ally in party:
				battle_hud.command("味方  " + _name_of(ally), _combatant_summary(ally), "orders", _choose_battle_member.bind(ally, BattleMenu.COMBATANT))
			for foe in foes:
				battle_hud.command("敵  " + _combatant_name(foe), _combatant_summary(foe), "attack", _choose_battle_member.bind(foe, BattleMenu.COMBATANT))
			battle_hud.footer("戻る", _show_battle_menu.bind(BattleMenu.PARTY))
		BattleMenu.COMBATANT:
			battle_hud.readout(_combatant_summary(battle_selection))
			if not foes.has(battle_selection):
				var stats := PackedStringArray()
				for key in BattleEffects.STATS:
					stats.append("%s %d" % [BattleEffects.STATS[key], _battle_stat(battle_selection, key)])
				battle_hud.readout("   ".join(stats))
				battle_hud.readout("作戦  " + TACTIC_NAMES[_tactic_for(battle_selection)])
			var labels := effects.labels(battle_selection)
			battle_hud.readout("状態変化  " + ("なし" if labels.is_empty() else "・".join(labels)))
			battle_hud.footer("戻る", _show_battle_menu.bind(BattleMenu.DETAILS))
		BattleMenu.RETREAT:
			battle_hud.command("にげる", "フィールドへ", "leave", _escape_battle, true)
			battle_hud.footer("戻る", _show_battle_menu.bind(BattleMenu.PARTY))
		BattleMenu.ITEM_LIST:
			_build_battle_inventory()
		BattleMenu.ITEM_TARGET:
			for ally in party:
				var enabled := _can_receive_item(selected_battle_item, ally)
				battle_hud.command(_name_of(ally), _combatant_summary(ally), "heal",
					_use_battle_item.bind(ally), enabled, enabled)
			battle_hud.footer("戻る", _show_battle_menu.bind(BattleMenu.ITEM_LIST))
		BattleMenu.ITEM_FOE:
			var bait: bool = ItemCatalog.ITEMS[selected_battle_item]["kind"] == "bait"
			var targets := _scoutable_foes() if bait else _living_foes()
			for id in targets:
				var use := _offer_scout_meat.bind(id, selected_battle_item) if bait else _use_battle_item.bind("", id)
				var enabled := not bait or _can_feed_foe(id)
				var hint := _combatant_summary(id) if enabled else "これ以上は食べられない"
				battle_hud.command(_combatant_name(id), hint, "fruit" if bait else "skill", use, false, enabled)
			battle_hud.footer("戻る", _show_battle_menu.bind(BattleMenu.ITEM_LIST))
		BattleMenu.SCOUT:
			var candidates := _scoutable_foes()
			for id in candidates:
				var label := "スカウトする" if candidates.size() == 1 else _combatant_name(id)
				battle_hud.command(label, "味方で仕掛ける", "recruit", _try_scout.bind(id), candidates.size() == 1)
			battle_hud.footer("戻る", _show_battle_menu.bind(BattleMenu.PARTY))


func _combatant_summary(id: String) -> String:
	if foes.has(id):
		return "戦闘不能" if _combatant_hp(id) == 0 else " ".join(effects.labels(id))
	return "Lv.%d    HP %d/%d    MP %d/%d" % [_level(id), hp[id], _max_hp(id), mp[id], _stat(id, "mp")]


func _target_hint(action: Command, id: String) -> String:
	var key: String = COMMAND_TECHNIQUE.get(action, "")
	var info: Dictionary = MonsterTraining.TECHNIQUES.get(key, {})
	var attribute: String = info.get("element", "")
	if key in BattleEffects.AILMENT_MOVES:
		var ailment: String = BattleEffects.AILMENT_MOVES[key]["effect"]
		attribute = BattleEffects.AILMENTS[ailment]["resistance"]
	if attribute.is_empty():
		return _combatant_summary(id)
	var value := _combatant_resistance(id, attribute)
	var grade := "普通"
	if value < 0:
		grade = "弱点"
	elif value >= 100:
		grade = "無効"
	elif value >= 50:
		grade = "激減"
	elif value > 0:
		grade = "軽減"
	return "%s %s (%+d)" % [attribute, grade, value]


func _choose_battle_member(id: String, next_menu: BattleMenu) -> void:
	battle_selection = id
	_show_battle_menu(next_menu)


func _add_technique_action(action: Command, member: String) -> void:
	var info: Dictionary = MonsterTraining.TECHNIQUES.get(COMMAND_TECHNIQUE.get(action, ""), {})
	var cost := _command_cost(member, action)
	var blocked := effects.blocked(member, _technique_channel(COMMAND_TECHNIQUE.get(action, "")))
	var enabled: bool = mp[member] >= cost and not blocked
	var hint: String = "封じ" if blocked else (info.get("hint", "攻撃を強化") if enabled else "MP不足")
	var kind: String = info.get("kind", "damage")
	var effect := _order_foe.bind(action)
	if kind == "heal" or kind == "speed":
		effect = _choose_ally_technique.bind(action)
		if enabled and kind == "heal" and _healable_allies().is_empty():
			hint = "回復対象なし"
			enabled = false
	elif enabled:
		var targets := _living_foes()
		if not targets.is_empty() and (targets.size() == 1 or _multi_target(action)):
			var matchup := _target_hint(action, targets[0])
			if not matchup.begins_with("HP"):
				hint = matchup
	battle_hud.command(COMMAND_NAMES[action], "MP %d  %s" % [cost, hint], info.get("icon", "attack"), effect, false, enabled)


func _choose_ally_technique(action: Command) -> void:
	ally_technique = action
	_show_battle_menu(BattleMenu.ALLY_TARGET)


func _command_cost(member: String, action: Command) -> int:
	var name: String = COMMAND_TECHNIQUE.get(action, "")
	var info: Dictionary = MonsterTraining.TECHNIQUES.get(name, {})
	var cost := int(info.get("mp", 3 if action == Command.SKILL else 0))
	if MonsterTraining.has_mastery(_species_of(member), info.get("element", "")):
		cost = ceili(cost / 2.0)
	if MonsterTraining.bonus(training.get(member, {}), "half_mp") > 0:
		cost = ceili(cost / 2.0)
	return cost


func _select_tactic(option: Tactic) -> void:
	if battle_menu != BattleMenu.TACTICS or resolving or battle_done:
		return
	member_tactics[battle_selection] = option
	_show_battle_menu(BattleMenu.TACTIC_PICK)


func _tactic_for(member: String) -> int:
	return int(member_tactics.get(member, tactic))


func _technique_frequency(member: String, key: String) -> int:
	var rules: Dictionary = technique_preferences.get(member, {})
	return int(rules.get(key, 1))


func _cycle_technique(key: String) -> void:
	var rules: Dictionary = technique_preferences.get(battle_selection, {})
	rules[key] = (_technique_frequency(battle_selection, key) + 1) % 3
	technique_preferences[battle_selection] = rules
	_show_battle_menu(BattleMenu.TECH_FREQUENCY)


func _toggle_battle_speed() -> void:
	battle_speed = 2 if battle_speed == 1 else 1
	_show_battle_menu(BattleMenu.PARTY)


func _toggle_battle_auto() -> void:
	battle_auto = not battle_auto
	_show_battle_menu(BattleMenu.PARTY)



func _run_auto_battle() -> void:
	var current_hud := battle_hud
	await get_tree().create_timer(0.72).timeout
	if battle_auto and page == Page.BATTLE and not entering_battle and not battle_done and not resolving and battle_menu == BattleMenu.PARTY and is_instance_valid(current_hud) and current_hud == battle_hud:
		_attack_together()



func _orders_summary() -> String:
	var lines: Array[String] = []
	for id in _living_party():
		var order: Dictionary = commands[id]
		var label: String = COMMAND_NAMES[order["action"]]
		var target: String = order.get("ally", "")
		if target.is_empty():
			target = order.get("foe", "")
		if not target.is_empty():
			label += " → " + _combatant_name(target)
		lines.append("%s　%s" % [_name_of(id), label])
	return "   /   ".join(lines)


func _show_battle_menu(next_menu: BattleMenu) -> void:
	if page != Page.BATTLE or battle_done or resolving:
		return
	sound.cue("select")
	_battle_drag = NO_BATTLE_DRAG
	battle_menu = next_menu
	_show_battle()
	if battle_auto and next_menu == BattleMenu.PARTY:
		_run_auto_battle()


func _knows_spell(id: String, spell: String) -> bool:
	if training.has(id):
		return spell in MonsterTraining.unlocked_techniques(training[id])
	return spell in monsters[_species_of(id)].get("spells", [])


func _can_heal(id: String) -> bool:
	return id in party and hp.get(id, 0) > 0 and hp[id] < _max_hp(id)


func _healable_allies() -> Array[String]:
	var targets: Array[String] = []
	for ally in party:
		if _can_heal(ally):
			targets.append(ally)
	return targets


func _open_orders() -> void:
	commands.clear()
	_show_battle_menu(BattleMenu.ORDERS)


func _back_one_order() -> void:
	if commands.is_empty():
		_close_orders()
	else:
		var previous: String = commands.keys().back()
		commands.erase(previous)
		_show_battle_menu(BattleMenu.ORDERS)


func _close_orders() -> void:
	commands.clear()
	_show_battle_menu(BattleMenu.PARTY)


func _attack_together() -> void:
	if page != Page.BATTLE or resolving or battle_done:
		return
	commands.clear()
	for member in _living_party():
		commands[member] = _automatic_order(member)
	_execute_orders()


func _automatic_order(member: String) -> Dictionary:
	var strategy := _tactic_for(member)
	if strategy == Tactic.RECOVERY:
		var weakest := ""
		var lowest_ratio := 0.68
		for ally in _healable_allies():
			var ratio := float(hp[ally]) / _max_hp(ally)
			if ratio <= lowest_ratio:
				weakest = ally
				lowest_ratio = ratio
		if not weakest.is_empty():
			var healing := _automatic_technique(member, [Command.BEHOIMI, Command.HOIMI])
			if healing != Command.ATTACK:
				return {"action": healing, "ally": weakest}
	if strategy == Tactic.WEAKEN:
		var debuff := _automatic_technique(member, [Command.RARIHO, Command.DAZZLE])
		if debuff != Command.ATTACK:
			var key: String = COMMAND_TECHNIQUE[debuff]
			var ailment: String = BattleEffects.AILMENT_MOVES[key]["effect"]
			for target in _living_foes():
				if not effects.has(target, ailment):
					return {"action": debuff, "foe": target}
	if strategy == Tactic.SUPPORT and _automatic_technique(member, [Command.PIORA]) == Command.PIORA:
		for ally in _living_party():
			if _battle_stat(ally, "agility") <= _stat(ally, "agility"):
				return {"action": Command.PIORA, "ally": ally}
	if strategy == Tactic.MAGIC:
		var attack := _automatic_technique(member, [Command.HYADARUKO, Command.COOL_BREATH, Command.DEIN, Command.HYADO, Command.MERA, Command.ICE_SLASH, Command.SNOWBALL, Command.SLIME_STRIKE])
		if attack != Command.ATTACK:
			return {"action": attack}
	return {"action": Command.ATTACK}


func _automatic_technique(member: String, choices: Array) -> Command:
	var best := Command.ATTACK
	var priority := 0
	for action in choices:
		var key: String = COMMAND_TECHNIQUE[action]
		var frequency := _technique_frequency(member, key)
		if frequency > priority and _knows_spell(member, key) and mp[member] >= _command_cost(member, action) and not effects.blocked(member, _technique_channel(key)):
			best = action
			priority = frequency
	return best


func _execute_orders() -> void:
	if page != Page.BATTLE or resolving or battle_done or commands.is_empty() or not _next_member().is_empty():
		return
	sound.cue("select")
	_resolve_turn()


func _battle_camera_input(event: InputEvent) -> void:
	if entering_battle or resolving or battle_menu != BattleMenu.PARTY or battle_done or not is_instance_valid(arena):
		_battle_drag = NO_BATTLE_DRAG
		return
	# Native touch owns the drag; the emulated mouse is for GUI buttons.
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch:
		_update_battle_drag(event.index, event.pressed and not event.canceled)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_update_battle_drag(BATTLE_MOUSE_DRAG, event.pressed and not event.canceled)
	elif event is InputEventScreenDrag and _battle_drag == event.index:
		arena.orbit_camera(event.relative, trail.invert_vertical)
		battle_layer.accept_event()
	elif event is InputEventMouseMotion and _battle_drag == BATTLE_MOUSE_DRAG:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			arena.orbit_camera(event.relative, trail.invert_vertical)
			battle_layer.accept_event()
		else:
			_battle_drag = NO_BATTLE_DRAG


func _update_battle_drag(pointer: int, pressed: bool) -> void:
	if pressed and _battle_drag == NO_BATTLE_DRAG:
		_battle_drag = pointer
		battle_layer.accept_event()
	elif not pressed and _battle_drag == pointer:
		_battle_drag = NO_BATTLE_DRAG
		battle_layer.accept_event()


func _dispose_battle_view() -> void:
	Engine.time_scale = 1.0
	_battle_drag = NO_BATTLE_DRAG
	if is_instance_valid(battle_ui):
		message_window.reparent(shell, false)
	battle_ui = null
	battle_hud_slot = null
	if is_instance_valid(arena):
		arena.hide()
		arena.process_mode = Node.PROCESS_MODE_DISABLED
		arena.queue_free()
		trail.restore_field_view()
	battle_layer = null
	battle_hud = null
	arena = null


func _escape_battle() -> void:
	if page != Page.BATTLE or resolving or battle_done:
		return
	sound.cue("select")
	var fastest := 1
	for id in _living_party():
		if effects.control(id).is_empty():
			fastest = maxi(fastest, _battle_stat(id, "agility"))
	var pursuer := 0
	for id in _living_foes():
		if effects.control(id).is_empty():
			pursuer = maxi(pursuer, _battle_stat(id, "agility"))
	var chance := clampf(0.75 * fastest / maxi(1, pursuer), 0.32, 0.94)
	if pursuer > 0 and battle_rng.randf() >= chance:
		resolving = true
		battle_hud.show_action()
		await _enemy_reply("逃げ切れなかった。")
		return
	trail.finish_encounter("fled")
	_show_field("追ってきたまものから離れた。 " + _save_feedback())


func _queue_command(action: Command, ally := "", foe := "") -> void:
	if page != Page.BATTLE or battle_done or resolving:
		return
	var member := _next_member()
	if member.is_empty():
		return
	if mp[member] < _command_cost(member, action):
		return
	if COMMAND_TECHNIQUE.has(action):
		var key: String = COMMAND_TECHNIQUE[action]
		if not _knows_spell(member, key) or effects.blocked(member, _technique_channel(key)):
			return
		var kind: String = MonsterTraining.TECHNIQUES[key]["kind"]
		if kind == "heal" and not _can_heal(ally):
			return
		if kind == "speed" and ally not in _living_party():
			return
	sound.cue("select")
	commands[member] = {"action": action, "ally": ally, "foe": foe}
	battle_menu = BattleMenu.REVIEW if _next_member().is_empty() else BattleMenu.ORDERS
	_show_battle()


func _initiative() -> Array[String]:
	var order := _living_party()
	var enemies := _living_foes()
	order.append_array(enemies)
	order.sort_custom(func(left: String, right: String):
		var left_speed := _battle_stat(left, "agility")
		var right_speed := _battle_stat(right, "agility")
		if left_speed == right_speed:
			var left_position := party.size() + enemies.find(left) if foes.has(left) else party.find(left)
			var right_position := party.size() + enemies.find(right) if foes.has(right) else party.find(right)
			return left_position < right_position
		return left_speed > right_speed
	)
	return order


func _resolve_turn() -> void:
	Engine.time_scale = battle_speed
	resolving = true
	battle_hud.show_action()
	guide_line.text = _orders_summary()
	var events: Array[Dictionary] = []
	var log_lines: Array[String] = []
	for member in _initiative():
		if _living_foes().is_empty() or _living_party().is_empty():
			break
		if _combatant_hp(member) > 0:
			_take_turn(member, events, log_lines)
	if not events.is_empty():
		await arena.present_turn(events)
	_complete_turn(log_lines)


func _complete_turn(log_lines: Array[String]) -> void:
	Engine.time_scale = 1.0
	var action_log := " ".join(log_lines)
	if _living_foes().is_empty():
		resolving = false
		_finish_battle(false, action_log)
		return
	if _living_party().is_empty():
		var reserves := _battle_reserves()
		if reserves.is_empty():
			resolving = false
			_retreat_to_village("全員が倒れた。セリカ村の宿屋で手当てを受けた。")
			return
		var standby_note := "控えの仲間が戦闘に出た。"
		guide_line.text = standby_note
		for slot in mini(party.size(), reserves.size()):
			await _replace_battle_member(slot, reserves[slot])
		action_log = (action_log + " " + standby_note).strip_edges()
	resolving = false
	battle_note = action_log if not action_log.is_empty() else "仲間たちは身を守った。"
	commands.clear()
	battle_menu = BattleMenu.PARTY
	battle_turn += 1
	_show_battle()
	if battle_auto:
		_run_auto_battle()


func _take_turn(member: String, events: Array[Dictionary], log_lines: Array[String]) -> void:
	var effect := effects.control(member)
	var message: String = {
		"sleep": "眠っている。", "paralyze": "マヒで動けない。", "rest": "ひるんで動けない。",
	}.get(effect, "")
	if not message.is_empty():
		log_lines.append(_combatant_name(member) + "は" + message)
		events.append({"notice_target": member, "text": BattleEffects.AILMENTS[effect]["label"], "ailment": effect})
	elif effect == "confuse":
		_confused_turn(member, events, log_lines)
	elif foes.has(member):
		_enemy_turn(events, log_lines, member)
	else:
		_ally_turn(member, events, log_lines)
		_recover_after_action(member, events, log_lines)
	if _combatant_hp(member) > 0:
		_apply_poison(member, events, log_lines)
		if _combatant_hp(member) > 0:
			var recovered := effects.tick(member)
			if not recovered.is_empty():
				_status_event(member, events)
				log_lines.append("%sの%sが切れた。" % [_combatant_name(member), "・".join(recovered)])


func _confused_turn(member: String, events: Array[Dictionary], log_lines: Array[String]) -> void:
	var allies := _living_party()
	var enraged := MonsterTraining.has_trait(_combatant_species(member), "berserker", _combatant_level(member))
	var enemies := _living_foes()
	var opposing := allies if foes.has(member) else enemies
	var possible := opposing if enraged else allies + enemies
	var target: String = possible[battle_rng.randi_range(0, possible.size() - 1)]
	var attack := _battle_stat(member, "attack")
	var damage := attack if enraged else _physical_damage(attack, _battle_stat(target, "defense"))
	log_lines.append("%sは混乱している。" % _combatant_name(member))
	if enraged:
		log_lines.append("きょうせんし！ 会心のいちげき！")
	_damage_combatant(member, target, damage, events, log_lines, {"physical": true, "skill": enraged})


func _apply_poison(member: String, events: Array[Dictionary], log_lines: Array[String]) -> void:
	var fraction := 0.16 if effects.has(member, "venom") else (0.08 if effects.has(member, "poison") else 0.0)
	if fraction <= 0.0:
		return
	var maximum := int(foes[member]["max_hp"]) if foes.has(member) else _max_hp(member)
	var damage := maxi(1, roundi(maximum * fraction))
	_set_combatant_hp(member, maxi(0, _combatant_hp(member) - damage))
	events.append({"notice_target": member, "text": "毒 %d" % damage, "damage": damage, "down": _combatant_hp(member) == 0})
	log_lines.append("%sは毒で%dダメージを受けた。" % [_combatant_name(member), damage])
	if _combatant_hp(member) == 0:
		effects.clear(member)
		_status_event(member, events)


func _combatant_hp(member: String) -> int:
	return int(foes[member]["hp"]) if foes.has(member) else int(hp[member])


func _set_combatant_hp(member: String, value: int) -> void:
	if foes.has(member):
		foes[member]["hp"] = value
	else:
		hp[member] = value


func _combatant_species(member: String) -> String:
	return foes[member]["data"]["species"] if foes.has(member) else _species_of(member)


func _combatant_level(member: String) -> int:
	return int(foes[member]["data"].get("level", 1)) if foes.has(member) else _level(member)


func _combatant_name(member: String) -> String:
	if not foes.has(member):
		return _name_of(member)
	var title := _species_name(_combatant_species(member))
	return title + " " + ["A", "B", "C"][foes.keys().find(member)] if foes.size() > 1 else title


func _combatant_resistance(member: String, key: String) -> int:
	return MonsterTraining.resistance(_combatant_species(member), key) if foes.has(member) else _resistance(member, key)


func _battle_stat(member: String, key: String) -> int:
	var value := _enemy_stat(key, member) if foes.has(member) else _stat(member, key)
	return effects.modified_stat(member, key, value)


func _status_event(member: String, events: Array[Dictionary]) -> void:
	events.append({"status_target": member, "status": effects.labels(member),
		"pose": effects.control(member), "visuals": effects.visuals(member)})


func _damage_combatant(attacker: String, target: String, damage: int, events: Array[Dictionary], log_lines: Array[String], presentation: Dictionary) -> void:
	var event := presentation.duplicate()
	event["actor"] = attacker
	event["target"] = target
	if event.get("physical", false):
		var dodges := MonsterTraining.has_trait(_combatant_species(target), "dodge", _combatant_level(target))
		if (effects.has(attacker, "blind") and battle_rng.randf() < 0.5) or (dodges and battle_rng.randf() < 0.12):
			event["damage"] = 0
			event["miss"] = true
			event["spell"] = ""
			events.append(event)
			log_lines.append("%sの攻撃は外れた。" % _combatant_name(attacker))
			return
	if not foes.has(target) and effects.control(target).is_empty() and commands.get(target, {}).get("action") == Command.GUARD:
		damage = ceili(damage / 2.0)
	_set_combatant_hp(target, maxi(0, _combatant_hp(target) - damage))
	event["damage"] = damage
	event["down"] = _combatant_hp(target) == 0
	events.append(event)
	log_lines.append("%sに%dダメージ。" % [_combatant_name(target), damage])
	if event["down"]:
		effects.clear(target)
		_status_event(target, events)


func _status_move(actor: String, target: String, move: String, events: Array[Dictionary], log_lines: Array[String], item := false) -> void:
	var info: Dictionary = BattleEffects.AILMENT_MOVES[move]
	var label: String = info["name"]
	var effect: String = info["effect"]
	var success := false
	var channel: String = info["channel"]
	var blocked := not item and effects.blocked(actor, channel)
	if not blocked:
		var rules: Dictionary = BattleEffects.AILMENTS[effect]
		var chance := 0.75 if item else float(info["chance"])
		if move == "rariho" and not item:
			chance += 0.2 * clampf(float(_battle_stat(actor, "wisdom")) / 310.0, 0.0, 1.0)
		var resistance := _combatant_resistance(target, rules["resistance"])
		success = battle_rng.randf() < clampf(chance * (1.0 - resistance / 100.0), 0.0, 1.0)
		if success:
			var duration: Vector2i = rules["duration"]
			effects.apply(target, effect, battle_rng.randi_range(duration.x, duration.y))
			log_lines.append("%sは%sになった。" % [_combatant_name(target), rules["label"]])
	if blocked:
		log_lines.append("%sは%sを使えない。" % [_combatant_name(actor), label])
		events.append({"notice_target": actor, "text": "封じ"})
		return
	if not success:
		log_lines.append("%sは効かなかった。" % label)
	events.append({"actor": actor, "target": target, "effect_name": label, "landed": success, "item": item, "ailment": effect})
	if success:
		_status_event(target, events)


func _stage_move(actor: String, target: String, move: String, events: Array[Dictionary], log_lines: Array[String], item := false) -> void:
	var info: Dictionary = BattleEffects.STAGE_MOVES[move]
	var boost: int = info["step"]
	var chance: float = info["chance"]
	if boost < 0:
		chance *= 1.0 - _combatant_resistance(target, "弱体化") / 100.0
	var success := boost > 0 or battle_rng.randf() < clampf(chance, 0.0, 1.0)
	events.append({"actor": actor, "target": target, "effect_name": info["name"], "landed": success, "positive": boost > 0, "item": item})
	if success:
		var duration: Vector2i = info.get("duration", Vector2i(4, 7))
		effects.change_stage(target, info["stat"], boost, battle_rng.randi_range(duration.x, duration.y))
		_status_event(target, events)
		log_lines.append("%sの%sが変化した。" % [_combatant_name(target), BattleEffects.STATS[info["stat"]]])
	else:
		log_lines.append("%sは効かなかった。" % info["name"])


func _enemy_turn(events: Array[Dictionary], log_lines: Array[String], actor := ENEMY_SLOT) -> void:
	var targets := _living_party()
	var target := targets[(battle_turn - 1) % targets.size()]
	var plan: Dictionary = foes[actor]["data"]
	var moves: Array = plan.get("moves", [])
	var interval := maxi(2, int(plan.get("move_interval", 3)))
	if not moves.is_empty() and battle_turn % interval == 0:
		var index := floori(float(battle_turn) / interval) - 1
		var move: String = moves[index % moves.size()]
		if BattleEffects.AILMENT_MOVES.has(move):
			_status_move(actor, target, move, events, log_lines)
			return
		if BattleEffects.STAGE_MOVES.has(move):
			var recipient := actor if int(BattleEffects.STAGE_MOVES[move]["step"]) > 0 else target
			_stage_move(actor, recipient, move, events, log_lines)
			return
		if move == "mp_drain" or move == "instant":
			_enemy_special(actor, target, move, events, log_lines)
			return
	var damage := _physical_damage(_battle_stat(actor, "attack"), _battle_stat(target, "defense"))
	var spell := ""
	if plan.get("element") == "water":
		damage = _resisted_damage(roundi(_battle_stat(actor, "attack") * 0.70), _combatant_resistance(target, "水"))
		spell = "water"
		log_lines.append("水辺の番人が水しぶきを放った。")
	_damage_combatant(actor, target, damage, events, log_lines, {"spell": spell, "physical": spell.is_empty()})


func _enemy_special(actor: String, target: String, move: String, events: Array[Dictionary], log_lines: Array[String]) -> void:
	var instant := move == "instant"
	var label := "ザキ" if instant else "マホトラ"
	if effects.blocked(actor, "spell"):
		events.append({"notice_target": actor, "text": "封じ"})
		log_lines.append("相手は%sを唱えられない。" % label)
		return
	var chance := 0.30 if instant else 0.85
	var resistance := _combatant_resistance(target, "即死" if instant else "MP吸収")
	var landed := battle_rng.randf() < clampf(chance * (1.0 - resistance / 100.0), 0.0, 1.0)
	events.append({"actor": actor, "target": target, "effect_name": label, "landed": landed})
	if not landed:
		log_lines.append("%sは効かなかった。" % label)
		return
	if instant:
		_set_combatant_hp(target, 0)
		effects.clear(target)
		events.append({"notice_target": target, "text": "即死", "down": true})
		_status_event(target, events)
		log_lines.append("%sは倒れた。" % _combatant_name(target))
	else:
		var amount := mini(int(mp[target]), _resisted_damage(6, resistance))
		mp[target] -= amount
		events.append({"notice_target": target, "text": "MP −%d" % amount})
		log_lines.append("%sのMPが%d減った。" % [_combatant_name(target), amount])



func _ally_turn(member: String, events: Array[Dictionary], log_lines: Array[String]) -> void:
	var order: Dictionary = commands[member]
	var action: Command = order["action"]
	if action == Command.GUARD:
		return
	var technique: String = COMMAND_TECHNIQUE.get(action, "")
	var info: Dictionary = MonsterTraining.TECHNIQUES.get(technique, {})
	var target: String = order.get("ally", "")
	if info.get("kind") == "heal" and not _can_heal(target):
		return
	if info.get("kind") == "speed" and target not in _living_party():
		return
	var channel := _technique_channel(technique)
	if effects.blocked(member, channel):
		events.append({"notice_target": member, "text": "封じ"})
		log_lines.append("%sは封じられていて%sを使えない。" % [_name_of(member), info["name"]])
		return
	mp[member] -= _command_cost(member, action)
	var wisdom := _battle_stat(member, "wisdom")
	var wisdom_ratio := clampf(float(wisdom) / 310.0, 0.0, 1.0)
	match technique:
		"hoimi", "behoimi":
			var healing := lerpf(76, 151, wisdom_ratio) if technique == "behoimi" else lerpf(28, 70, wisdom_ratio)
			var amount := mini(roundi(healing), _max_hp(target) - int(hp[target]))
			hp[target] += amount
			events.append({"from": member, "to": target, "spell": technique, "amount": amount})
			log_lines.append("%sで%sが%d回復。" % [info["name"], _name_of(target), amount])
			return
		"piora":
			_stage_move(member, target, technique, events, log_lines)
			return
	var foes_to_hit := _living_foes()
	if not _multi_target(action):
		foes_to_hit.assign([_choose_foe(order.get("foe", ""))])
	var impacts: Array[Dictionary] = []
	var status_move := technique in ["dazzle", "rariho"]
	for foe in foes_to_hit:
		if status_move:
			_status_move(member, foe, technique, impacts, log_lines)
		else:
			_deal_ally_attack(member, foe, action, technique, info, wisdom, wisdom_ratio, impacts, log_lines)
	if foes_to_hit.size() > 1:
		events.append({"area": impacts, "actor": member, "technique": technique})
	else:
		events.append_array(impacts)


func _deal_ally_attack(member: String, foe: String, action: Command, technique: String, info: Dictionary,
		wisdom: int, wisdom_ratio: float, events: Array[Dictionary], log_lines: Array[String]) -> void:
	var species := _species_of(member)
	var special := action in [Command.SKILL, Command.SLIME_STRIKE, Command.ICE_SLASH]
	var physical := technique in ["", "slime_strike", "ice_slash"]
	var spell := "" if physical else technique
	var element: String = info.get("element", "")
	var attack := _battle_stat(member, "attack")
	var damage := _physical_damage(roundi(attack * (1.42 if action == Command.SKILL else 1.0)), _battle_stat(foe, "defense"))
	var critical := false
	if physical:
		var critical_chance := 0.09 if MonsterTraining.has_trait(species, "critical", _level(member)) else 0.03
		critical = battle_rng.randf() < critical_chance
		if critical:
			damage = maxi(damage, attack)
	match technique:
		"mera", "dein":
			damage = roundi(lerpf(15, 84 if spell == "dein" else 72, wisdom_ratio))
		"hyado":
			damage = roundi(lerpf(25, 125, clampf(inverse_lerp(50.0, 499.0, wisdom), 0.0, 1.0)))
		"hyadaruko":
			damage = roundi(lerpf(40, 160, clampf(inverse_lerp(100.0, 699.0, wisdom), 0.0, 1.0)))
		"ice_slash":
			damage = roundi(damage * 1.1)
		"snowball":
			damage = battle_rng.randi_range(30, 40)
		"cool_breath":
			damage = battle_rng.randi_range(16, 22)
		"slime_strike":
			damage = roundi(damage * (2.0 if monsters[_combatant_species(foe)].get("bestiary", {}).get("family") == "スライム系" else 0.6))
	if MonsterTraining.has_mastery(species, element):
		damage = roundi(damage * 1.15)
	if MonsterTraining.has_trait(species, "large_killer", _level(member)) and foes[foe]["data"].get("size") == "L":
		damage = roundi(damage * 1.2)
	damage = _resisted_damage(damage, _combatant_resistance(foe, element))
	if critical:
		log_lines.append("会心のいちげき！")
	var label: String = info.get("name", _name_of(member) + ("の強打" if special else "の攻撃"))
	if events.is_empty():
		log_lines.append(label + "！")
	_damage_combatant(member, foe, damage, events, log_lines, {
		"spell": spell, "skill": special or critical, "element": element, "physical": physical,
	})


func _technique_channel(technique: String) -> String:
	if technique in ["hoimi", "behoimi", "mera", "dein", "piora", "hyado", "hyadaruko", "rariho"]:
		return "spell"
	return "breath" if technique == "cool_breath" else "technique"

func _resisted_damage(damage: int, resistance: int) -> int:
	if resistance >= 100:
		return 0
	return maxi(1, roundi(damage * (1.0 - resistance / 100.0)))


func _recover_after_action(member: String, events: Array[Dictionary], log_lines: Array[String]) -> void:
	var rate := MonsterTraining.bonus(training.get(member, {}), "regen")
	if rate <= 0 or hp[member] >= _max_hp(member):
		return
	var recovery := clampi(roundi(_max_hp(member) * rate / 100.0 * battle_rng.randf_range(0.9, 1.0)), 1, 200)
	var actual := mini(recovery, _max_hp(member) - int(hp[member]))
	hp[member] += actual
	events.append({"from": member, "to": member, "spell": "regen", "amount": actual})
	log_lines.append("%sが自動で%d回復。" % [_name_of(member), actual])


func _physical_damage(attack: int, defense: int) -> int:
	return maxi(1, roundi(attack * 0.95 - defense * 0.38))


func _scoutable_foes() -> Array[String]:
	if battle.get("kind") != "wild" or _scout_party().is_empty():
		return []
	return _living_foes().filter(func(id: String): return _combatant_species(id) in available_species)


func _can_scout() -> bool:
	return not _scoutable_foes().is_empty()


func _can_offer_meat() -> bool:
	return _scoutable_foes().any(_can_feed_foe)


func _can_feed_foe(foe: String) -> bool:
	return int(battle_feed_count.get(foe, 0)) < MEALS_PER_FOE and _scout_rate(foe) < 100


func _scout_party() -> Array[String]:
	return _living_party().filter(func(id: String): return effects.control(id).is_empty())


func _scout_rate(foe := "") -> int:
	if foe.is_empty():
		var candidates := _scoutable_foes()
		if candidates.is_empty():
			return 0
		foe = candidates[0]
	var maximum := int(foes[foe]["max_hp"])
	var weakness := float(maximum - _combatant_hp(foe)) / maxi(1, maximum)
	var force := 0
	for id in _scout_party():
		force += _scout_force(id)
	var base := clampf(24.0 + mini(25, floori(force / 3.0)) + 57.0 * weakness, 5.0, 95.0)
	return clampi(roundi(base + float(battle_bait.get(foe, 0.0))), 5, 100)


func _scout_force(id: String) -> int:
	return maxi(_battle_stat(id, "attack"), _battle_stat(id, "wisdom"))


func _try_scout(foe := "") -> void:
	if page != Page.BATTLE or battle_done or resolving or battle_menu != BattleMenu.SCOUT:
		return
	var candidates := _scoutable_foes()
	if foe.is_empty() and not candidates.is_empty():
		foe = candidates[0]
	if foe not in candidates:
		return
	var participants := _scout_party()
	var target_name := _combatant_name(foe)
	scout_target = foe
	arena.focus_foe(foe)
	resolving = true
	var chance := _scout_rate(foe)
	var initial := minf(float(battle_bait.get(foe, 0.0)), chance)
	battle_hud.begin_scout(initial)
	guide_line.text = "野生の%sにスカウトをしかけた！" % target_name
	await arena.present_scout(participants, _scout_contributions(participants, chance, initial))
	battle_hud.begin_scout_judgment()
	guide_line.text = "%sは　じっとこちらを見つめている……" % target_name
	await arena.present_scout_judgment()
	var success := scout_rng.randi_range(1, 100) <= chance
	if success:
		guide_line.text = "%sは　あなたの誘いに応えた！" % _combatant_name(foe)
		sound.end_battle()
		sound.cue("join")
	else:
		guide_line.text = "%sは　首を振った。" % target_name
	await arena.present_scout_reaction(success)
	battle_hud.end_scout()
	if success:
		resolving = false
		_finish_battle(true)
	else:
		await _enemy_reply("スカウトに失敗した。")


func _scout_contributions(participants: Array[String], chance: int, initial: float) -> Array[float]:
	var total := 0
	for id in participants:
		total += maxi(1, _scout_force(id))
	var cumulative: Array[float] = []
	var progress := 0
	for id in participants:
		progress += maxi(1, _scout_force(id))
		cumulative.append(lerpf(initial, chance, float(progress) / total))
	return cumulative


func _open_battle_items() -> void:
	_inventory_scroll = 0
	selected_battle_item = ""
	_show_battle_menu(BattleMenu.ITEM_LIST)


func _highlight_battle_item(item: String) -> void:
	_inventory_scroll = battle_hud.list_offset()
	selected_battle_item = item
	_show_battle_menu(BattleMenu.ITEM_LIST)


func _build_battle_inventory() -> void:
	var owned: Array[String] = []
	for group in ItemCatalog.GROUPS.values():
		for item: String in group:
			if _item_count(item) > 0:
				owned.append(item)
	if owned.is_empty():
		battle_hud.readout("戦闘で使える道具を持っていない。")
	else:
		if selected_battle_item not in owned:
			selected_battle_item = owned[0]
		battle_hud.list_panel(1)
		for item in owned:
			var data: Dictionary = ItemCatalog.ITEMS[item]
			var usable := _battle_item_available(item)
			var hint := ItemCatalog.effect_text(item) if usable else "今は使えない"
			var icon := "fruit" if data["kind"] == "bait" else "skill"
			battle_hud.command("%s    ×%d" % [data["name"], _item_count(item)], hint, icon,
				_highlight_battle_item.bind(item), item == selected_battle_item, true, ItemCatalog.icon(item))
		battle_hud.item_readout(ItemCatalog.icon(selected_battle_item), ItemCatalog.effect_text(selected_battle_item) + "。")
		battle_hud.readout(ItemCatalog.ITEMS[selected_battle_item]["description"])
		battle_hud.footer("つかう", _select_battle_item.bind(selected_battle_item), true, _battle_item_available(selected_battle_item))
	battle_hud.footer("戻る", _show_battle_menu.bind(BattleMenu.PARTY))


func _select_battle_item(item: String) -> void:
	if page != Page.BATTLE or battle_menu != BattleMenu.ITEM_LIST or battle_done or resolving or not _battle_item_available(item):
		return
	_inventory_scroll = battle_hud.list_offset()
	selected_battle_item = item
	match ItemCatalog.ITEMS[item]["kind"]:
		"bait", "seal":
			_show_battle_menu(BattleMenu.ITEM_FOE)
		_:
			_show_battle_menu(BattleMenu.ITEM_TARGET)


func _battle_reserves() -> Array[String]:
	return team.filter(func(id: String): return id not in party and hp[id] > 0 and _species_of(id) in available_species)


func _swap_fighter(outgoing: String, incoming: String) -> void:
	if page != Page.BATTLE or resolving or battle_done or battle_menu != BattleMenu.SWAP:
		return
	var slot := party.find(outgoing)
	if slot < 0 or incoming not in _battle_reserves():
		return
	resolving = true
	battle_hud.show_action()
	var note := "%sと%sが交代した。" % [_name_of(outgoing), _name_of(incoming)]
	guide_line.text = note
	await _replace_battle_member(slot, incoming)
	resolving = false
	commands.clear()
	battle_note = note
	_show_battle_menu(BattleMenu.PARTY)


func _replace_battle_member(slot: int, incoming: String) -> void:
	var outgoing := party[slot]
	party[slot] = incoming
	await arena.present_swap(outgoing, incoming, effects.labels(incoming), effects.control(incoming), effects.visuals(incoming))


func _battle_item_available(item: String) -> bool:
	if _item_count(item) < 1:
		return false
	match ItemCatalog.ITEMS[item]["kind"]:
		"bait":
			return _can_offer_meat()
		"seal":
			return not _living_foes().is_empty()
		_:
			return party.any(func(id: String): return _can_receive_item(item, id))


func _can_receive_item(item: String, member: String) -> bool:
	if member not in party:
		return false
	var data: Dictionary = ItemCatalog.ITEMS[item]
	if data["kind"] == "revive":
		return hp[member] == 0
	if hp[member] <= 0:
		return false
	match data["kind"]:
		"hp":
			return _can_heal(member)
		"mp":
			return mp[member] < _stat(member, "mp")
		"ailments":
			return data["clears"].any(func(condition: String): return effects.has(member, condition))
		"cure":
			return effects.needs_cure(member)
		"buff":
			return true
	return false


func _apply_recovery_item(item: String, member: String) -> Dictionary:
	var data: Dictionary = ItemCatalog.ITEMS[item]
	var event := {"notice_target": member, "text": "回復", "healing": true}
	var name := _name_of(member)
	match data["kind"]:
		"hp", "mp":
			var key: String = data["kind"]
			var values := hp if key == "hp" else mp
			var before: int = values[member]
			var amount := mini(int(data["amount"]), _stat(member, key) - before)
			values[member] = before + amount
			event["text"] = "+%d %s" % [amount, key.to_upper()]
			event["message"] = "%sの%sが%d回復した。" % [name, key.to_upper(), amount]
		"revive":
			hp[member] = maxi(1, floori(_max_hp(member) * 0.5))
			effects.clear(member)
			event["text"] = "復活"
			event["revive"] = true
			event["message"] = "%sが復活した。" % name
		"ailments":
			effects.cure_ailments(member, data["clears"])
			event["message"] = "%sの状態異常が治った。" % name
		"cure":
			effects.cure(member)
			event["message"] = "%sの悪い効果が消えた。" % name
	return event


func _use_battle_item(member: String, foe := "") -> void:
	if page != Page.BATTLE or battle_done or resolving or battle_menu not in [BattleMenu.ITEM_TARGET, BattleMenu.ITEM_FOE, BattleMenu.ITEM_LIST]:
		return
	var item := selected_battle_item
	if _item_count(item) < 1:
		return
	var data: Dictionary = ItemCatalog.ITEMS[item]
	var kind: String = data["kind"]
	if kind == "seal":
		if foe not in _living_foes():
			return
	elif not _can_receive_item(item, member):
		return
	var events: Array[Dictionary] = []
	var lines: Array[String] = ["%sを使った。" % data["name"]]
	_set_item_count(item, _item_count(item) - 1)
	match kind:
		"seal":
			_status_move(foe, foe, "fizzle", events, lines, true)
		"buff":
			_stage_move(member, member, "oomph", events, lines, true)
		_:
			var event := _apply_recovery_item(item, member)
			_status_event(member, events)
			events.append(event)
			lines.append(event["message"])
	resolving = true
	battle_hud.show_action()
	guide_line.text = " ".join(lines)
	await arena.present_turn(events)
	await _enemy_reply(" ".join(lines))


func _offer_scout_meat(foe: String, item: String) -> void:
	if page != Page.BATTLE or battle_menu != BattleMenu.ITEM_FOE or battle_done or resolving or item != selected_battle_item:
		return
	var data: Dictionary = ItemCatalog.ITEMS[item]
	if data["kind"] != "bait" or _item_count(item) < 1 or foe not in _scoutable_foes() or not _can_feed_foe(foe):
		return
	resolving = true
	_set_item_count(item, _item_count(item) - 1)
	var rank: String = monsters[_combatant_species(foe)].get("bestiary", {}).get("rank", "G")
	var possible: Array = data["boost"]
	var boost := float(possible[battle_rng.randi_range(0, possible.size() - 1)])
	battle_bait[foe] = float(battle_bait.get(foe, 0.0)) + boost * float(MEAT_RANK_SCALE.get(rank, 0.2))
	battle_feed_count[foe] = int(battle_feed_count.get(foe, 0)) + 1
	battle_hud.show_action()
	var lines: Array[String] = ["%sに%sを与えた。仲間になりやすくなった。" % [_combatant_name(foe), data["name"]]]
	if not _can_feed_foe(foe) and battle_feed_count[foe] >= MEALS_PER_FOE:
		lines.append("%sは おなかいっぱいだ。" % _combatant_name(foe))
	guide_line.text = lines[0]
	await arena.present_item(foe, 0)
	var ailments: Array = data.get("ailments", [])
	if not ailments.is_empty():
		var condition: String = ailments[battle_rng.randi_range(0, ailments.size() - 1)]
		var rule: Dictionary = BattleEffects.AILMENTS[condition]
		var chance := 1.0 if item == "rotten_meat" else 0.45
		chance *= 1.0 - _combatant_resistance(foe, rule["resistance"]) / 100.0
		if battle_rng.randf() < clampf(chance, 0.0, 1.0):
			var duration: Vector2i = rule["duration"]
			effects.apply(foe, condition, battle_rng.randi_range(duration.x, duration.y))
			var events: Array[Dictionary] = []
			_status_event(foe, events)
			lines.append("%sは%sになった。" % [_combatant_name(foe), rule["label"]])
			await arena.present_turn(events)
	await _enemy_reply(" ".join(lines))

func _enemy_reply(note: String) -> void:
	Engine.time_scale = battle_speed
	commands.clear()
	var events: Array[Dictionary] = []
	var lines: Array[String] = [note]
	for foe in _living_foes():
		if _living_party().is_empty():
			break
		_take_turn(foe, events, lines)
	await arena.present_turn(events)
	_complete_turn(lines)


func _next_member_id(species: String) -> String:
	var id := species
	var index := 1
	while id in team:
		index += 1
		id = "%s#%d" % [species, index]
	return id


func _add_scouted(species: String, level := 0) -> String:
	var id := _next_member_id(species)
	_add_monster(id, MonsterTraining.wild_profile(species, individual_rng) if MonsterTraining.SPECIES.has(species) else {})
	var capture_level := level if level > 0 else int(battle.get("level", 1))
	xp[id] = (clampi(capture_level, 1, LEVEL_CAP) - 1) * XP_PER_LEVEL
	hp[id] = _max_hp(id)
	mp[id] = _stat(id, "mp")
	return id


func _finish_battle(recruited: bool, opening_log := "") -> void:
	sound.end_battle()
	effects.reset()
	arena.clear_conditions()
	var guardian: bool = battle["kind"] == "guardian"
	var reward := 15 if guardian else 8 + 4 * (foes.size() - 1)
	var leveled: Array[String] = []
	for id in _living_party():
		var before := _level(id)
		var old_hp := _max_hp(id)
		var old_mp := _stat(id, "mp")
		xp[id] = mini(int(xp[id]) + reward, (LEVEL_CAP - 1) * XP_PER_LEVEL)
		if _level(id) > before:
			hp[id] += _max_hp(id) - old_hp
			mp[id] += _stat(id, "mp") - old_mp
			leveled.append(_name_of(id))
	var result := "%sに勝利した。" % _combatant_name(ENEMY_SLOT) if foes.size() == 1 else "まものの群れに勝利した。"
	if not opening_log.is_empty():
		result = opening_log + " " + result
	var details: Array[String] = []
	if guardian:
		var region: String = battle.get("region", "ridge")
		if region not in cleared:
			cleared.append(region)
			trail.unlock(region)
		trail.finish_encounter("guardian")
		details.append(_objective())
	details.append("経験値 +%d。" % reward)
	if not leveled.is_empty():
		details.append("%sのレベルが上がった。" % "・".join(leveled))
	var reward_note := " ".join(details)
	trail.finish_encounter("finished")
	battle_done = true
	commands.clear()
	if recruited:
		var species := _combatant_species(scout_target)
		recruited_member = _add_scouted(species, _combatant_level(scout_target))
		recruit_step = RecruitStep.JOINED
		recruit_rewards = reward_note
		battle_note = "%sが　仲間に加わった！" % _species_name(species)
		var saved := _save_feedback()
		if saved != "保存した。":
			battle_note += " " + saved
	else:
		battle_note = "%s %s %s" % [result, reward_note, _save_feedback()]
	_show_battle()


func _prompt_recruit_name() -> void:
	if page != Page.BATTLE or recruit_step != RecruitStep.JOINED:
		return
	recruit_step = RecruitStep.NAME_CHOICE
	battle_note = "仲間になった%sに　名前をつけますか？" % _species_name(recruited_member)
	_show_battle()


func _enter_recruit_name() -> void:
	if page == Page.BATTLE and recruit_step == RecruitStep.NAME_CHOICE and not has_node("NameEditor"):
		_open_name_editor(recruited_member, true, _complete_recruitment)


func _complete_recruitment(nickname: String) -> void:
	if page != Page.BATTLE or recruit_step != RecruitStep.NAME_CHOICE:
		return
	var id := recruited_member
	_set_nickname(id, nickname)
	var placement := "出撃メンバー" if id in party else "控え"
	var result := "%sは　%sに加わった。" % [_name_of(id), placement]
	var saved := _save_feedback()
	battle_note = result + " " + recruit_rewards
	if saved != "保存した。":
		battle_note += " " + saved
	recruit_step = RecruitStep.NONE
	recruited_member = ""
	recruit_rewards = ""
	_show_battle()


func _retreat_to_village(message: String) -> void:
	trail.finish_encounter("lost")
	trail.load_location("inn", Town.ROOM_ARRIVAL)
	_restore_supplies()
	_show_field(message + " " + _save_feedback())


func _show_party(message := "仲間のまものの能力を確認できる。") -> void:
	var view := _new_panel(Page.PARTY, "出撃メンバー")
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	view.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 6)
	scroll.add_child(rows)
	var ordered := _party_roster()
	for id in ordered:
		var row := _menu_row(rows)
		row.add_child(_portrait(id, Vector2(44, 44)))
		var tag := "出撃 %d" % (party.find(id) + 1) if id in party else "控え"
		var caption := _label("%s   %s   Lv.%d    HP %d/%d" % [tag, _name_of(id), _level(id), hp[id], _max_hp(id)], 17, WindowStyle.PAGE_INK)
		caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(caption)
		row.add_child(_button("能力", _show_monster_stats.bind(id)))
		if ordered.size() > 1:
			var action := _button("外す" if id in party else "編成する", _change_party.bind(id))
			action.disabled = (party.size() == 1 if id in party else party.size() == PARTY_LIMIT)
			row.add_child(action)
		var release := _button("別れる", _show_release_confirmation.bind(id))
		release.disabled = ordered.size() < 2
		row.add_child(release)
	guide_line.text = message


func _party_roster() -> Array[String]:
	var ordered := party.duplicate()
	for id in team:
		if _species_of(id) in available_species and id not in party:
			ordered.append(id)
	return ordered


func _show_monster_stats(id: String, tab := MonsterDetails.Tab.BASIC, notice := "") -> void:
	var roster := _party_roster()
	if id not in roster:
		return
	var view := _new_panel(Page.STATS, "")
	panel.add_theme_stylebox_override("panel", BestiaryView.paper_style())
	var details := MonsterDetails.new()
	view.add_child(details)
	details.exit_requested.connect(func(): _show_party())
	details.training_requested.connect(func(member: String): _show_skill_training(member))
	details.rename_requested.connect(func(member: String):
		_open_name_editor(member, false, func(value: String):
			_set_nickname(member, value)
			_show_monster_stats(member, MonsterDetails.Tab.BASIC, _save_feedback())
		)
	)
	details.configure(roster, id, _monster_details_data, tab, notice)


func _monster_details_data(id: String) -> Dictionary:
	var species := _species_of(id)
	var profile: Dictionary = training.get(id, {})
	var level := _level(id)
	var stats := {}
	var caps := {}
	for key in STAT_LABELS:
		stats[key] = _stat(id, key)
		if not profile.is_empty():
			caps[key] = MonsterTraining.cap(profile, key)

	var skills: Array[Dictionary] = []
	var traits: Array[Dictionary] = []
	for info in MonsterTraining.SPECIES.get(species, {}).get("traits", []):
		var required := int(info["level"])
		var condition := "最初から" if required == 1 else "Lv.%d" % required
		traits.append({"name": info["name"], "condition": condition, "learned": level >= required})
	var resistances := {}
	for attribute in MonsterTraining.RESISTANCE_KEYS:
		resistances[attribute] = _resistance(id, attribute)
	for tree in MonsterTraining.allowed_trees(profile):
		var info: Dictionary = MonsterTraining.TREES[tree]
		var spent := int(profile["points"].get(tree, 0))
		var steps: Array[Dictionary] = []
		for node: Dictionary in info["nodes"]:
			var learned: bool = spent >= node["sp"]
			steps.append({"name": _skill_node_name(node), "sp": node["sp"], "learned": learned})
			if node.get("stat") in ["regen", "half_mp"]:
				traits.append({"name": node["label"], "condition": "%s  %d SP" % [info["name"], node["sp"]], "learned": learned})
		skills.append({"name": info["name"], "spent": spent, "nodes": steps})
	if profile.is_empty():
		var innate: Array[Dictionary] = []
		for spell in monsters[species].get("spells", []):
			if MonsterTraining.TECHNIQUES.has(spell):
				innate.append({"name": MonsterTraining.TECHNIQUES[spell]["name"], "sp": 0, "learned": true})
		if not innate.is_empty():
			skills.append({"name": "習得済みの特技", "spent": 0, "nodes": innate})

	var record: Dictionary = monsters[species].get("bestiary", {})
	var experience := int(xp[id])
	var into_level := experience % XP_PER_LEVEL
	return {
		"name": _name_of(id), "species": species, "species_name": _species_name(id),
		"family": record.get("family", "？？？系"), "rank": record.get("rank", "—"), "portrait": _texture_of(id),
		"level": level, "xp": experience, "next_xp": XP_PER_LEVEL - into_level if level < LEVEL_CAP else 0,
		"xp_progress": float(into_level) / XP_PER_LEVEL if level < LEVEL_CAP else 1.0,
		"hp": hp[id], "mp": mp[id], "stats": stats, "caps": caps,
		"personality": MonsterTraining.PERSONALITIES[profile["personality"]]["name"] if not profile.is_empty() else "",
		"skills": skills, "traits": traits, "can_train": not profile.is_empty(),
		"sp": MonsterTraining.unspent_sp(profile, level) if not profile.is_empty() else 0,
		"resistances": resistances, "individual": profile.get("individual", {}),
	}


func _show_skill_training(id: String, message := "レベルアップで得たSPを、覚えたいスキルに振り分ける。") -> void:
	var profile: Dictionary = training[id]
	var available := MonsterTraining.unspent_sp(profile, _level(id))
	var view := _new_panel(Page.TRAINING, "%sのスキル　　未使用 %d SP" % [_name_of(id), available])
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	view.add_child(scroll)
	var columns := HBoxContainer.new()
	columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 12)
	scroll.add_child(columns)
	for tree in MonsterTraining.allowed_trees(profile):
		var info: Dictionary = MonsterTraining.TREES[tree]
		var nodes: Array = info["nodes"]
		var spent := int(profile["points"].get(tree, 0))
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", WindowStyle.plate(Vector4(14, 10, 14, 10)))
		columns.add_child(card)
		var list := VBoxContainer.new()
		list.add_theme_constant_override("separation", 4)
		card.add_child(list)
		list.add_child(_label("%s　%d / %d SP" % [info["name"], spent, nodes.back()["sp"]], 19, AMBER))
		var cost := 0
		for node in nodes:
			var label := _skill_node_name(node)
			var learned: bool = spent >= node["sp"]
			list.add_child(_label("%3d SP　 %s%s" % [node["sp"], label, "　習得済み" if learned else ""], 15, INK if learned else MUTED))
			if not learned and cost == 0:
				cost = node["sp"] - spent
		var actions := HBoxContainer.new()
		actions.add_theme_constant_override("separation", 8)
		list.add_child(actions)
		var one := _button("＋1 SP", _invest_sp.bind(id, tree, 1))
		one.disabled = available < 1 or cost == 0
		actions.add_child(one)
		if cost > 1:
			var next := _button("次まで %d SP" % cost, _invest_sp.bind(id, tree, cost))
			next.disabled = available < cost
			actions.add_child(next)
	view.add_child(_button("能力に戻る", _show_monster_stats.bind(id, MonsterDetails.Tab.SKILLS)))
	guide_line.text = message


func _skill_node_name(node: Dictionary) -> String:
	if node.has("tech"):
		var technique: Dictionary = MonsterTraining.TECHNIQUES[node["tech"]]
		return "%s（MP %d）" % [technique["name"], technique["mp"]]
	if node.has("label"):
		return node["label"]
	return "%s +%d" % [STAT_LABELS[node["stat"]], node["value"]]


func _invest_sp(id: String, tree: String, amount: int) -> void:
	var profile: Dictionary = training.get(id, {})
	if page != Page.TRAINING or tree not in MonsterTraining.allowed_trees(profile) or amount <= 0:
		return
	var points: Dictionary = profile["points"]
	var previous := int(points.get(tree, 0))
	var nodes: Array = MonsterTraining.TREES[tree]["nodes"]
	if amount > MonsterTraining.unspent_sp(profile, _level(id)) or previous + amount > nodes.back()["sp"]:
		return
	var previous_hp := _max_hp(id)
	var previous_mp := _stat(id, "mp")
	points[tree] = previous + amount
	if hp[id] > 0:
		hp[id] += _max_hp(id) - previous_hp
	mp[id] += _stat(id, "mp") - previous_mp
	var learned: Array[String] = []
	for node in nodes:
		if node["sp"] > previous and node["sp"] <= points[tree]:
			learned.append(_skill_node_name(node))
	var message := "%d SPを振り分けた。" % amount
	if not learned.is_empty():
		message = "%sを習得した。" % "・".join(learned)
	_show_skill_training(id, message + " " + _save_feedback())


func _open_name_editor(id: String, recruited: bool, apply_name: Callable) -> void:
	var overlay := ColorRect.new()
	overlay.name = "NameEditor"
	overlay.color = Color("#20140ead")
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var window := PanelContainer.new()
	window.add_theme_stylebox_override("panel", WindowStyle.paper(Vector4(18, 14, 18, 14)))
	overlay.add_child(window)
	window.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	window.offset_left = -244
	window.offset_right = 244
	window.offset_top = 46
	window.offset_bottom = 46
	var form := VBoxContainer.new()
	form.add_theme_constant_override("separation", 8)
	window.add_child(form)
	form.add_child(_label("仲間に名前を付ける" if recruited else "名前を変える", 22, WindowStyle.PAGE_ACCENT))
	var profile: Dictionary = training.get(id, {})
	var identity := "種族　" + _species_name(id)
	if recruited and not profile.is_empty():
		identity += "　　性格　" + str(MonsterTraining.PERSONALITIES[profile["personality"]]["name"])
	form.add_child(_label(identity, 16, WindowStyle.PAGE_MUTED))

	var input := LineEdit.new()
	input.name = "Nickname"
	input.text = nicknames.get(id, "")
	input.placeholder_text = _default_name(id)
	input.max_length = MAX_NAME_LENGTH
	input.custom_minimum_size.y = 44
	input.add_theme_font_size_override("font_size", 20)
	input.add_theme_color_override("font_color", WindowStyle.PAGE_INK)
	input.add_theme_color_override("font_placeholder_color", WindowStyle.PAGE_MUTED)
	input.add_theme_color_override("caret_color", WindowStyle.PAGE_ACCENT)
	input.add_theme_color_override("selection_color", Color("#9f714a"))
	input.add_theme_stylebox_override("normal", WindowStyle.frame(Vector4(10, 6, 10, 6), Color("#fff2d8"), Color("#b28c60"), 1))
	input.add_theme_stylebox_override("focus", WindowStyle.frame(Vector4.ZERO, Color.TRANSPARENT, WindowStyle.PAGE_ACCENT, 2))
	form.add_child(input)
	form.add_child(_label("%d文字まで。空欄で元の名前を使う。" % MAX_NAME_LENGTH, 14, WindowStyle.PAGE_MUTED))

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	actions.add_theme_constant_override("separation", 8)
	form.add_child(actions)
	var submit := func():
		if overlay.is_queued_for_deletion():
			return
		var value := input.text
		input.release_focus()
		overlay.hide()
		overlay.queue_free()
		apply_name.call(value)
	var cancel := _button("戻る" if recruited else "キャンセル", func():
		input.release_focus()
		overlay.hide()
		overlay.queue_free()
	)
	var confirm := _button("決定", submit)
	WindowStyle.apply_button(confirm, Vector4(12, 5, 12, 5), true)
	actions.add_child(cancel)
	actions.add_child(confirm)
	input.text_submitted.connect(func(_value: String): submit.call())
	if not OS.has_feature("mobile"):
		input.grab_focus.call_deferred()


func _change_party(id: String) -> void:
	if _species_of(id) not in available_species or id not in team:
		return
	if id in party and party.size() > 1:
		party.erase(id)
	elif id not in party and party.size() < PARTY_LIMIT:
		party.append(id)
	else:
		return
	_show_party("出撃メンバーを変更した。 " + _save_feedback())


func _show_release_confirmation(id: String) -> void:
	if page != Page.PARTY or id not in _party_roster() or _party_roster().size() < 2:
		return
	release_candidate = id
	var view := _new_panel(Page.RELEASE, "仲間と別れる")
	var row := _menu_row(view)
	row.add_child(_portrait(id, Vector2(72, 72)))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(info)
	info.add_child(_label("%s　Lv.%d" % [_name_of(id), _level(id)], 22, WindowStyle.PAGE_INK))
	var position := "出撃メンバー" if id in party else "控え"
	info.add_child(_label("%s　・　%s" % [_species_name(id), position], 16, WindowStyle.PAGE_MUTED))
	view.add_child(_label("この仲間と別れますか？　別れると、この個体の育成データは失われます。", 19, WindowStyle.PAGE_INK))
	var choices := HBoxContainer.new()
	choices.add_theme_constant_override("separation", 8)
	view.add_child(choices)
	choices.add_child(_button("やめる", _show_party))
	var confirm := _button("別れる", _release_member.bind(id))
	WindowStyle.apply_button(confirm, Vector4(12, 5, 12, 5), true)
	choices.add_child(confirm)
	guide_line.text = "別れたモンスターの発見記録は図鑑に残ります。"


func _release_member(id: String) -> void:
	if page != Page.RELEASE or id != release_candidate or id not in team or _party_roster().size() < 2:
		return
	var name := _name_of(id)
	var species := _species_of(id)
	var before_team := team.duplicate()
	var before_party := party.duplicate()
	var had_seen := species in seen_species
	var records := _member_records()
	var member_data := {}
	for i in records.size():
		if records[i].has(id):
			member_data[i] = records[i][id]
			records[i].erase(id)
	team.erase(id)
	party.erase(id)
	if not had_seen:
		seen_species.append(species)
	_ensure_field_party()
	var result := _save_feedback()
	release_candidate = ""
	if result != "保存した。":
		team.assign(before_team)
		party.assign(before_party)
		if not had_seen:
			seen_species.erase(species)
		for i in member_data:
			records[i][id] = member_data[i]
		_show_party(result)
		return
	trail.set_party(party)
	_show_party("%sと別れた。" % name)


func _show_bestiary() -> void:
	var view := _new_panel(Page.BESTIARY, "")
	panel.add_theme_stylebox_override("panel", BestiaryView.paper_style())
	var owned := {}
	for member in team:
		var id := _species_of(member)
		owned[id] = int(owned.get(id, 0)) + 1
	var entries: Array[Dictionary] = []
	for id in available_species:
		var species: Dictionary = monsters[id]
		if not species.has("bestiary"):
			continue
		var entry: Dictionary = species["bestiary"].duplicate()
		entry["id"] = id
		entry["name"] = species["name"]
		entry["owned_count"] = owned.get(id, 0)
		entry["owned"] = entry["owned_count"] > 0
		entry["seen"] = entry["owned"] or id in seen_species
		entries.append(entry)
	entries.sort_custom(func(left: Dictionary, right: Dictionary): return left["number"] < right["number"])
	var bestiary := BestiaryView.new()
	bestiary.species_selected.connect(func(id: String): bestiary_selected = id)
	bestiary.exit_requested.connect(func(): _show_field())
	view.add_child(bestiary)
	bestiary.configure(entries, bestiary_selected, _texture_of)


func _show_fusion() -> void:
	var container := _new_panel(Page.FUSION, "")
	panel.add_theme_stylebox_override("panel", FusionView.backdrop())
	var roster: Array[Dictionary] = []
	for id in _party_roster():
		var row := _fusion_entry(id)
		row["level"] = _level(id)
		row["ready"] = _level(id) >= FUSION_LEVEL
		row["slot"] = "出撃中" if id in party else "控え"
		roster.append(row)
	var view := FusionView.new()
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	container.add_child(view)
	view.configure(roster, _fusion_children, _fusion_skills, _finish_fusion, _show_field, FUSION_LEVEL)


func _fusion_entry(id: String) -> Dictionary:
	var monster: Dictionary = monsters[_species_of(id)]
	return {"id": id, "name": _name_of(id), "species": monster["name"], "texture": _texture_of(id)}


func _valid_fusion_pair(first: String, second: String) -> bool:
	return first != second and first in team and second in team and (
		_species_of(first) in available_species and _species_of(second) in available_species
		and _level(first) >= FUSION_LEVEL and _level(second) >= FUSION_LEVEL)


func _fusion_children(first: String, second: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not _valid_fusion_pair(first, second):
		return result
	var choice: Array[String] = []
	var parents := [_species_of(first), _species_of(second)]
	parents.sort()
	for recipe: Dictionary in catalog["recipes"]:
		var combination: Array = recipe["parents"].duplicate()
		combination.sort()
		var child: String = recipe["result"]
		if combination == parents and child in available_species and child not in choice:
			choice.append(child)
	# The current playable roster has two species. Ordinary combinations can
	# produce either parent's species, and bespoke recipes are listed first.
	for species: String in parents:
		if species not in choice:
			choice.append(species)
	for species in choice.slice(0, 5):
		result.append(_fusion_entry(species))
		result.back()["name"] = _species_name(species)
	return result


func _fusion_skills(first: String, second: String, species: String) -> Array[Dictionary]:
	var points := {}
	var native: String = MonsterTraining.SPECIES.get(species, {}).get("tree", "")
	if not native.is_empty():
		points[native] = 0
	for id in [first, second]:
		var profile: Dictionary = training.get(id, {})
		for tree in MonsterTraining.allowed_trees(profile):
			points[tree] = int(points.get(tree, 0)) + int(profile["points"].get(tree, 0))
	var options: Array[Dictionary] = []
	for tree: String in points:
		var skill: Dictionary = MonsterTraining.TREES[tree]
		var previews := PackedStringArray()
		for node: Dictionary in skill["nodes"]:
			previews.append("%d SP　%s" % [node["sp"], _skill_node_name(node)])
		options.append({"id": tree, "name": skill["name"], "points": mini(int(skill["nodes"].back()["sp"]), floori(float(points[tree]) * 0.50)),
			"detail": previews})
	return options


func _finish_fusion(first: String, second: String, species: String, selected: Array[String]) -> String:
	if page != Page.FUSION or not _valid_fusion_pair(first, second):
		return "配合できる親を選び直してください。"
	if not _fusion_children(first, second).any(func(entry: Dictionary) -> bool: return entry["id"] == species):
		return "生まれる種族を選び直してください。"
	var skill_options := _fusion_skills(first, second, species)
	var spent := {}
	var total := 0
	for row: Dictionary in skill_options:
		if row["id"] in selected:
			spent[row["id"]] = row["points"]
			total += int(row["points"])
	if spent.is_empty() or spent.size() > 3 or selected.size() != spent.size():
		return "受け継ぐスキルを1つ以上、3つまで選んでください。"

	var child := _next_member_id(species)
	var individual := {}
	for stat in MonsterTraining.STATS:
		var left := int(training.get(first, {}).get("individual", {}).get(stat, 0))
		var right := int(training.get(second, {}).get("individual", {}).get(stat, 0))
		individual[stat] = roundi((left + right) / 2.0)
	var profile := MonsterTraining.restore_profile({"fusion_trees": selected, "points": spent, "inherited_sp": total,
		"individual": individual}, child, 1)
	var before_team := team.duplicate()
	var before_party := party.duplicate()
	var before_seen := seen_species.duplicate()
	var records := _member_records()
	var before_records := records.map(func(record: Dictionary) -> Dictionary: return record.duplicate())
	var position := party.size()
	for parent in [first, second]:
		var slot := before_party.find(parent)
		if slot >= 0:
			position = mini(position, slot)
		for record: Dictionary in records:
			record.erase(parent)
		team.erase(parent)
		party.erase(parent)
		var parent_species := _species_of(parent)
		if parent_species not in seen_species:
			seen_species.append(parent_species)
	_add_monster(child, profile)
	party.erase(child)
	if position < before_party.size() or party.is_empty():
		party.insert(mini(position, party.size()), child)
	if species not in seen_species:
		seen_species.append(species)
	if _save_feedback() != "保存した。":
		team.assign(before_team)
		party.assign(before_party)
		seen_species.assign(before_seen)
		for index in records.size():
			var record: Dictionary = records[index]
			record.clear()
			record.merge(before_records[index])
		return "保存できませんでした。配合は確定していません。"
	return ""


func _member_records() -> Array[Dictionary]:
	return [hp, mp, xp, nicknames, training, member_tactics, technique_preferences]


func _new_panel(next_page: Page, title: String) -> VBoxContainer:
	page = next_page
	_clear_panel()
	_pause_trail()
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", WindowStyle.paper(Vector4(15, 15, 15, 15)))
	stack.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var view := VBoxContainer.new()
	view.add_theme_constant_override("separation", 9)
	panel.add_child(view)
	if not title.is_empty():
		var title_board := PanelContainer.new()
		title_board.add_theme_stylebox_override("panel", WindowStyle.plate(Vector4(12, 6, 12, 6)))
		title_board.add_child(_label(title, 21, AMBER))
		view.add_child(title_board)
	_refresh_status()
	_refresh_layout()
	return view


func _menu_row(parent: Container) -> HBoxContainer:
	var inset := PanelContainer.new()
	inset.add_theme_stylebox_override("panel", WindowStyle.paper(Vector4(12, 6, 12, 6)))
	parent.add_child(inset)
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 42
	row.add_theme_constant_override("separation", 10)
	inset.add_child(row)
	return row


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
	return load("res://assets/" + str(monsters[_species_of(id)]["art"])) as Texture2D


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
	WindowStyle.apply_button(button, Vector4(12, 5, 12, 5))
	if action.is_valid():
		button.pressed.connect(action)
	return button


func _stat(id: String, key: String) -> int:
	var level := _level(id)
	if training.has(id):
		var data: Dictionary = monsters[_species_of(id)]
		return MonsterTraining.stat(training[id], data["base"][key], data["growth"][key], key, level)
	return _stat_at(id, key, level)


func _stat_at(id: String, key: String, level: int) -> int:
	var data: Dictionary = monsters[_species_of(id)]
	return int(data["base"][key]) + (level - 1) * int(data["growth"][key])


func _enemy_stat(key: String, id := ENEMY_SLOT) -> int:
	var data: Dictionary = foes[id]["data"]
	return int(data.get(key, _stat_at(data["species"], key, int(data.get("level", 1)))))


func _species_of(id: String) -> String:
	return id.get_slice("#", 0)


func _species_name(id: String) -> String:
	return monsters[_species_of(id)]["name"]


func _default_name(id: String) -> String:
	var label := _species_name(id)
	return "%s %s" % [label, id.get_slice("#", 1)] if "#" in id else label


func _name_of(id: String) -> String:
	return nicknames[id] if nicknames.has(id) else _default_name(id)


func _set_nickname(id: String, value: String) -> void:
	var nickname := value.replace("　", " ").strip_escapes().strip_edges().left(MAX_NAME_LENGTH)
	if nickname.is_empty():
		nicknames.erase(id)
	else:
		nicknames[id] = nickname


func _level(id: String) -> int:
	return mini(LEVEL_CAP, 1 + floori(float(xp.get(id, 0)) / XP_PER_LEVEL))


func _max_hp(id: String) -> int:
	return _stat(id, "hp")


func _resistance(id: String, attribute: String) -> int:
	return MonsterTraining.resistance(_species_of(id), attribute, training.get(id, {}))


func _manual_save() -> void:
	var result := _save_feedback()
	if page == Page.FIELD:
		field_hud.show_notice(result)
	else:
		guide_line.text = result


func _save_feedback() -> String:
	var position := trail.map_location()
	var data := {
		"version": SAVE_VERSION, "team": team, "party": party, "hp": hp, "mp": mp, "xp": xp, "nicknames": nicknames, "training": training,
		"cleared": cleared, "inventory": inventory, "field_collected": field_collected, "searched": trail.searched, "tactic": tactic, "member_tactics": member_tactics,
		"technique_preferences": technique_preferences, "battle_speed": battle_speed,
		"trail": [position.x, position.y], "trail_area": trail.area_id, "field_minutes": trail.field_minutes,
		"seen_species": seen_species,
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


func _import_previous_title_data() -> void:
	# Godot's default user data folder is based on the project title.
	var old_folder := OS.get_user_data_dir().get_base_dir().path_join(PREVIOUS_TITLE)
	for path in [SAVE_PATH, CAMERA_PREFS]:
		var source := old_folder.path_join(path.get_file())
		if not FileAccess.file_exists(path) and FileAccess.file_exists(source):
			var result := DirAccess.copy_absolute(source, ProjectSettings.globalize_path(path))
			if result != OK:
				push_warning("Could not copy previous save data: " + path)


func _load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not data is Dictionary or not data.get("team") is Array:
		return
	var saved_version: Variant = data.get("version")
	if not (saved_version is int or saved_version is float):
		return
	var version := int(saved_version)
	if version < 1 or version > SAVE_VERSION:
		return
	var saved_clock: Variant = data.get("field_minutes", Overworld.START_MINUTES)
	if saved_clock is int or saved_clock is float:
		trail.set_field_minutes(float(saved_clock))
	var saved_tactic: Variant = data.get("tactic", Tactic.PHYSICAL)
	if (saved_tactic is float or saved_tactic is int) and TACTIC_NAMES.has(int(saved_tactic)):
		tactic = int(saved_tactic) as Tactic
	var roster: Array[String] = []
	for id in data["team"]:
		if id is String and monsters.has(_species_of(id)) and id not in roster:
			roster.append(id)
	if roster.is_empty():
		return
	team = roster
	var saved_member_tactics: Variant = data.get("member_tactics", {})
	var saved_preferences: Variant = data.get("technique_preferences", {})
	for id in team:
		if saved_member_tactics is Dictionary:
			var option: Variant = saved_member_tactics.get(id)
			if (option is int or option is float) and TACTIC_NAMES.has(int(option)):
				member_tactics[id] = int(option)
		if saved_preferences is Dictionary and saved_preferences.get(id) is Dictionary:
			var rules: Dictionary = {}
			for key in saved_preferences[id]:
				var value: Variant = saved_preferences[id][key]
				if COMMAND_TECHNIQUE.values().has(key) and (value is int or value is float):
					rules[key] = clampi(int(value), 0, 2)
			technique_preferences[id] = rules
	var saved_speed: Variant = data.get("battle_speed", 1)
	if saved_speed is int or saved_speed is float:
		battle_speed = clampi(int(saved_speed), 1, 2)
	_load_inventory(data, version)
	seen_species.clear()
	var saved_seen: Variant = data.get("seen_species")
	if saved_seen is Array:
		for id in saved_seen:
			if id is String and id in available_species and id not in seen_species:
				seen_species.append(id)
	party.clear()
	hp.clear()
	mp.clear()
	xp.clear()
	nicknames.clear()
	training.clear()
	var saved_xp: Dictionary = data["xp"] if data.get("xp") is Dictionary else {}
	var saved_hp: Dictionary = data["hp"] if data.get("hp") is Dictionary else {}
	var saved_mp: Dictionary = data["mp"] if data.get("mp") is Dictionary else {}
	var saved_names: Dictionary = data["nicknames"] if data.get("nicknames") is Dictionary else {}
	var saved_training: Dictionary = data["training"] if data.get("training") is Dictionary else {}
	for id in team:
		xp[id] = clampi(int(saved_xp.get(id, 0)), 0, (LEVEL_CAP - 1) * XP_PER_LEVEL)
		if MonsterTraining.SPECIES.has(_species_of(id)):
			training[id] = MonsterTraining.restore_profile(saved_training.get(id), id, _level(id))
		hp[id] = clampi(int(saved_hp.get(id, _max_hp(id))), 0, _max_hp(id))
		mp[id] = clampi(int(saved_mp.get(id, _stat(id, "mp"))), 0, _stat(id, "mp"))
		var saved_name: Variant = saved_names.get(id)
		if saved_name is String:
			_set_nickname(id, saved_name)
	if version == 1:
		var lead: Variant = data.get("active")
		if lead in team:
			party.append(lead)
		for id in team:
			if party.size() < PARTY_LIMIT and id not in party:
				party.append(id)
		trail.load_location(Town.VILLAGE, Town.VILLAGE_ARRIVAL)
		_migrate_starter()
		return
	for id in data.get("party", []) if data.get("party") is Array else []:
		if id in team and id not in party and party.size() < PARTY_LIMIT:
			party.append(id)
	if party.is_empty():
		party.append(team[0])
	for id in data.get("cleared", []) if data.get("cleared") is Array else []:
		if id in ["ridge", "shore"] and id not in cleared:
			cleared.append(id)
	trail.searched.clear()
	for id in data.get("searched", []) if data.get("searched") is Array else []:
		if id is String:
			trail.searched.append(id)
	field_collected.clear()
	for id in data.get("field_collected", []) if data.get("field_collected") is Array else []:
		if id is String and FieldLayout.LOOT.has(id) and id not in field_collected:
			field_collected.append(id)
	if version < 6:
		for id in field_collected:
			var loot: Dictionary = FieldLayout.LOOT[id]
			var item: String = loot["item"]
			if item not in ["herb", "dew", "fruit"]:
				_set_item_count(item, _item_count(item) + int(loot["count"]))
	var legacy_area: Variant = data.get("area")
	if legacy_area == "camp":
		trail.load_location(Town.VILLAGE, Town.VILLAGE_ARRIVAL)
	elif legacy_area == "shore":
		trail.load_location("", trail.level.SHORE_START)
	else:
		var location: Variant = data.get("trail")
		if location is Array and location.size() == 2:
			if (location[0] is float or location[0] is int) and (location[1] is float or location[1] is int):
				trail.load_location(str(data.get("trail_area", "")), Vector2(location[0], location[1]))

	if version < 5:
		_migrate_starter()


func _load_inventory(data: Dictionary, version: int) -> void:
	var saved: Variant = data.get("inventory")
	if version >= 6 and saved is Dictionary:
		inventory.clear()
		for item in ItemCatalog.ITEMS:
			var count: Variant = saved.get(item, 0)
			if count is int or count is float:
				_set_item_count(item, int(count))
	elif version < 6:
		_set_item_count("herb", int(data.get("herbs", ItemCatalog.CAMP_SUPPLIES["herb"])))
		_set_item_count("dew", int(data.get("dew", 0)))
		_set_item_count("fruit", int(data.get("fruit", 4)))
		var credit := clampi(int(data.get("aid", 4)), 0, 4)
		_set_item_count("revive", floori(credit * 0.5))
		_set_item_count("cure", credit % 2)


func _migrate_starter() -> void:
	var starter: String = catalog["starter"]
	_add_monster(starter)
	party.erase(starter)
	party.push_front(starter)
	if party.size() > PARTY_LIMIT:
		party.pop_back()
	_save_feedback()


func _talk(speaker: String, pages: Array) -> void:
	_prepare_talk()
	talk_window.open(speaker, pages)


func _talk_resident(site: String, who: Dictionary) -> void:
	# New trial/quest flags are not inferred from legacy ridge/shore completion.
	var context := {"minutes": trail.field_minutes, "facilities": {"inn": Town.BUILDINGS.has("inn")}}
	var hub := site.get_slice("/", 0)
	var result := resident_dialogue.conversation(site, hub, who["pages"], context)
	var pages: Array = result["pages"]
	var hints: Array = result["hints"]
	if hints.is_empty():
		if not pages.is_empty():
			_talk(who["name"], pages)
		return
	_prepare_talk()
	var labels := PackedStringArray()
	var actions: Array[Callable] = []
	if not pages.is_empty():
		labels.append("世間話をする")
		actions.append(_talk.bind(who["name"], pages))
	for hint: Dictionary in hints:
		labels.append("寄り道の噂" if hint["kind"] == "OPTIONAL_HINT" else "冒険の手掛かり")
		actions.append(_talk.bind(who["name"], hint["pages"]))
	labels.append("やめる")
	actions.append(_end_talk)
	talk_window.open_choices(who["name"], "何を聞こう？", labels, actions)


func _prepare_talk() -> void:
	if talk_window == null:
		talk_window = TalkWindow.new()
		stack.add_child(talk_window)
		talk_window.closed.connect(_end_talk)
		talk_window.blip.connect(sound.cue.bind("talk"))
	stack.move_child(talk_window, -1)
	trail_controls.reset()
	trail.suspend()
	trail_controls.hide()
	_inset_control(talk_window, _display_insets())


func _end_talk() -> void:
	trail_controls.show()
	trail.resume()


func _search(site: String) -> void:
	var key := site.trim_prefix("search:")
	if key in trail.searched or trail.nearby_site != site:
		return
	var item: String = TownFolk.FINDS[absi(hash(key)) % TownFolk.FINDS.size()]
	var message := "しかし　なにも　入っていなかった。"
	if not item.is_empty():
		var label: String = ItemCatalog.ITEMS[item]["name"]
		if _item_count(item) >= ITEM_LIMIT:
			_talk("", ["%sを　見つけた。しかし　これ以上　持てない。" % label])
			return
		_set_item_count(item, _item_count(item) + 1)
		message = "なんと！　%sを　手に入れた！" % label
	trail.searched.append(key)
	_save_feedback()
	trail.folk.shatter(site)
	sound.cue("impact")
	_talk("", [message])
