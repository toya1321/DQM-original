extends Control

signal marker_entered(marker: Dictionary)

const STEP_TIME := 0.135

var player := Vector2i.ZERO
var terrain: Array = []
var markers: Dictionary = {}
var portraits: Dictionary = {}
var ground := Color("#4d7353")
var path_color := Color("#8b8162")
var water := Color("#315f72")
var stone := Color("#384944")

var _display_position := Vector2.ZERO
var _walk_tween: Tween
var _direction := Vector2i.DOWN


func _ready() -> void:
	clip_contents = true
	resized.connect(queue_redraw)


func set_area(area: Dictionary, tile: Vector2i, area_markers: Dictionary) -> void:
	stop_walking()
	terrain = area["terrain"]
	markers = area_markers
	match area["palette"]:
		"camp":
			ground = Color("#4d7353")
			path_color = Color("#a3946d")
			water = Color("#325d70")
			stone = Color("#40534a")
		"ridge":
			ground = Color("#476b46")
			path_color = Color("#978660")
			water = Color("#345f6a")
			stone = Color("#354f3c")
		"shore":
			ground = Color("#747a60")
			path_color = Color("#b09a70")
			water = Color("#306779")
			stone = Color("#435654")
	player = tile if can_stand(tile) else Vector2i.ZERO
	_display_position = Vector2(player)
	_direction = Vector2i.DOWN
	queue_redraw()


func stop_walking() -> void:
	if _walk_tween and _walk_tween.is_running():
		_walk_tween.kill()
	_display_position = Vector2(player)
	queue_redraw()


func can_stand(tile: Vector2i) -> bool:
	if tile.y < 0 or tile.y >= terrain.size() or tile.x < 0:
		return false
	var row: String = terrain[tile.y]
	return tile.x < row.length() and row[tile.x] in ["g", "."]


func walk(direction: Vector2i) -> void:
	if _walk_tween and _walk_tween.is_running():
		return
	if absi(direction.x) + absi(direction.y) == 1:
		_move_to(player + direction)


func _move_to(target: Vector2i) -> void:
	if not can_stand(target):
		return
	_direction = target - player
	if markers.has(target):
		marker_entered.emit(markers[target])
		return
	player = target
	_walk_tween = create_tween()
	_walk_tween.tween_method(_set_display_position, _display_position, Vector2(player), STEP_TIME)


func _set_display_position(position_in_tiles: Vector2) -> void:
	_display_position = position_in_tiles
	queue_redraw()


func _cell_size() -> float:
	return maxf(1.0, floorf(minf(size.x / terrain[0].length(), size.y / terrain.size())))


func _origin(cell: float) -> Vector2:
	return ((size - Vector2(terrain[0].length(), terrain.size()) * cell) * 0.5).floor()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#142524"))
	if terrain.is_empty():
		return
	var cell := _cell_size()
	var origin := _origin(cell)
	for y in terrain.size():
		for x in terrain[y].length():
			_draw_tile(Vector2i(x, y), Vector2(x, y) * cell + origin, cell)
	draw_rect(Rect2(origin - Vector2.ONE, Vector2(terrain[0].length(), terrain.size()) * cell + Vector2(2, 2)), Color("#9c986b"), false)
	for tile in markers:
		_draw_marker(markers[tile], origin + (Vector2(tile) + Vector2(0.5, 0.5)) * cell, cell)
	_draw_player(origin + (_display_position + Vector2(0.5, 0.5)) * cell, cell)


func _draw_tile(tile: Vector2i, p: Vector2, cell: float) -> void:
	var kind: String = terrain[tile.y][tile.x]
	var shade := float(posmod(tile.x * 17 + tile.y * 13 + tile.x * tile.y, 7)) / 100.0
	var bounds := Rect2(p, Vector2.ONE * cell)
	match kind:
		"~":
			draw_rect(bounds, water.lightened(shade))
			draw_line(p + Vector2(0.18, 0.36) * cell, p + Vector2(0.66, 0.36) * cell, water.lightened(0.21), 1)
			draw_line(p + Vector2(0.46, 0.74) * cell, p + Vector2(0.84, 0.74) * cell, water.lightened(0.13), 1)
		"#":
			draw_rect(bounds, stone.darkened(shade))
			draw_rect(Rect2(p + Vector2(0.13, 0.26) * cell, Vector2(0.68, 0.57) * cell), stone.lightened(0.12))
			draw_rect(Rect2(p + Vector2(0.22, 0.16) * cell, Vector2(0.52, 0.38) * cell), stone.lightened(0.24))
			draw_rect(Rect2(p + Vector2(0.25, 0.20) * cell, Vector2(0.31, 0.09) * cell), stone.lightened(0.34))
		".":
			draw_rect(bounds, path_color.darkened(shade))
			draw_rect(Rect2(p + Vector2(0.14, 0.33) * cell, Vector2(0.22, 0.09) * cell), path_color.lightened(0.13))
			draw_rect(Rect2(p + Vector2(0.67, 0.74) * cell, Vector2(0.13, 0.07) * cell), path_color.darkened(0.16))
		_:
			draw_rect(bounds, ground.darkened(shade))
			var tuft := p + Vector2(0.26 + shade * 5, 0.72) * cell
			draw_line(tuft, tuft - Vector2(0.10, 0.16) * cell, ground.lightened(0.19), 2)
			draw_line(tuft, tuft + Vector2(0.09, -0.22) * cell, ground.lightened(0.29), 2)
			if shade > 0.045:
				draw_rect(Rect2(p + Vector2(0.65, 0.26) * cell, Vector2.ONE * cell * 0.075), Color("#d5bb85"))


func _draw_marker(marker: Dictionary, center: Vector2, cell: float) -> void:
	var kind: String = marker["kind"]
	var tint := Color("#edc382")
	match kind:
		"wild", "guardian":
			tint = Color("#f18e78") if kind == "guardian" else Color("#e2d58d")
			draw_circle(center, cell * 0.43, Color("#203531"))
			draw_arc(center, cell * 0.40, 0, TAU, 20, tint, 2, true)
			var art: Texture2D = portraits.get(marker["species"])
			if art != null:
				var extent := Vector2.ONE * cell * 0.90
				draw_texture_rect(art, Rect2(center - extent / 2, extent), false)
		"portal":
			if marker.get("locked", false):
				tint = Color("#aaa69b")
			draw_rect(Rect2(center - Vector2(0.44, 0.41) * cell, Vector2(0.88, 0.86) * cell), Color("#354745"))
			draw_rect(Rect2(center - Vector2(0.32, 0.33) * cell, Vector2(0.64, 0.75) * cell), tint)
			draw_rect(Rect2(center - Vector2(0.22, 0.22) * cell, Vector2(0.44, 0.64) * cell), Color("#36464c") if marker.get("locked", false) else Color("#467579"))
			draw_rect(Rect2(center - Vector2(0.13, -0.03) * cell, Vector2(0.26, 0.17) * cell), tint.darkened(0.16))
		"rest", "fusion":
			tint = Color("#b7d9be") if kind == "rest" else Color("#d9bbdc")
			draw_rect(Rect2(center - Vector2(0.33, 0.14) * cell, Vector2(0.66, 0.48) * cell), Color("#d2bb90"))
			draw_colored_polygon(PackedVector2Array([center + Vector2(-0.47, -0.08) * cell, center + Vector2(0, -0.49) * cell, center + Vector2(0.47, -0.08) * cell]), tint.darkened(0.30))
			draw_rect(Rect2(center - Vector2(0.105, 0.0) * cell, Vector2(0.21, 0.34) * cell), Color("#57484c"))
	if marker.has("label"):
		var font := ThemeDB.fallback_font
		var label: String = marker["label"]
		var label_width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		var label_y := center.y + cell * 0.79
		if label_y + 6 > size.y:
			label_y = center.y - cell * 0.43
		var baseline := Vector2(center.x - label_width / 2, label_y)
		draw_rect(Rect2(baseline + Vector2(-5, -14), Vector2(label_width + 10, 20)), Color("#172929"))
		draw_string(font, baseline, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, tint)


func _draw_player(center: Vector2, cell: float) -> void:
	var p := center.round()
	draw_rect(Rect2(p + Vector2(-0.28, 0.26) * cell, Vector2(0.56, 0.15) * cell), Color("#243731"))
	draw_rect(Rect2(p + Vector2(-0.20, 0.13) * cell, Vector2(0.40, 0.20) * cell), Color("#524460"))
	draw_rect(Rect2(p + Vector2(-0.22, -0.03) * cell, Vector2(0.44, 0.26) * cell), Color("#bf7459"))
	draw_rect(Rect2(p + Vector2(-0.18, -0.22) * cell, Vector2(0.36, 0.27) * cell), Color("#f1c895"))
	draw_rect(Rect2(p + Vector2(-0.27, -0.24) * cell, Vector2(0.54, 0.10) * cell), Color("#493d57"))
	draw_rect(Rect2(p + Vector2(-0.17, -0.38) * cell, Vector2(0.34, 0.16) * cell), Color("#807196"))
	if _direction != Vector2i.UP:
		var eye_offset := float(_direction.x) * 0.07
		for eye in [-0.10, 0.06]:
			draw_rect(Rect2(p + Vector2(eye + eye_offset, -0.09) * cell, Vector2.ONE * cell * 0.055), Color("#432f39"))
