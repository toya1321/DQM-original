extends Control

const Layout := preload("res://scripts/trail/field_layout.gd")
const FieldMap := preload("res://scripts/trail/field_map.gd")
const TownMap := preload("res://scripts/trail/town_map.gd")
const SPAN := 46.0

var field: Node3D
var land: ImageTexture
var _location := Vector2.INF
var _area := ""
var _heading := Vector2.UP
var _storey := 0
var _town := TownMap.new()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	_town.show_behind_parent = true
	_town.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_town)
	resized.connect(_resize_chart)


func _resize_chart() -> void:
	_follow_city()
	queue_redraw()


func _follow_city() -> void:
	if _area != Layout.City.ID or not _location.is_finite() or size.y < 1.0:
		return
	var half := Vector2(size.aspect(), 1.0) * 16.0
	var walls := Layout.City.WALL.grow(3.2)
	var center := _location.snapped(Vector2.ONE * 5.0).clamp(walls.position + half, walls.end - half)
	var next := Rect2(center - half, half * 2.0)
	if not _town.local_chart.is_equal_approx(next):
		_town.local_chart = next
		_town.queue_redraw()


func _process(_delta: float) -> void:
	if not is_visible_in_tree() or not land:
		return
	var at: Vector2 = field.map_location()
	var heading: Vector2 = field.map_heading()
	var room: TownMap.TownArea = field.map_room()
	var storey := room.storey if room else 0
	if _area != field.area_id or _storey != storey or _town.room != room:
		_area = field.area_id
		_storey = storey
		_town.area = _area
		_town.storey = storey
		_town.room = room
		_town.queue_redraw()
		queue_redraw()
	if not _location.is_equal_approx(at) or not _heading.is_equal_approx(heading):
		_location = at
		_heading = heading
		queue_redraw()
	_follow_city()


func _draw() -> void:
	if not land or not _location.is_finite():
		return
	if not _area.is_empty():
		var envelope := Rect2(Vector2(3, 3), size - Vector2(6, 6))
		var room := _town.current_room()
		var pointer: Vector2
		if _area == Layout.City.ID and _town.local_chart.has_area():
			pointer = TownMap._fit(Rect2(Vector2.ZERO, size), _town.local_chart) * _location
		else:
			pointer = TownMap.projection(envelope, _area, room, _storey) * _location
		TownMap.draw_pointer(self, pointer, _heading, 5.3)
		if room and room.castle and room.castle.floors.size() > 1:
			draw_string(TownMap.FONT, Vector2(7, 14), "%d階" % (_storey + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, TownMap.PARCHMENT)
		return
	var half := Vector2(size.aspect(), 1.0) * SPAN * 0.5
	var center := _location.clamp(Layout.BOUNDS.position + half, Layout.BOUNDS.end - half)
	var chart := Rect2(center - half, half * 2.0)
	var scale_to_texture := land.get_size() / Layout.BOUNDS.size
	var region := Rect2((chart.position - Layout.BOUNDS.position) * scale_to_texture, chart.size * scale_to_texture)
	var envelope := Rect2(Vector2.ZERO, size)
	draw_texture_rect_region(land, envelope, region)
	FieldMap.draw_land_routes(self, envelope, chart, false)
	var pointer := (size * (_location - chart.position) / chart.size).clamp(Vector2(7, 7), size - Vector2(7, 7))
	TownMap.draw_pointer(self, pointer, _heading, 6.4)
	TownMap.draw_compass(self, Vector2(12, 22), 7.0)
