extends Control

const Layout := preload("res://scripts/trail/field_layout.gd")
const TownMap := preload("res://scripts/trail/town_map.gd")
const TownArea := preload("res://scripts/trail/town_area.gd")
const PAPER := Color("#f3dfb6")
const GRID := Vector2i(Layout.BOUNDS.size / 1.28)
const RIVER := Color("#57999e")
const OCEAN := Color("#397b8e")
const LABEL_OFFSETS := {
	Layout.MEADOW: Vector2(-8, -3), Layout.WINDMILL: Vector2(17, -15),
	Layout.BROOK: Vector2(10, -6), Layout.CUT: Vector2(13, 7),
}

static var _terrain: ImageTexture

var location := Vector2.ZERO
var area := ""
var heading := Vector2.UP
var land: ImageTexture
var room: TownArea
var storey := 0
var _district: TownMap


func _ready() -> void:
	_district = TownMap.new()
	_district.district_detail = true
	_district.clip_contents = true
	_district.hide()
	add_child(_district)
	resized.connect(_arrange)


func configure(field: Node3D) -> void:
	location = field.map_location()
	area = field.area_id
	heading = field.map_heading()
	room = field.map_room()
	storey = room.storey if room else 0
	land = terrain_chart(field) if area.is_empty() else null
	_arrange()


func _arrange() -> void:
	if _district == null:
		return
	var show_detail := area == Layout.City.ID and size.x >= 440.0 and size.y >= 180.0
	_district.visible = show_detail
	if show_detail:
		var side := minf(size.y - 55.0, size.x * 0.53)
		_district.position = Vector2(size.x * 0.45, (size.y - side) * 0.5 + 8.0)
		_district.size = Vector2.ONE * side
		_district.location = location
		_district.heading = heading
		_district.queue_redraw()
	queue_redraw()


static func terrain_chart(field: Node3D) -> ImageTexture:
	if is_instance_valid(_terrain):
		return _terrain
	var map := Image.create_empty(GRID.x, GRID.y, false, Image.FORMAT_RGBA8)
	var stride := GRID.x + 2
	var heights := PackedFloat32Array()
	heights.resize(stride * (GRID.y + 2))
	var step := Layout.BOUNDS.size / Vector2(GRID)
	for y in GRID.y + 2:
		for x in stride:
			var at := Layout.BOUNDS.position + (Vector2(x, y) - Vector2.ONE * 0.5) * step
			heights[y * stride + x] = field._outdoors.natural_height(at)
	var grain := FastNoiseLite.new()
	grain.seed = 2173
	grain.frequency = 0.37
	for y in GRID.y:
		for x in GRID.x:
			var i := (y + 1) * stride + x + 1
			var at := Layout.BOUNDS.position + (Vector2(x, y) + Vector2.ONE * 0.5) * step
			var altitude := heights[i]
			var normal := Vector3(heights[i - 1] - heights[i + 1], step.x * 2.0, heights[i - stride] - heights[i + stride]).normalized()
			var light := normal.dot(Vector3(-0.48, 0.79, -0.38).normalized())
			var detail := grain.get_noise_2d(at.x, at.y)
			map.set_pixel(x, y, _terrain_color(at, altitude, light, detail))
	_terrain = ImageTexture.create_from_image(map)
	return _terrain


static func _terrain_color(at: Vector2, altitude: float, light: float, grain: float) -> Color:
	var river: float = absf(at.y - Layout.river_axis(at.x)) / Layout.river_bank_top(at.x)
	var pond := ((at - Vector2(11.5, -8)) / Vector2(6.2, 7.8)).length()
	var spring := ((at - Layout.spring_center()) / Layout.SPRING_RADII).length()
	var lake := Layout.lake_radius(at)
	if at.y > -92.0 and at.x > 148.0 and altitude < Layout.COAST_WATER_LEVEL:
		return RIVER.lerp(OCEAN, clampf((Layout.COAST_WATER_LEVEL - altitude) * 0.43, 0.0, 1.0)).lightened(maxf(grain * 0.07, 0))
	if (at.x < Layout.FALL_X + Layout.HEADWALL_RISE and altitude < Layout.RIVER_LEVEL and river < 1.0) or pond < 1.0 or (
			altitude < Layout.FALL_TOP - 0.07 and spring < 1.0) or (altitude < Layout.LAKE_LEVEL and at.y < -127 and lake < 1.09):
		var shore := maxf(river if river < 1.0 else 0.0, maxf(pond if pond < 1.0 else 0.0, lake if lake < 1.09 else 0.0))
		return RIVER.lerp(Color("#a9bd9f"), smoothstep(0.65, 1.09, shore) * 0.72)
	var color := Color("#718a5d").lerp(Color("#c8ad83"), clampf((altitude - 0.2) / 16.0, 0.0, 1.0))
	var woodland := 1.0 - smoothstep(-47.0, -14.0, at.x + sin(at.y * 0.07) * 11.0 + grain * 6.0)
	var river_lands := 1.0 - smoothstep(-103.0, -72.0, at.y)
	var rocky := smoothstep(22.0, 75.0, at.x + sin(at.y * 0.16) * 11.0) * (1.0 - smoothstep(18.0, 58.0, absf(at.y + 37.0)))
	var meadow := smoothstep(21.0, 49.0, at.y + sin(at.x * 0.16) * 8.0)
	color = color.lerp(Color("#839487"), river_lands * 0.45)
	color = color.lerp(Color("#426e53"), woodland * (0.58 + grain * 0.28) * (1.0 - river_lands * 0.63))
	color = color.lerp(Color("#ba926a"), rocky * 0.66)
	color = color.lerp(Color("#a8ad6b"), meadow * 0.66)
	var shade := (light - 0.63) * 0.36 + grain * 0.10
	if shade < 0.0:
		color = color.darkened(-shade)
	else:
		color = color.lightened(shade)
	var line := absf(fposmod(altitude + 1.0, 2.0) - 1.0)
	var contours := (1.0 - smoothstep(0.025, 0.18, line)) * smoothstep(1.8, 7.0, altitude)
	return color.darkened(contours * 0.13)


static func draw_land_routes(canvas: Control, plot: Rect2, chart: Rect2, large: bool) -> void:
	var ratio := plot.size / chart.size
	var projection := Transform2D(0.0, ratio, 0.0, plot.position - chart.position * ratio)
	for route: Array in Layout.ROUTES:
		var points := projection * PackedVector2Array(route)
		canvas.draw_polyline(points, Color("#514234b8"), 3.35 if large else 2.4, true)
		canvas.draw_polyline(points, Color("#e7c589e8"), 1.85 if large else 1.1, true)
	for x in Layout.BRIDGES:
		var axis := Layout.river_axis(x)
		var start := projection * Vector2(x, axis - 5.0)
		var end := projection * Vector2(x, axis + 5.0)
		canvas.draw_line(start, end, Color("#5a4333"), 5.3 if large else 3.7, true)
		canvas.draw_line(start, end, Color("#f0d5a1"), 3.2 if large else 2.2, true)
	for site: Dictionary in Layout.LADDER_SITES:
		var at: Vector2 = projection * site["foot"]
		if not plot.grow(-5).has_point(at):
			continue
		canvas.draw_circle(at, 5.8 if large else 4.25, Color("#4a392e"), true, -1, true)
		var extent := Vector2(2.0, 3.8) * (1.0 if large else 0.76)
		for side: float in [-1.0, 1.0]:
			canvas.draw_line(at + Vector2(side * extent.x, -extent.y), at + Vector2(side * extent.x, extent.y), PAPER, 1.0, true)
		for row: float in [-0.65, 0.0, 0.65]:
			canvas.draw_line(at + Vector2(-extent.x, row * extent.y), at + Vector2(extent.x, row * extent.y), PAPER, 1.0, true)


func _draw() -> void:
	if size.y < 30.0:
		return
	if not area.is_empty():
		var envelope := Rect2(Vector2(15, 17), size - Vector2(30, 34))
		var detail := _district.visible
		if detail:
			envelope.position.y += 8.0
			envelope.size = Vector2(size.x * 0.38, envelope.size.y - 24.0)
			TownMap._label(self, Vector2(envelope.get_center().x, _district.position.y - 12), "王都全域", PAPER)
			TownMap._label(self, Vector2(_district.position.x + _district.size.x * 0.5, _district.position.y - 12), "市街地拡大", PAPER)
		TownMap.draw_chart(self, envelope, area, room, storey, not detail)
		var transform := TownMap.projection(envelope, area, room, storey)
		var bounds := Layout.City.WALL if area == Layout.City.ID else TownMap.Town.bounds(area)
		if room and room.castle:
			bounds = room.castle.floor_rect(storey)
		var plot := transform * bounds
		var compass_x := maxf(envelope.position.x + 9.0, plot.position.x - 22.0)
		TownMap.draw_compass(self, Vector2(compass_x, plot.position.y + 21.0), 9.0)
		if detail:
			draw_rect(transform * TownMap.DISTRICT.intersection(bounds), Color("#ead29bbb"), false, 1.4)
		TownMap.draw_pointer(self, transform * location, heading, 8.0)
		return
	if not land:
		return
	var scale_factor := minf((size.x - 40.0) / Layout.BOUNDS.size.x, (size.y - 24.0) / Layout.BOUNDS.size.y)
	var chart := Layout.BOUNDS.size * scale_factor
	var plot := Rect2((size - chart) * 0.5, chart)
	draw_rect(plot.grow(4), Color("#554337"))
	draw_texture_rect(land, plot, false)
	draw_rect(plot.grow(2), Color("#c2a679"), false, 1.5)
	draw_land_routes(self, plot, Layout.BOUNDS, true)
	var projection := Transform2D(0.0, Vector2.ONE * scale_factor, 0.0, plot.position - Layout.BOUNDS.position * scale_factor)
	var city_bounds := projection * Layout.City.WALL
	draw_rect(city_bounds, Color("#a49a787c"))
	draw_rect(city_bounds, Color("#eed09bcb"), false, 1.45)
	for route: Array in Layout.City.STREETS:
		draw_polyline(projection * PackedVector2Array(route), Color("#d7be8c99"), 1.1, true)
	var keep := projection * Layout.City.lot_rect("royal_keep")
	draw_rect(keep.grow(0.7), Color("#4c514f"))
	draw_rect(keep, Color("#778d91"))
	for gate: Vector2 in [Layout.City.WEST_GATE, Layout.City.EAST_GATE]:
		draw_circle(projection * gate, 2.4, PAPER, true, -1, true)
	draw_circle(projection * Layout.Town.FIELD_GATE, 4.3, Color("#5d4234"), true, -1, true)
	draw_circle(projection * Layout.Town.FIELD_GATE, 3.0, Color("#e6b66c"), true, -1, true)
	for title: String in Layout.DISTRICT_LABELS:
		var at: Vector2 = projection * Layout.DISTRICT_LABELS[title] + LABEL_OFFSETS.get(title, Vector2.ZERO)
		var font_size := 12 if title in [Layout.City.NAME, Layout.VILLAGE] else 11
		var width := TownMap.FONT.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var baseline := Vector2(clampf(at.x - width * 0.5, plot.position.x + 5.0, plot.end.x - width - 5.0), at.y + 4.0)
		draw_string_outline(TownMap.FONT, baseline, title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, Color("#3f4133"))
		draw_string(TownMap.FONT, baseline, title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, PAPER)
	TownMap.draw_pointer(self, projection * location, heading, 8.0)
	TownMap.draw_compass(self, plot.position + Vector2(19.0, 25.0), 10.0)
