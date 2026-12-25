extends Control

const Layout := preload("res://scripts/trail/field_layout.gd")
const TownMap := preload("res://scripts/trail/town_map.gd")
const PAPER := Color("#f3dfac")
const GRID := Vector2i(Layout.BOUNDS.size / 2.0)

var location := Vector2.ZERO
var area := ""
var heading := Vector2.UP
var land: ImageTexture
var _plot := Rect2()


func configure(field: Node3D) -> void:
	location = field.map_location()
	area = field.area_id
	heading = field.map_heading()
	land = terrain_chart(field) if area.is_empty() else null
	queue_redraw()


static func terrain_chart(field: Node3D) -> ImageTexture:
	var map := Image.create_empty(GRID.x, GRID.y, false, Image.FORMAT_RGBA8)
	for y in GRID.y:
		for x in GRID.x:
			var at := Layout.BOUNDS.position + (Vector2(x, y) + Vector2(0.5, 0.5)) / Vector2(GRID) * Layout.BOUNDS.size
			var altitude: float = field._outdoors.natural_height(at)
			var color := Color("#446859").lerp(Color("#a6a779"), clampf((altitude + 0.3) / 13.0, 0.0, 1.0))
			var district := Layout.zone(at)
			if district in [Layout.FOREST, Layout.MOSS]:
				color = color.lerp(Color("#275447"), 0.4)
			elif district in ["風見の段丘", Layout.CUT]:
				color = color.lerp(Color("#91774e"), 0.5)
			elif district in [Layout.MEADOW, Layout.WINDMILL]:
				color = color.lerp(Color("#929f61"), 0.49)
			elif at.y < -84.0:
				color = color.lerp(Color("#6f7880"), 0.38)
			if at.x < Layout.FALL_X + Layout.HEADWALL_RISE and altitude < Layout.RIVER_LEVEL and absf(at.y - Layout.river_axis(at.x)) < Layout.river_bank_top(at.x):
				color = Color("#3d90a5")
			if altitude < Layout.FALL_TOP - 0.07 and ((at - Layout.spring_center()) / Layout.SPRING_RADII).length_squared() < 1.0:
				color = Color("#4a8d96")
			if ((at - Vector2(11.5, -8)) / Vector2(6.2, 7.8)).length() < 1.0:
				color = Color("#4a8d96")
			if altitude < Layout.LAKE_LEVEL and at.y < -127 and Layout.lake_radius(at) < 1.09:
				color = Color("#4a8d96")
			if at.y > -92.0 and at.x > 148.0 and altitude < Layout.COAST_WATER_LEVEL:
				color = Color("#357f96")
			if x % 10 == 0 or y % 10 == 0:
				color = color.darkened(0.10)
			map.set_pixel(x, y, color)
	return ImageTexture.create_from_image(map)


func _pin(at: Vector2) -> Vector2:
	return _plot.position + (at - Layout.BOUNDS.position) / Layout.BOUNDS.size * _plot.size


func _draw() -> void:
	if not area.is_empty():
		TownMap.draw(self, Rect2(Vector2(14, 14), size - Vector2(28, 28)), area, location, heading, true)
		return
	if not land or size.y < 30.0:
		return
	var scale_factor := minf((size.x - 40.0) / Layout.BOUNDS.size.x, (size.y - 16.0) / Layout.BOUNDS.size.y)
	var chart := Layout.BOUNDS.size * scale_factor
	_plot = Rect2((size - chart) * 0.5, chart)
	draw_rect(_plot.grow(4), Color("#261e1a"))
	draw_texture_rect(land, _plot, false)
	draw_rect(_plot.grow(2), Color("#bfa778"), false, 1.5)
	for route: Array in Layout.ROUTES:
		var points := PackedVector2Array()
		for at: Vector2 in route:
			points.append(_pin(at))
		draw_polyline(points, Color("#d7b985ad"), 2.4, true)
	for x in Layout.BRIDGES:
		var axis := Layout.river_axis(x)
		var start := _pin(Vector2(x, axis - 5.0))
		var end := _pin(Vector2(x, axis + 5.0))
		draw_line(start, end, Color("#f3d198"), 4.5, true)
	for site: Dictionary in Layout.LADDER_SITES:
		var at := _pin(site["foot"])
		draw_circle(at, 6, Color("#3a2422"))
		draw_line(at + Vector2(-2, -4), at + Vector2(-2, 4), PAPER, 1.3)
		draw_line(at + Vector2(2, -4), at + Vector2(2, 4), PAPER, 1.3)
		for row in [-3, 0, 3]:
			draw_line(at + Vector2(-2, row), at + Vector2(2, row), PAPER, 1.3)
	var font := preload("res://assets/ui/fonts/MPLUS1p-Bold.ttf")
	for name: String in Layout.DISTRICT_LABELS:
		var p := _pin(Layout.DISTRICT_LABELS[name])
		var length := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		var where := p + Vector2(-length * 0.5, 4)
		draw_string_outline(font, where, name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, Color("#27302a"))
		draw_string(font, where, name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, PAPER)
	var city_bounds := Rect2(_pin(Layout.City.WALL.position),_pin(Layout.City.WALL.end)-_pin(Layout.City.WALL.position))
	draw_rect(city_bounds,Color("#eed2a046"),true)
	draw_rect(city_bounds,Color("#efd09bba"),false,1.25)
	for gate: Vector2 in [Layout.City.WEST_GATE,Layout.City.EAST_GATE]:
		draw_circle(_pin(gate),2.9,Color("#f5d3a1"))
	var village_pin := _pin(Layout.Town.FIELD_GATE)
	draw_circle(village_pin, 4.5, Color("#e4b977"))
	var pointer := _pin(location)
	var side := heading.orthogonal()
	draw_circle(pointer, 10, Color("#e3b3679e"))
	draw_colored_polygon(PackedVector2Array([pointer + heading * 9, pointer - heading * 4 + side * 5, pointer - heading * 4 - side * 5]), Color("#fff8dd"))
	draw_string(font, _plot.position + Vector2(9, 20), "N ↑", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, PAPER)
