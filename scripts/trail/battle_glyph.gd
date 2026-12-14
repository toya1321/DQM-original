extends Control

var kind := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	offset_left = 13
	offset_right = 43
	offset_top = -15
	offset_bottom = 15


func _draw() -> void:
	var button := get_parent() as Button
	var ink := Color("#829592") if button.disabled else Color("#e8c389")
	var c := Vector2(15, 15)
	draw_circle(c, 13, Color("#132e31"), true, -1, true)
	draw_arc(c, 12.5, 0, TAU, 28, ink.darkened(0.30), 1, true)
	match kind:
		"attack":
			_path([Vector2(9, 21), Vector2(20, 10), Vector2(21, 7), Vector2(18, 8), Vector2(10, 17)], ink)
			_path([Vector2(8, 15), Vector2(15, 22)], ink)
		"orders":
			for y in [10, 15, 20]:
				draw_circle(Vector2(10, y), 1.0, ink)
				draw_line(Vector2(13, y), Vector2(21, y), ink, 1.7, true)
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


func _path(points: Array, tint: Color) -> void:
	draw_polyline(PackedVector2Array(points), tint, 1.6, true)
