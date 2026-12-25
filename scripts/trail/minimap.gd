extends Control

const Layout := preload("res://scripts/trail/field_layout.gd")
const FieldMap := preload("res://scripts/trail/field_map.gd")
const WindowStyle := preload("res://scripts/window_style.gd")
const TownMap := preload("res://scripts/trail/town_map.gd")
const SPAN := 46.0

var field: Node3D
var land: ImageTexture
var _location := Vector2.INF
var _area := ""
var _heading := Vector2.UP
var _chart := Rect2()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	resized.connect(queue_redraw)


func _process(_delta: float) -> void:
	if not is_visible_in_tree() or not land:
		return
	var at: Vector2 = field.map_location()
	var heading: Vector2 = field.map_heading()
	if _area != field.area_id or not _location.is_equal_approx(at) or not _heading.is_equal_approx(heading):
		_area = field.area_id
		_location = at
		_heading = heading
		queue_redraw()


func _project(world: Vector2) -> Vector2:
	return size * (world - _chart.position) / _chart.size


func _draw() -> void:
	if not land or not _location.is_finite():
		return
	if not _area.is_empty():
		TownMap.draw(self, Rect2(Vector2(3, 3), size - Vector2(6, 6)), _area, _location, _heading, false)
		return
	var half := Vector2(size.aspect(), 1.0) * SPAN * 0.5
	var center := _location.clamp(Layout.BOUNDS.position + half, Layout.BOUNDS.end - half)
	_chart = Rect2(center - half, half * 2.0)
	var scale_to_texture := land.get_size() / Layout.BOUNDS.size
	var region := Rect2((_chart.position - Layout.BOUNDS.position) * scale_to_texture, _chart.size * scale_to_texture)
	draw_texture_rect_region(land, Rect2(Vector2.ZERO, size), region)
	draw_rect(Rect2(Vector2.ZERO, size), Color("#61473332"))
	for route: Array in Layout.ROUTES:
		var points := PackedVector2Array()
		for at: Vector2 in route:
			points.append(_project(at))
		draw_polyline(points, Color("#e4c588a3"), 1.8, true)
	for x in Layout.BRIDGES:
		var axis := Layout.river_axis(x)
		draw_line(_project(Vector2(x, axis - 4.0)), _project(Vector2(x, axis + 4.0)), WindowStyle.ACCENT, 2.6, true)
	for site: Dictionary in Layout.LADDER_SITES:
		var at := _project(site["foot"])
		draw_rect(Rect2(at - Vector2(2, 3), Vector2(4, 6)), WindowStyle.ACCENT, false, 1.5)
	var pointer := _project(_location).clamp(Vector2(7, 7), size - Vector2(7, 7))
	var side := _heading.orthogonal()
	var triangle := PackedVector2Array([pointer + _heading * 8, pointer - _heading * 5 + side * 5, pointer - _heading * 5 - side * 5])
	draw_circle(pointer, 9, Color("#4b3224be"), true, -1, true)
	draw_colored_polygon(triangle, WindowStyle.INK)
	draw_string(ThemeDB.fallback_font, Vector2(7, 15), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, WindowStyle.INK)
