extends Control

signal encounter_requested(species: String)

const COLS := 22
const ROWS := 10
const START := Vector2i(2, 7)
const HUT := Vector2i(2, 8)
const WATER := [
	Vector2i(4, 0), Vector2i(5, 0), Vector2i(6, 0), Vector2i(7, 0),
	Vector2i(4, 1), Vector2i(5, 1), Vector2i(6, 1), Vector2i(5, 2),
	Vector2i(15, 6), Vector2i(16, 6), Vector2i(17, 6), Vector2i(18, 6),
	Vector2i(15, 7), Vector2i(16, 7), Vector2i(17, 7), Vector2i(18, 7),
	Vector2i(16, 8), Vector2i(17, 8),
]
const ROCKS := [
	Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(0, 2),
	Vector2i(10, 0), Vector2i(11, 0), Vector2i(12, 0), Vector2i(11, 1),
	Vector2i(19, 1), Vector2i(20, 1), Vector2i(21, 1), Vector2i(21, 2),
	Vector2i(11, 5), Vector2i(12, 5), Vector2i(12, 6), Vector2i(13, 6),
	Vector2i(0, 8), Vector2i(0, 9), Vector2i(1, 9), Vector2i(7, 9),
	Vector2i(8, 9), Vector2i(9, 9), Vector2i(20, 9), Vector2i(21, 9),
]

var player := START
var captured: Array[String] = []
var portraits: Dictionary = {}
var encounters: Dictionary = {}


func _ready() -> void:
	clip_contents = true
	resized.connect(queue_redraw)


func walk(direction: Vector2i) -> void:
	var target := player + direction
	if not can_stand(target):
		return
	if encounters.has(target):
		encounter_requested.emit(encounters[target])
		return
	player = target
	queue_redraw()


func can_stand(tile: Vector2i) -> bool:
	return Rect2i(0, 0, COLS, ROWS).has_point(tile) and tile not in WATER and tile not in ROCKS


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	var cell := _cell_size()
	var target := Vector2i(((click.position - _origin(cell)) / cell).floor())
	var direction := target - player
	if absi(direction.x) + absi(direction.y) == 1:
		walk(direction)
		accept_event()


func _cell_size() -> float:
	return maxf(1.0, floorf(minf(size.x / COLS, size.y / ROWS)))


func _origin(cell: float) -> Vector2:
	return ((size - Vector2(COLS, ROWS) * cell) * 0.5).floor()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0c2223"))
	var cell := _cell_size()
	var origin := _origin(cell)
	var grass := [Color("#21614e"), Color("#236650"), Color("#286b53"), Color("#215b4d")]
	for y in range(ROWS):
		for x in range(COLS):
			var tile := Vector2i(x, y)
			var p := origin + Vector2(tile) * cell
			var variation := (x * 13 + y * 7 + x * y) % grass.size()
			draw_rect(Rect2(p, Vector2.ONE * cell), grass[variation])
			if tile in WATER:
				_draw_water(p, cell, variation)
			elif tile in ROCKS:
				_draw_tree(p, cell, variation)
			elif y == 7 or (x == 9 and y > 2) or (y == 3 and x >= 3 and x <= 18):
				draw_rect(Rect2(p + Vector2.ONE * cell * 0.09, Vector2.ONE * cell * 0.82), Color("#778354"))
				draw_circle(p + Vector2(cell * 0.31, cell * 0.62), cell * 0.031, Color("#b4aa70"))
			else:
				var tuft := p + Vector2(cell * (0.27 + 0.13 * variation), cell * 0.73)
				draw_line(tuft, tuft + Vector2(-0.09, -0.15) * cell, Color("#438e6a"), 2.0)
				draw_line(tuft, tuft + Vector2(0.08, -0.19) * cell, Color("#51a97e"), 2.0)
				if (x + y * 2) % 11 == 0:
					draw_circle(tuft + Vector2(0.12, -0.22) * cell, cell * 0.045, Color("#e4bf7c"))
	_draw_hut(origin + Vector2(HUT) * cell, cell)
	for tile in encounters:
		var species: String = encounters[tile]
		var center := origin + (Vector2(tile) + Vector2(0.5, 0.54)) * cell
		var alpha := 0.42 if species in captured else 1.0
		draw_circle(center, cell * 0.42, Color(0.045, 0.16, 0.15, 0.82))
		draw_arc(center, cell * 0.41, 0.0, TAU, 24, Color(0.99, 0.77, 0.45, alpha), 1.5, true)
		var portrait: Texture2D = portraits.get(species)
		if portrait != null:
			var extent := Vector2.ONE * cell * 0.88
			draw_texture_rect(portrait, Rect2(center - extent * 0.5, extent), false, Color(1, 1, 1, alpha))
	_draw_player(origin + (Vector2(player) + Vector2(0.5, 0.5)) * cell, cell)


func _draw_water(p: Vector2, cell: float, variation: int) -> void:
	draw_rect(Rect2(p, Vector2.ONE * cell), Color("#235468"))
	var wave := p + Vector2(0.2, 0.34 + variation * 0.12) * cell
	draw_line(wave, wave + Vector2(0.55, 0.0) * cell, Color("#479496"), 2.0)
	draw_line(wave + Vector2(0.08, 0.1) * cell, wave + Vector2(0.35, 0.1) * cell, Color("#34727d"), 1.0)


func _draw_tree(p: Vector2, cell: float, variation: int) -> void:
	var center := p + Vector2(0.5, 0.44) * cell
	draw_circle(center + Vector2(0.02, 0.16) * cell, cell * 0.37, Color("#143e38"))
	draw_rect(Rect2(center + Vector2(-0.06, 0.15) * cell, Vector2(0.14, 0.29) * cell), Color("#6b614b"))
	draw_circle(center, cell * 0.36, Color("#164b43"))
	draw_circle(center + Vector2(-0.1, -0.11) * cell, cell * 0.25, Color("#327458").lightened(0.025 * variation))
	draw_circle(center + Vector2(0.06, -0.16) * cell, cell * 0.17, Color("#3b8665"))


func _draw_hut(p: Vector2, cell: float) -> void:
	draw_rect(Rect2(p + Vector2(0.14, 0.35) * cell, Vector2(0.72, 0.58) * cell), Color("#a88460"))
	draw_colored_polygon(PackedVector2Array([p + Vector2(0.03, 0.48) * cell, p + Vector2(0.5, 0.03) * cell, p + Vector2(0.96, 0.48) * cell]), Color("#d59661"))
	draw_rect(Rect2(p + Vector2(0.39, 0.61) * cell, Vector2(0.22, 0.32) * cell), Color("#47353a"))
	draw_rect(Rect2(p + Vector2(0.21, 0.57) * cell, Vector2(0.13, 0.14) * cell), Color("#f8d782"))


func _draw_player(center: Vector2, cell: float) -> void:
	draw_circle(center + Vector2(0.0, 0.29) * cell, cell * 0.24, Color("#173a3d"))
	draw_rect(Rect2(center + Vector2(-0.18, 0.02) * cell, Vector2(0.36, 0.28) * cell), Color("#ba694b"))
	draw_circle(center, cell * 0.206, Color("#f3c690"))
	draw_rect(Rect2(center + Vector2(-0.25, -0.16) * cell, Vector2(0.50, 0.12) * cell), Color("#473c55"))
	draw_rect(Rect2(center + Vector2(-0.16, -0.29) * cell, Vector2(0.32, 0.17) * cell), Color("#655470"))
	draw_circle(center + Vector2(0.064, 0.013) * cell, cell * 0.025, Color("#392f3b"))
