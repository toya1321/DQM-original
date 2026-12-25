extends VBoxContainer

signal species_selected(id: String)
signal exit_requested

const WindowStyle := preload("res://scripts/window_style.gd")
const MonsterPreview := preload("res://scripts/monster_preview.gd")
const PAPER_INK := Color("#30271e")
const PAPER_MUTED := Color("#4d3829")
const OWNED := Color("#8edac1")
const COLUMN_COUNT := 6
const PAGE_SIZE := 24
const FAMILIES := {
	"スライム系": [Color("#75bdf4"), preload("res://assets/ui/families/slime.png")],
	"ドラゴン系": [Color("#eea675"), preload("res://assets/ui/families/dragon.png")],
	"自然系": [Color("#a7cc89"), preload("res://assets/ui/families/nature.png")],
	"魔獣系": [Color("#e3bc79"), preload("res://assets/ui/families/beast.png")],
	"物質系": [Color("#aeb9e7"), preload("res://assets/ui/families/material.png")],
	"悪魔系": [Color("#d8a3d9"), preload("res://assets/ui/families/demon.png")],
	"ゾンビ系": [Color("#a8bdc7"), preload("res://assets/ui/families/undead.png")],
	"？？？系": [Color("#e3d3a1"), preload("res://assets/ui/families/special.png")],
}
enum Filter { ALL, SEEN, OWNED, UNSEEN }

var _entries: Array[Dictionary]
var _by_number: Dictionary = {}
var _max_number := 0
var _portrait_for: Callable
var _filter := Filter.ALL
var _page := 0
var _selected := ""
var _back: Button
var _overview: HBoxContainer
var _detail: HBoxContainer
var _grid: GridContainer
var _empty_filter: Label
var _previous: Button
var _next: Button
var _page_label: Label
var _heading: Label
var _status: Label
var _details: VBoxContainer
var _undiscovered: PanelContainer
var _preview: MonsterPreview


func configure(entries: Array[Dictionary], selected: String, portrait_for: Callable) -> void:
	_entries = entries
	_selected = selected
	_portrait_for = portrait_for
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 12)
	for entry in entries:
		var number := int(entry["number"])
		_by_number[number] = entry
		_max_number = maxi(_max_number, number)
		if entry["id"] == selected:
			_page = (number - 1) / PAGE_SIZE

	var header := HBoxContainer.new()
	var header_board := PanelContainer.new()
	header_board.add_theme_stylebox_override("panel", WindowStyle.plate(Vector4(14, 6, 6, 6)))
	add_child(header_board)
	header_board.add_child(header)
	var title := _label("モンスターライブラリ", 25, WindowStyle.INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(title)
	_back = _button("フィールドへ", 118, _go_back)
	header.add_child(_back)

	_build_overview()
	_paint_grid()


func _build_overview() -> void:
	_overview = HBoxContainer.new()
	_overview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_overview.add_theme_constant_override("separation", 14)
	add_child(_overview)

	var catalog := VBoxContainer.new()
	catalog.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	catalog.add_theme_constant_override("separation", 8)
	_overview.add_child(catalog)
	var toolbar := HBoxContainer.new()
	toolbar.add_theme_constant_override("separation", 8)
	catalog.add_child(toolbar)
	_previous = _button("‹", 45, _change_page.bind(-1))
	toolbar.add_child(_previous)
	_page_label = _label("", 17, PAPER_INK)
	_page_label.custom_minimum_size.x = 76
	_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toolbar.add_child(_page_label)
	_next = _button("›", 45, _change_page.bind(1))
	toolbar.add_child(_next)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toolbar.add_child(spacer)

	var filter := OptionButton.new()
	_style_button(filter, Vector4(12, 4, 12, 4))
	filter.get_popup().add_theme_stylebox_override("panel", WindowStyle.plate(Vector4(6, 5, 6, 5)))
	filter.get_popup().add_theme_constant_override("v_separation", 12)
	for title in ["すべて", "発見済み", "仲間にした", "未発見"]:
		filter.add_item(title)
	filter.custom_minimum_size.x = 151
	toolbar.add_child(filter)
	filter.item_selected.connect(_set_filter)

	_grid = GridContainer.new()
	_grid.columns = COLUMN_COUNT
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 7)
	_grid.add_theme_constant_override("v_separation", 7)
	var tray := PanelContainer.new()
	tray.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tray.add_theme_stylebox_override("panel", WindowStyle.plate(Vector4(8, 8, 8, 8)))
	catalog.add_child(tray)
	tray.add_child(_grid)
	_empty_filter = _label("該当するまものはいません。", 17, WindowStyle.INK)
	_empty_filter.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_empty_filter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty_filter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tray.add_child(_empty_filter)

	var legend := _label("？ 未発見    — 未収録", 13, PAPER_MUTED)
	catalog.add_child(legend)
	_build_progress()


func _set_filter(index: int) -> void:
	_filter = index as Filter
	_page = 0
	_paint_grid()


func _change_page(change: int) -> void:
	_page += change
	_paint_grid()


func _paint_grid() -> void:
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()

	var filtered: Array[Dictionary] = []
	if _filter != Filter.ALL:
		for entry in _entries:
			if (_filter == Filter.OWNED and entry["owned"]) or (_filter == Filter.SEEN and entry["seen"]) or (_filter == Filter.UNSEEN and not entry["seen"]):
				filtered.append(entry)
	var slot_count := _max_number if _filter == Filter.ALL else filtered.size()
	var pages := maxi(1, ceili(float(slot_count) / PAGE_SIZE))
	_page = clampi(_page, 0, pages - 1)
	_previous.disabled = _page == 0
	_next.disabled = _page + 1 >= pages
	_page_label.text = "%02d / %02d" % [_page + 1, pages]
	_empty_filter.visible = slot_count == 0
	_grid.visible = slot_count > 0
	if slot_count == 0:
		return
	var first := _page * PAGE_SIZE
	for index in range(first, first + PAGE_SIZE):
		if _filter == Filter.ALL:
			_grid.add_child(_tile(_by_number.get(index + 1, {}), index + 1))
		elif index < filtered.size():
			_grid.add_child(_tile(filtered[index], int(filtered[index]["number"])))
		else:
			_grid.add_child(_tile({}, 0))


func _tile(entry: Dictionary, number: int) -> Button:
	var tile := Button.new()
	tile.custom_minimum_size = Vector2(74, 76)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tile.disabled = entry.is_empty()
	var seen := bool(entry.get("seen", false))
	var owned := bool(entry.get("owned", false))
	var selected := String(entry.get("id", "")) == _selected and not entry.is_empty()
	WindowStyle.apply_button(tile, Vector4.ZERO, selected)

	var padding := MarginContainer.new()
	padding.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(padding)
	padding.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["top", "bottom", "right", "left"]:
		padding.add_theme_constant_override("margin_" + side, 4)
	var content := VBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation", 0)
	padding.add_child(content)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(top)
	var index := _label("%03d" % number if number > 0 else "", 14, WindowStyle.DISABLED if tile.disabled else (WindowStyle.ACCENT if seen else WindowStyle.MUTED))
	index.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(index)
	if seen:
		top.add_child(_label("✓" if owned else "発見", 14 if owned else 11, OWNED if owned else WindowStyle.ACCENT))
		var portrait := TextureRect.new()
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		portrait.texture = _portrait_for.call(entry["id"])
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
		content.add_child(portrait)
		var name := _label(entry["name"], 13, WindowStyle.INK)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		content.add_child(name)
	else:
		var mark := _label("?" if not entry.is_empty() else ("—" if number > 0 else ""), 29 if not entry.is_empty() else 18, WindowStyle.INK if not entry.is_empty() else WindowStyle.DISABLED)
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		mark.size_flags_vertical = Control.SIZE_EXPAND_FILL
		content.add_child(mark)
	if not entry.is_empty():
		tile.pressed.connect(_show_entry.bind(entry))
		tile.tooltip_text = String(entry["name"]) if seen else "未発見"
	return tile


func _build_progress() -> void:
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 370
	right.add_theme_constant_override("separation", 9)
	_overview.add_child(right)
	var families: Dictionary = {}
	for family in FAMILIES:
		families[family] = Vector2i.ZERO
	var individuals := 0
	var recruited := 0
	for entry in _entries:
		var family: String = entry["family"]
		var tally: Vector2i = families.get(family, Vector2i.ZERO)
		tally += Vector2i(int(entry["owned"]), 1)
		families[family] = tally
		individuals += int(entry["owned_count"])
		recruited += int(entry["owned"])
	var counter := _pane(right, WindowStyle.plate(Vector4(12, 10, 12, 10)))
	var total := HBoxContainer.new()
	counter.add_child(total)
	var caption := _label("仲間にしたモンスター数", 17, WindowStyle.INK)
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	total.add_child(caption)
	total.add_child(_label("%d 体" % individuals, 23, WindowStyle.INK))
	var column := _pane(right, WindowStyle.paper(Vector4(12, 10, 12, 10)))
	column.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 6)
	column.add_child(_label("仲間にした種族", 18, PAPER_INK))
	for family in families:
		var appearance: Array = FAMILIES.get(family, [WindowStyle.ACCENT, null])
		_add_progress(column, family, families[family], appearance[0], appearance[1])
	column.add_child(HSeparator.new())
	_add_progress(column, "合計", Vector2i(recruited, _entries.size()), OWNED)


func _add_progress(parent: VBoxContainer, title: String, count: Vector2i, color: Color, icon: Texture2D = null) -> void:
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	if icon != null:
		var badge := TextureRect.new()
		badge.texture = icon
		badge.custom_minimum_size = Vector2(28, 28)
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(badge)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	content.add_theme_constant_override("separation", 2)
	row.add_child(content)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	content.add_child(line)
	var name := _label(title, 15, PAPER_INK)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(name)
	var percentage := float(count.x) / maxi(count.y, 1)
	var percent_text := String.num(percentage * 100.0, 1).trim_suffix(".0") + "%" if count.y > 0 else "—"
	line.add_child(_label(percent_text, 15, PAPER_INK if count.y > 0 else PAPER_MUTED))
	var amount := _label("%d / %d 種" % [count.x, count.y], 14, PAPER_MUTED)
	amount.custom_minimum_size.x = 74
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.add_child(amount)
	var bar := ProgressBar.new()
	bar.custom_minimum_size.y = 5
	bar.max_value = 1.0
	bar.step = 0.0
	bar.value = percentage
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", WindowStyle.frame(Vector4.ZERO, Color("#654a36"), Color.TRANSPARENT, 0))
	bar.add_theme_stylebox_override("fill", WindowStyle.frame(Vector4.ZERO, color, Color.TRANSPARENT, 0))
	content.add_child(bar)


func _button(title: String, width: float, action: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size = Vector2(width, 40)
	_style_button(button, Vector4(8, 3, 8, 3))
	button.pressed.connect(action)
	return button


func _go_back() -> void:
	if is_instance_valid(_detail) and _detail.visible:
		_detail.hide()
		_overview.show()
		_back.text = "フィールドへ"
		_paint_grid()
	else:
		exit_requested.emit()


func _build_detail() -> void:
	_detail = HBoxContainer.new()
	_detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_detail)
	var column := _pane(_detail, WindowStyle.plate(Vector4(12, 10, 12, 10)))
	column.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var header := HBoxContainer.new()
	column.add_child(header)
	_heading = _label("", 26, WindowStyle.INK)
	_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_heading)
	_status = _label("", 16, WindowStyle.ACCENT)
	header.add_child(_status)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	column.add_child(body)

	var showcase := VBoxContainer.new()
	showcase.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	showcase.add_theme_constant_override("separation", 5)
	body.add_child(showcase)
	_preview = MonsterPreview.new()
	_preview.background = Color("#eee5cf")
	_preview.platform_color = Color("#b6a274")
	_preview.custom_minimum_size = Vector2(240, 228)
	_preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	showcase.add_child(_preview)
	var hint := _label("ドラッグで回転", 14, WindowStyle.MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	showcase.add_child(hint)
	_preview.visibility_changed.connect(func(): hint.visible = _preview.visible)
	_undiscovered = PanelContainer.new()
	_undiscovered.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_undiscovered.add_theme_stylebox_override("panel", WindowStyle.plate(Vector4(12, 12, 12, 12)))
	var empty := _label("このまものとはまだ出会っていない。", 17, WindowStyle.MUTED)
	empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_undiscovered.add_child(empty)
	showcase.add_child(_undiscovered)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.x = 304
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	body.add_child(scroll)
	_details = VBoxContainer.new()
	_details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_details.add_theme_constant_override("separation", 9)
	scroll.add_child(_details)


func _show_entry(entry: Dictionary) -> void:
	if not is_instance_valid(_detail):
		_build_detail()
	_overview.hide()
	_detail.show()
	_back.text = "一覧へ"
	_selected = entry["id"]
	species_selected.emit(_selected)
	var seen: bool = entry["seen"]
	_heading.text = "No. %03d  %s" % [int(entry["number"]), entry["name"] if seen else "？？？"]
	_status.text = "仲間にした" if entry["owned"] else ("発見済み" if seen else "未発見")
	for child in _details.get_children():
		_details.remove_child(child)
		child.queue_free()
	_preview.visible = seen
	_undiscovered.visible = not seen
	_details.get_parent().visible = seen
	if not seen:
		_preview.clear_species()
		return
	_preview.set_species(entry["id"])

	var facts := GridContainer.new()
	facts.columns = 2
	facts.add_theme_constant_override("h_separation", 18)
	facts.add_theme_constant_override("v_separation", 6)
	_details.add_child(facts)
	for field in [["系統", "family"], ["ランク", "rank"], ["サイズ", "size"], ["タイプ", "habitat"], ["出現場所", "area"]]:
		facts.add_child(_label(field[0], 15, WindowStyle.MUTED))
		facts.add_child(_label(entry[field[1]], 17, WindowStyle.INK))
	_details.add_child(HSeparator.new())
	_details.add_child(_label("解説", 16, WindowStyle.ACCENT))
	var description := _label(entry["description"], 17, WindowStyle.INK)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_details.add_child(description)


static func paper_style() -> StyleBoxTexture:
	return WindowStyle.paper(Vector4(14, 14, 14, 14))


func _style_button(button: Button, padding: Vector4) -> void:
	WindowStyle.apply_button(button, padding)


func _pane(parent: Container, style: StyleBox) -> VBoxContainer:
	var pane := PanelContainer.new()
	pane.add_theme_stylebox_override("panel", style)
	parent.add_child(pane)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 9)
	pane.add_child(column)
	return column


func _label(content: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = content
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
