extends Control

const WindowStyle := preload("res://scripts/window_style.gd")

var kind := ""
var tone := WindowStyle.MUTED


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	offset_left = 5
	offset_right = 35
	offset_top = -15
	offset_bottom = 15


func _draw() -> void:
	var button := get_parent() as Button
	var ink := WindowStyle.DISABLED if button.disabled else tone
	match kind:
		"cursor":
			draw_colored_polygon(PackedVector2Array([Vector2(10, 8), Vector2(21, 15), Vector2(10, 22)]), ink)
		"attack":
			_path([Vector2(9, 21), Vector2(20, 10), Vector2(21, 7), Vector2(18, 8), Vector2(10, 17)], ink)
			_path([Vector2(8, 15), Vector2(15, 22)], ink)
		"orders":
			for y in [10, 15, 20]:
				draw_circle(Vector2(10, y), 1.0, ink)
				draw_line(Vector2(13, y), Vector2(21, y), ink, 1.7, true)
		"tactic":
			_path([Vector2(8, 22), Vector2(8, 8), Vector2(22, 8), Vector2(18, 13), Vector2(22, 17), Vector2(8, 17)], ink)
		"confirm":
			_path([Vector2(7, 15), Vector2(12, 20), Vector2(23, 9)], ink)
		"skill":
			_path([Vector2(15, 6), Vector2(17, 13), Vector2(24, 15), Vector2(17, 17), Vector2(15, 24), Vector2(13, 17), Vector2(6, 15), Vector2(13, 13), Vector2(15, 6)], ink)
		"heal":
			_path([Vector2(12, 8), Vector2(18, 8), Vector2(18, 12), Vector2(22, 12), Vector2(22, 18), Vector2(18, 18), Vector2(18, 22), Vector2(12, 22), Vector2(12, 18), Vector2(8, 18), Vector2(8, 12), Vector2(12, 12), Vector2(12, 8)], ink)
		"flame":
			_path([Vector2(15, 6), Vector2(21, 13), Vector2(22, 17), Vector2(18, 23), Vector2(12, 23), Vector2(8, 18), Vector2(9, 14), Vector2(12, 17), Vector2(15, 12), Vector2(15, 6)], ink)
		"guard":
			_path([Vector2(9, 9), Vector2(21, 9), Vector2(20, 17), Vector2(15, 22), Vector2(10, 17), Vector2(9, 9)], ink)
			draw_line(Vector2(15, 11), Vector2(15, 18), ink, 1.3, true)
		"recruit":
			_path([Vector2(8, 13), Vector2(11, 9), Vector2(15, 12), Vector2(19, 9), Vector2(22, 13), Vector2(15, 21), Vector2(8, 13)], ink)
		"fruit":
			draw_arc(Vector2(13, 17), 5, 0, TAU, 20, ink, 1.6, true)
			draw_arc(Vector2(19, 16), 4, -1.1, 2.0, 12, ink, 1.6, true)
			_path([Vector2(14, 13), Vector2(16, 8), Vector2(20, 7)], ink)
		"leave":
			_path([Vector2(11, 9), Vector2(6, 15), Vector2(11, 21)], ink)
			_path([Vector2(7, 15), Vector2(22, 15), Vector2(22, 9)], ink)
		"menu":
			for y in [9, 15, 21]:
				draw_line(Vector2(8, y), Vector2(22, y), ink, 1.8, true)
		"party":
			draw_circle(Vector2(12, 11), 3, ink, false, 1.5, true)
			draw_circle(Vector2(20, 13), 2.5, ink, false, 1.5, true)
			draw_arc(Vector2(12, 22), 5, PI, TAU, 12, ink, 1.5, true)
			draw_arc(Vector2(21, 22), 3.5, PI, TAU, 10, ink, 1.5, true)
		"book":
			_path([Vector2(15, 22), Vector2(8, 20), Vector2(8, 8), Vector2(15, 10), Vector2(22, 8), Vector2(22, 20), Vector2(15, 22), Vector2(15, 10)], ink)
		"map":
			_path([Vector2(8, 22), Vector2(8, 10), Vector2(13, 8), Vector2(17, 10), Vector2(22, 8), Vector2(22, 20), Vector2(17, 22), Vector2(13, 20), Vector2(8, 22)], ink)
			draw_line(Vector2(13, 8), Vector2(13, 20), ink, 1.3, true)
			draw_line(Vector2(17, 10), Vector2(17, 22), ink, 1.3, true)
		"camera":
			_path([Vector2(7, 11), Vector2(11, 11), Vector2(13, 8), Vector2(17, 8), Vector2(19, 11), Vector2(23, 11), Vector2(23, 21), Vector2(7, 21), Vector2(7, 11)], ink)
			draw_circle(Vector2(15, 16), 3, ink, false, 1.5, true)
		"save":
			draw_rect(Rect2(8, 8, 14, 14), ink, false, 1.5)
			_path([Vector2(11, 8), Vector2(11, 13), Vector2(19, 13), Vector2(19, 8)], ink)
			_path([Vector2(11, 22), Vector2(11, 17), Vector2(19, 17), Vector2(19, 22)], ink)


func _path(points: Array, tint: Color) -> void:
	draw_polyline(PackedVector2Array(points), tint, 1.6, true)
