extends VBoxContainer

signal exit_requested
signal rename_requested(id: String)
signal training_requested(id: String)

const Bestiary := preload("res://scripts/bestiary.gd")
const MonsterPreview := preload("res://scripts/monster_preview.gd")
const MonsterTraining := preload("res://scripts/monster_training.gd")
const WindowStyle := preload("res://scripts/window_style.gd")
const PAPER_INK := Color("#322920")
const PAPER_MUTED := Color("#67513a")
const GREEN := Color("#3d513e")
const GOLD := Color("#f1d599")
const RESISTANCE_PAGES := [
	[["火", "#bd603c"], ["水", "#498bc0"], ["風", "#6e9d61"], ["地", "#ab7d48"], ["爆発", "#c2914d"],
	["氷結", "#75b8c2"], ["電撃", "#d7ab4e"], ["光", "#cbbc7b"], ["闇", "#7967a3"], ["弱体化", "#b37669"],
	["幻惑", "#8a77a5"], ["封じ", "#898877"], ["MP吸収", "#538993"]],
	[["眠り", "#797fac"], ["マヒ", "#c8a34e"], ["休み", "#a67652"], ["毒", "#8b7295"],
	["混乱", "#ab7c9d"], ["即死", "#68645b"]],
]
const STAT_KEYS := ["hp", "mp", "wisdom", "agility", "defense", "attack"]
const STAT_NAMES := ["最大HP", "最大MP", "かしこさ", "すばやさ", "守備力", "攻撃力"]
const TAB_NAMES := ["基本", "スキル", "特性", "耐性"]
enum Tab { BASIC, SKILLS, TRAITS, RESISTANCE }

var _roster: Array[String]
var _details_for: Callable
var _model_view: MonsterPreview
var _tab_buttons: Array[Button] = []
var _display_name: Label
var _roster_position: Label
var _portrait: TextureRect
var _zoom: VSlider
var _scroll: ScrollContainer
var _body: VBoxContainer
var _data: Dictionary = {}
var _index := 0
var _tab := Tab.BASIC
var _subpage := 0


func configure(members: Array[String], selected: String, details_for: Callable, initial_tab: int, notice: String) -> void:
	_roster = members
	_details_for = details_for
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 11)

	var header := _row(_panel(self, WindowStyle.plate(Vector4(14, 6, 8, 6))), 10)
	var title := _label("モンスター詳細", 25, WindowStyle.INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	if not notice.is_empty():
		header.add_child(_label(notice, 13, GOLD))
	header.add_child(_button("編成に戻る", 114, func(): exit_requested.emit()))

	var layout := _row(self, 14)
	layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 506
	left.add_theme_constant_override("separation", 8)
	layout.add_child(left)
	var tabs := _row(left, 7)
	for i in TAB_NAMES.size():
		var tab := _button(TAB_NAMES[i], 86, _select_tab.bind(i))
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(tab)
		_tab_buttons.append(tab)
	var details := _panel(left, WindowStyle.paper(Vector4(13, 11, 13, 11)))
	details.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	details.add_child(_scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 6)
	_scroll.add_child(_body)

	_build_preview(layout)
	_tab = initial_tab as Tab
	_set_member(maxi(members.find(selected), 0))


func _build_preview(layout: HBoxContainer) -> void:
	var right := _panel(layout, WindowStyle.paper(Vector4(10, 9, 10, 10)))
	right.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var members := _row(right, 7)
	var previous := _button("‹", 44, _cycle.bind(-1))
	previous.disabled = _roster.size() < 2
	members.add_child(previous)
	_portrait = _art(Vector2(51, 47))
	members.add_child(_portrait)
	_display_name = _label("", 21, PAPER_INK)
	_display_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_display_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	members.add_child(_display_name)
	_roster_position = _label("", 14, PAPER_MUTED)
	members.add_child(_roster_position)
	var following := _button("›", 44, _cycle.bind(1))
	following.disabled = _roster.size() < 2
	members.add_child(following)

	var stage := _row(right, 9)
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_model_view = MonsterPreview.new()
	_model_view.background = Color("#eee5cf")
	_model_view.platform_color = Color("#b6a274")
	_model_view.custom_minimum_size = Vector2(256, 220)
	_model_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_model_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.add_child(_model_view)
	var zoom_control := VBoxContainer.new()
	zoom_control.alignment = BoxContainer.ALIGNMENT_CENTER
	stage.add_child(zoom_control)
	zoom_control.add_child(_centered_label("＋", 16, PAPER_MUTED))
	_zoom = VSlider.new()
	_zoom.min_value = 0.74
	_zoom.max_value = 1.40
	_zoom.step = 0.01
	_zoom.value = 1.0
	_zoom.custom_minimum_size = Vector2(32, 136)
	_zoom.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_zoom.value_changed.connect(_model_view.set_zoom)
	zoom_control.add_child(_zoom)
	zoom_control.add_child(_centered_label("−", 16, PAPER_MUTED))

	var controls := _row(right, 10)
	controls.add_child(_button("アクション", 109, _model_view.play_action))
	var hint := _label("スワイプで回転", 14, PAPER_MUTED)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	controls.add_child(hint)


func _cycle(direction: int) -> void:
	_set_member(posmod(_index + direction, _roster.size()))


func _set_member(index: int) -> void:
	_index = index
	_data = _details_for.call(_roster[index])
	_display_name.text = _data["name"]
	_portrait.texture = _data["portrait"]
	_roster_position.text = "%d / %d" % [index + 1, _roster.size()]
	_zoom.set_value_no_signal(1.0)
	_model_view.set_species(_data["species"])
	_subpage = 0
	_render_tab()


func _select_tab(index: int) -> void:
	_tab = index as Tab
	_subpage = 0
	_render_tab()


func _set_subpage(index: int) -> void:
	_subpage = index
	_render_tab()


func _render_tab() -> void:
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	_scroll.scroll_vertical = 0
	_body.add_theme_constant_override("separation", 4 if _tab == Tab.RESISTANCE else 6)
	for i in _tab_buttons.size():
		_style_button(_tab_buttons[i], i == _tab)
	match _tab:
		Tab.BASIC:
			_build_basics()
		Tab.SKILLS:
			_build_skills()
		Tab.TRAITS:
			_build_traits()
		Tab.RESISTANCE:
			_build_resistance()


func _build_basics() -> void:
	_section_title(2)
	if _subpage == 1:
		_build_individual()
		return
	var identity := _row(_body, 7)
	var family: Array = Bestiary.FAMILIES.get(_data["family"], [])
	if not family.is_empty():
		var badge := _art(Vector2(22, 22))
		badge.texture = family[1]
		identity.add_child(badge)
	var species := _label("%s  /  %s" % [_data["species_name"], _data["family"]], 16, PAPER_INK)
	species.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.add_child(species)
	identity.add_child(_label("%sランク" % _data["rank"], 15, PAPER_MUTED))
	identity.add_child(_button("名前を変える", 113, func(): rename_requested.emit(_roster[_index]), 34))

	var status := _panel(_body, WindowStyle.plate(Vector4(10, 8, 10, 8)))
	var split := _row(status, 9)
	var numbers := VBoxContainer.new()
	numbers.custom_minimum_size.x = 157
	numbers.add_theme_constant_override("separation", 3)
	split.add_child(numbers)
	_data_line(numbers, "レベル", "Lv.%d" % _data["level"], GOLD)
	_data_line(numbers, "EXP", str(_data["xp"]), WindowStyle.INK)
	var next := int(_data["next_xp"])
	_data_line(numbers, "次のLvまで", str(next) if next > 0 else "最大", WindowStyle.INK)
	_meter(numbers, _data["xp_progress"], Color("#c2a1dd"))
	for info in [["hp", "HP", Color("#a8ca77")], ["mp", "MP", Color("#7fc1e1")]]:
		var current: int = _data[info[0]]
		var maximum: int = _data["stats"][info[0]]
		_data_line(numbers, info[1], "%d / %d" % [current, maximum], info[2])
		_meter(numbers, float(current) / maxi(1, maximum), info[2])

	var chart := StatRadar.new()
	chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(chart)
	chart.configure(_data["stats"], _data["caps"])
	var legend := _row(status, 10)
	var spacing := Control.new()
	spacing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not _data["personality"].is_empty():
		legend.add_child(_label("性格　%s" % _data["personality"], 12, GOLD))
	legend.add_child(spacing)
	legend.add_child(_label("● 現在の能力値", 12, StatRadar.CURRENT))
	if not _data["caps"].is_empty():
		legend.add_child(_label("/  ● 育成上限", 12, StatRadar.CAP))

	_data_line(_body, "所持スキル", "累計ポイント")
	for book: Dictionary in _data["skills"]:
		_data_line(_body, book["name"], "%d SP" % book["spent"])
	if _data["skills"].is_empty():
		_body.add_child(_label("なし", 15, PAPER_MUTED))
	_data_line(_body, "アクセサリー", "なし")


func _build_individual() -> void:
	_body.add_child(_label("個体値", 17, PAPER_INK))
	_data_line(_body, "能力", "個体値 / 上限への補正")
	var values: Dictionary = _data["individual"]
	for i in STAT_KEYS.size():
		var key: String = STAT_KEYS[i]
		var raw := int(values.get(key, 0))
		var effect := MonsterTraining.individual_adjustment({"individual": values}, key)
		_list_line(STAT_NAMES[i], "%+d / %+d" % [raw, effect], PAPER_INK, "")
	var caption := _label("個体値は仲間になったときに決まり、6能力の合計は0。MP・守備力・かしこさの上限には2倍が反映される。", 14, PAPER_MUTED)
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(caption)


func _build_skills() -> void:
	var books: Array = _data["skills"]
	_section_title(books.size())
	if books.is_empty():
		_body.add_child(_label("所持スキルはありません。", 16, PAPER_MUTED))
		return
	var book: Dictionary = books[_subpage]
	_data_line(_body, book["name"], "累計 %d SP" % book["spent"])
	_data_line(_body, "特技や効果", "必要 SP")
	for step: Dictionary in book["nodes"]:
		var color := GREEN if step["learned"] else PAPER_MUTED
		_list_line(step["name"], str(step["sp"]), color, "習得済み" if step["learned"] else "")
	_data_line(_body, "所持スキルポイント", str(_data["sp"]))
	if _data["can_train"]:
		_body.add_child(_button("スキル割り振り", 130, func(): training_requested.emit(_roster[_index])))


func _build_traits() -> void:
	_section_title()
	_data_line(_body, "特性名", "習得条件")
	var traits: Array = _data["traits"]
	if traits.is_empty():
		_body.add_child(_label("登録された特性はありません。", 16, PAPER_MUTED))
		return
	for effect: Dictionary in traits:
		_list_line(effect["name"], effect["condition"], GREEN if effect["learned"] else PAPER_MUTED, "習得済み" if effect["learned"] else "未習得")


func _build_resistance() -> void:
	_section_title(RESISTANCE_PAGES.size())
	_data_line(_body, "属性・効果", "耐性")
	for entry in RESISTANCE_PAGES[_subpage]:
		var amount: int = _data["resistances"].get(entry[0], 0)
		var state := "普通"
		var color := PAPER_MUTED
		if amount < 0:
			state = "弱点"
			color = Color("#9a442d")
		elif amount > 0:
			state = "無効" if amount >= 100 else ("激減" if amount >= 50 else "軽減")
			color = GREEN
		_list_line(entry[0], str(amount), color, state, Color(entry[1]))


func _section_title(pages := 0) -> void:
	var stripe := _panel(_body, WindowStyle.plate(Vector4(9, 5, 6, 5)))
	var row := _row(stripe, 5)
	var title := _label(TAB_NAMES[_tab], 19, WindowStyle.INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	if pages > 1:
		var previous := _button("‹", 35, _set_subpage.bind(_subpage - 1), 31)
		previous.disabled = _subpage == 0
		row.add_child(previous)
		row.add_child(_label("%d / %d" % [_subpage + 1, pages], 14, GOLD))
		var following := _button("›", 35, _set_subpage.bind(_subpage + 1), 31)
		following.disabled = _subpage == pages - 1
		row.add_child(following)


func _list_line(title: String, value: String, color: Color, state: String, mark := Color.TRANSPARENT) -> void:
	var row := _row(_body, 8)
	row.custom_minimum_size.y = 21
	if mark.a > 0.0:
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(8, 8)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.add_theme_stylebox_override("panel", WindowStyle.frame(Vector4.ZERO, mark, Color.TRANSPARENT, 0))
		row.add_child(dot)
	var name := _label(title, 15, color)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name)
	if not state.is_empty():
		var tag := _label(state, 13, color)
		tag.custom_minimum_size.x = 72
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(tag)
	var number := _label(value, 15, PAPER_INK)
	number.custom_minimum_size.x = 36
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(number)


func _data_line(parent: Container, title: String, value: String, color := PAPER_INK) -> void:
	var row := _row(parent, 4)
	var name := _label(title, 14, color)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name)
	row.add_child(_label(value, 15, color))


func _meter(parent: Container, proportion: float, color: Color) -> void:
	var bar := ProgressBar.new()
	bar.custom_minimum_size.y = 7
	bar.max_value = 1.0
	bar.step = 0.0
	bar.value = proportion
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", WindowStyle.frame(Vector4.ZERO, Color("#2e2822"), Color.TRANSPARENT, 0))
	bar.add_theme_stylebox_override("fill", WindowStyle.frame(Vector4.ZERO, color, Color.TRANSPARENT, 0))
	parent.add_child(bar)


func _panel(parent: Container, style: StyleBox) -> VBoxContainer:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", style)
	parent.add_child(frame)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	frame.add_child(column)
	return column


func _row(parent: Container, separation: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", separation)
	parent.add_child(row)
	return row


func _label(title: String, pixels: int, color: Color) -> Label:
	var label := Label.new()
	label.text = title
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", color)
	return label


func _centered_label(title: String, pixels: int, color: Color) -> Label:
	var label := _label(title, pixels, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _button(title: String, width: float, call: Callable, height := 39) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size = Vector2(width, height)
	_style_button(button)
	button.pressed.connect(call)
	return button


func _style_button(button: Button, current := false) -> void:
	WindowStyle.apply_button(button, Vector4(8, 3, 8, 3), current)


func _art(minimum: Vector2) -> TextureRect:
	var art := TextureRect.new()
	art.custom_minimum_size = minimum
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return art


class StatRadar extends Control:
	const CURRENT := Color("#b7ead6")
	const CAP := Color("#ffe0a0")
	const RADIUS := 50.0

	var _stats: Dictionary
	var _caps: Dictionary
	var _limits: Dictionary

	func configure(stats: Dictionary, caps: Dictionary) -> void:
		_stats = stats
		_caps = caps
		for key in STAT_KEYS:
			_limits[key] = MonsterTraining.radar_limit(key)
		custom_minimum_size = Vector2(230, 180)
		queue_redraw()

	func _points(values: Dictionary, center: Vector2, radius: float) -> PackedVector2Array:
		var points := PackedVector2Array()
		for i in STAT_KEYS.size():
			var key: String = STAT_KEYS[i]
			var ray := Vector2.from_angle(TAU * i / STAT_KEYS.size() - PI / 2.0)
			var fraction := clampf(float(values.get(key, 0)) / _limits[key], 0.0, 1.0)
			points.append(center + ray * fraction * radius)
		return points

	func _draw() -> void:
		if _stats.is_empty():
			return
		var center := size * 0.5
		var axes := _points(_limits, center, RADIUS)
		for point in axes:
			draw_line(center, point, Color("#9b886d"), 0.8, true)
		_draw_outline(_points(_limits, center, RADIUS * 0.5), Color("#a88c63a0"), 0.8)
		_draw_outline(axes, Color("#c7a876"), 1.0)
		if not _caps.is_empty():
			var potential := _points(_caps, center, RADIUS)
			draw_colored_polygon(potential, Color("#cfaa5829"))
			_draw_outline(potential, CAP, 1.5)
			for point in potential:
				draw_circle(point, 2.0, CAP, true, -1.0, true)
		var current := _points(_stats, center, RADIUS)
		draw_colored_polygon(current, Color("#8ad2b88a"))
		_draw_outline(current, CURRENT, 1.3)
		for point in current:
			draw_circle(point, 1.2, CURRENT, true, -1.0, true)

		var font := ThemeDB.fallback_font
		for i in STAT_KEYS.size():
			var key: String = STAT_KEYS[i]
			var text_anchor := center + (axes[i] - center) / RADIUS * Vector2(105.0, 73.0)
			_chart_text(font, text_anchor - Vector2(0, 4), STAT_NAMES[i], 12, WindowStyle.INK)
			var number: int = _stats[key]
			var value := "%d / %d" % [number, _caps[key]] if _caps.has(key) else str(number)
			_chart_text(font, text_anchor + Vector2(0, 11), value, 12, GOLD)

	func _draw_outline(points: PackedVector2Array, color: Color, width: float) -> void:
		var closed := points.duplicate()
		closed.append(closed[0])
		draw_polyline(closed, color, width, true)

	func _chart_text(font: Font, center: Vector2, text: String, pixels: int, color: Color) -> void:
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x
		draw_string(font, center - Vector2(width / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, color)
