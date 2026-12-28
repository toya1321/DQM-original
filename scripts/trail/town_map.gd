extends Control

const Town := preload("res://scripts/trail/town_layout.gd")
const TownArea := preload("res://scripts/trail/town_area.gd")
const City := Town.City
const FONT := preload("res://assets/ui/fonts/MPLUS1p-Bold.ttf")
const INK := Color("#4e3c30")
const PARCHMENT := Color("#e8d1a2")
const BRASS := Color("#9e7949")
const ROAD := Color("#dbc498")
const GREEN := Color("#86926b")
const WATER := Color("#619d9f")
const CARPET := Color("#9c5148")
const TERRACE := Rect2(115, -217, 38, 37.4)
const DISTRICT := Rect2(94, -172, 79, 83)

var area := ""
var room: TownArea
var storey := 0
var district_detail := false
var local_chart := Rect2()
var location := Vector2.ZERO
var heading := Vector2.UP


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func current_room() -> TownArea:
	return room if is_instance_valid(room) else null


func _draw() -> void:
	var envelope := Rect2(Vector2(3, 3), size - Vector2(6, 6))
	if district_detail:
		var transform := _fit(envelope, DISTRICT)
		_capital(self, transform, true)
		if DISTRICT.grow(-0.8).has_point(location):
			draw_pointer(self, transform * location, heading, 8.0)
		draw_rect(Rect2(Vector2(1, 1), size - Vector2(2, 2)), BRASS, false, 1.2)
	elif area == City.ID and local_chart.has_area():
		_capital(self, _fit(Rect2(Vector2.ZERO, size), local_chart), false)
	elif not area.is_empty() and envelope.has_area():
		draw_chart(self, envelope, area, current_room(), storey, false)


static func projection(envelope: Rect2, area_id: String, indoor: TownArea, floor_index: int) -> Transform2D:
	var region := Town.bounds(area_id)
	if City.ID == area_id:
		region = City.WALL.grow(3.6)
	elif is_instance_valid(indoor) and indoor.castle != null:
		region = indoor.castle.floor_rect(floor_index).grow(1.35)
	if not Town.is_room(area_id) and area_id != City.ID:
		region = region.grow(1.0)
	return _fit(envelope, region)


static func _fit(envelope: Rect2, region: Rect2) -> Transform2D:
	var unit := minf(envelope.size.x / region.size.x, envelope.size.y / region.size.y)
	return Transform2D(0, Vector2.ONE * unit, 0, envelope.get_center() - region.get_center() * unit)


static func draw_chart(canvas: Control, envelope: Rect2, area_id: String, indoor: TownArea, floor_index: int, large: bool) -> void:
	var transform := projection(envelope, area_id, indoor, floor_index)
	if Town.is_room(area_id):
		_interior(canvas, transform, area_id, indoor, floor_index, large)
	elif area_id == City.ID:
		_capital(canvas, transform, large)
	else:
		_village(canvas, transform, large)


static func draw_pointer(canvas: Control, at: Vector2, heading: Vector2, radius: float) -> void:
	var forward := heading.normalized()
	var side := forward.orthogonal()
	canvas.draw_circle(at + Vector2(0.5, 1.0), radius + 1.5, Color("#2d241bcc"), true, -1.0, true)
	canvas.draw_circle(at, radius + 0.4, Color("#e7c785"), false, 1.0, true)
	canvas.draw_colored_polygon(PackedVector2Array([at + forward * radius,
		at - forward * radius * 0.67 + side * radius * 0.62,
		at - forward * radius * 0.33, at - forward * radius * 0.67 - side * radius * 0.62]), Color("#fff3ce"))


static func draw_compass(canvas: Control, at: Vector2, radius: float) -> void:
	canvas.draw_circle(at, radius, Color("#ead5a9ed"), true, -1.0, true)
	canvas.draw_circle(at, radius, BRASS, false, 1.0, true)
	for direction: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
		var tip := at + direction * (radius - 1.0)
		canvas.draw_colored_polygon(PackedVector2Array([tip, at + direction.orthogonal() * (radius * 0.20),
			at - direction.orthogonal() * (radius * 0.20)]), INK if direction == Vector2.UP else BRASS)
	canvas.draw_circle(at, 1.2, PARCHMENT)
	var label_at := at + Vector2(-4.0, -radius - 3.0)
	canvas.draw_string_outline(FONT, label_at, "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 2, INK)
	canvas.draw_string(FONT, label_at, "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, PARCHMENT)


static func _paper(canvas: Control, rect: Rect2, base: Color) -> void:
	canvas.draw_rect(rect.grow(2.2), Color("#37281ec9"))
	canvas.draw_rect(rect.grow(1.1), BRASS)
	canvas.draw_rect(rect, base)
	canvas.draw_rect(rect.grow(-1.0), PARCHMENT.darkened(0.12), false, 1.0)


static func _road(canvas: Control, path: PackedVector2Array, width: float, color := ROAD) -> void:
	canvas.draw_polyline(path, color.darkened(0.31), width + 1.35, true)
	canvas.draw_polyline(path, color, width, true)


static func _ellipse(canvas: Control, centre: Vector2, radii: Vector2, color: Color, edge: Color) -> void:
	var points := PackedVector2Array()
	for i in 24:
		points.append(centre + Vector2.from_angle(i * TAU / 24.0) * radii)
	canvas.draw_colored_polygon(points, color)
	points.append(points[0])
	canvas.draw_polyline(points, edge, 1.0, true)


static func _capital(canvas: Control, transform: Transform2D, large: bool) -> void:
	var unit := transform.x.x
	var bounds := transform * City.WALL
	_paper(canvas, bounds.grow(unit * 2.0), PARCHMENT)
	canvas.draw_rect(bounds, GREEN)
	var terrace := transform * TERRACE
	canvas.draw_rect(terrace, Color("#a19c7a"))
	canvas.draw_rect(terrace, Color("#6e7058"), false, 1.1)
	var stair := Rect2(City.TERRACE_X - City.TERRACE_HALF, City.TERRACE_FOOT - City.TERRACE_COUNT * City.TERRACE_TREAD,
		City.TERRACE_HALF * 2.0, City.TERRACE_COUNT * City.TERRACE_TREAD)
	_steps(canvas, transform * stair, false, large)
	_ellipse(canvas, transform * City.SQUARE, Vector2(7.2, 5.6) * unit, ROAD, BRASS)
	_ellipse(canvas, transform * City.FOUNTAIN, Vector2(8.1, 8.7) * unit, ROAD, BRASS)
	for route: Array in City.STREETS:
		_road(canvas, transform * PackedVector2Array(route), maxf(1.05, unit * 1.56))
	if large:
		_hatching(canvas, terrace, Color("#77745372"))
		for id: String in City.LOTS:
			if City.is_room(id) and id != "royal_keep":
				_road(canvas, transform * City.entrance_path(id), maxf(0.75, unit * 0.82))
	_city_walls(canvas, transform, large)
	for tree: Vector2 in City.AVENUE_TREES:
		_tree(canvas, transform * tree, maxf(1.0, unit * 1.04))
	var centre := transform * City.FOUNTAIN
	var radius := maxf(1.65, City.FOUNTAIN_RADIUS * unit)
	canvas.draw_circle(centre + Vector2.ONE, radius, INK, true, -1, true)
	canvas.draw_circle(centre, radius, Color("#e4d3ac"), true, -1, true)
	canvas.draw_circle(centre, radius * 0.76, WATER, true, -1, true)
	canvas.draw_circle(centre, radius * 0.33, Color("#bde0cb"), true, -1, true)
	for id: String in City.LOTS:
		var lot: Dictionary = City.LOTS[id]
		var at: Vector2 = transform * lot["at"]
		var footprint: Vector2 = lot["size"] * unit
		if id == "royal_keep":
			_keep(canvas, at, footprint, large)
		elif lot["style"] == "yard":
			canvas.draw_rect(Rect2(at - footprint * 0.5, footprint), Color("#be9e71"))
			canvas.draw_rect(Rect2(at - footprint * 0.5, footprint), INK, false, 1.2)
		else:
			var roof := Color("#627e86") if City.ICONS.has(id) else Color("#526874").lerp(lot["roof"], 0.25)
			_roof(canvas, at, footprint, City.door_facing(id), roof, large)
		if City.ICONS.has(id):
			_badge(canvas, City.ICONS[id], at, 22.0 if large else 7.5)
	if large:
		_label(canvas, transform * (City.LOTS["royal_keep"]["at"] + Vector2(0, -8.0)), City.LOTS["royal_keep"]["name"], PARCHMENT)
		_label(canvas, transform * (City.FOUNTAIN + Vector2(0, 11.0)), "噴水広場", PARCHMENT)
		_label(canvas, transform * (City.WEST_GATE + Vector2(8, -3.2)), "西門", PARCHMENT, 11)
		_label(canvas, transform * (City.EAST_GATE + Vector2(-8, -3.2)), "東門", PARCHMENT, 11)


static func _city_walls(canvas: Control, transform: Transform2D, large: bool) -> void:
	var wall := City.WALL
	var width := maxf(1.8, transform.x.x * 0.86)
	var north_west := wall.position
	var north_east := Vector2(wall.end.x, wall.position.y)
	var south_west := Vector2(wall.position.x, wall.end.y)
	var south_east := wall.end
	var north_gate_gap := Vector2.UP * 2.2
	for segment: Array in [[north_west, north_east], [south_west, south_east],
			[north_west, City.WEST_GATE + north_gate_gap], [City.WEST_GATE - north_gate_gap, south_west],
			[north_east, City.EAST_GATE + north_gate_gap], [City.EAST_GATE - north_gate_gap, south_east]]:
		_road(canvas, transform * PackedVector2Array(segment), width, Color("#bfaf8c"))
		if large:
			var start: Vector2 = transform * segment[0]
			var end: Vector2 = transform * segment[1]
			var course := maxi(1, floori(start.distance_to(end) / 11.0))
			for i in range(1, course):
				var at := start.lerp(end, float(i) / course)
				var normal := (end - start).normalized().orthogonal() * (width * 0.5 + 0.6)
				canvas.draw_line(at - normal, at + normal, Color("#77674d"), 0.9, true)
	for at: Vector2 in [north_west, north_east, south_west, south_east,
			City.WEST_GATE + north_gate_gap, City.WEST_GATE - north_gate_gap, City.EAST_GATE + north_gate_gap, City.EAST_GATE - north_gate_gap]:
		var p := transform * at
		canvas.draw_circle(p, width, INK, true, -1.0, true)
		canvas.draw_circle(p, width - 0.65, Color("#c9b894"), true, -1.0, true)


static func _keep(canvas: Control, at: Vector2, footprint: Vector2, large: bool) -> void:
	_roof(canvas, at, footprint * Vector2(1.0, 0.74), Vector2.DOWN, Color("#48677c"), large)
	for edge: float in [-0.46, 0.46]:
		for depth: float in [-0.34, 0.34]:
			var centre := at + footprint * Vector2(edge, depth)
			var radius := maxf(0.9, footprint.y * 0.24)
			canvas.draw_circle(centre + Vector2(1, 1), radius + 0.6, INK, true, -1, true)
			canvas.draw_circle(centre, radius, Color("#7592a0"), true, -1, true)
			canvas.draw_circle(centre + Vector2(-0.35, -0.35), radius * 0.47, Color("#527289"), true, -1, true)


static func _roof(canvas: Control, at: Vector2, size: Vector2, front: Vector2, color: Color, large: bool) -> void:
	var half := size.x * 0.5
	var eave := front * size.y * 0.5
	var left := at - front.orthogonal() * half
	var right := at + front.orthogonal() * half
	var shape := PackedVector2Array([left - eave, right - eave, right + eave, left + eave])
	canvas.draw_colored_polygon(shape * Transform2D(0.0, Vector2(1.2, 1.5)), Color("#403a2bbd"))
	canvas.draw_colored_polygon(shape, color)
	canvas.draw_colored_polygon(PackedVector2Array([left - eave, right - eave, right, left]), color.lightened(0.23))
	shape.append(shape[0])
	canvas.draw_polyline(shape, INK, 0.85, true)
	if minf(size.x, size.y) > 5.0:
		canvas.draw_line(left, right, color.lightened(0.39), 0.9, true)
	if large and minf(size.x, size.y) > 11.0:
		for fraction: float in [-0.67, 0.48]:
			canvas.draw_line(left.lerp(right, 0.08) + eave * fraction, left.lerp(right, 0.92) + eave * fraction,
				color.darkened(0.13), 0.75, true)
		var entry := at + eave
		canvas.draw_line(entry - front.orthogonal() * 1.8, entry + front.orthogonal() * 1.8, Color("#ecd496"), 1.55, true)


static func _village(canvas: Control, transform: Transform2D, large: bool) -> void:
	var unit := transform.x.x
	var rect := transform * Town.VILLAGE_BOUNDS
	_paper(canvas, rect.grow(1.25), GREEN)
	var brook := PackedVector2Array()
	for i in 26:
		var z := lerpf(-10.0, 14.1, i / 25.0)
		brook.append(transform * Vector2(Town.brook_x(z), z))
	_road(canvas, brook, maxf(1.6, unit * 1.58), WATER)
	_ellipse(canvas, transform * Vector2(2.65, 4.2), Vector2(3.68, 2.55) * unit, ROAD, BRASS)
	_road(canvas, transform * PackedVector2Array(Town.STREET), maxf(2.1, unit * 2.24))
	_road(canvas, transform * PackedVector2Array([Vector2(3.0, Town.BROOK_CROSSING), Vector2(14.48, Town.BROOK_CROSSING)]),
		maxf(1.0, unit * 1.65), Color("#b49975"))
	for id: String in Town.BUILDINGS:
		var lot: Dictionary = Town.BUILDINGS[id]
		var door := Town.door(id)
		var elbow := door + Vector2.DOWN * (1.7 if id in ["elder", "church"] else 0.85)
		_road(canvas, transform * PackedVector2Array([Vector2(Town.street_x(elbow.y), elbow.y), elbow, door]), maxf(1.05, unit * 1.30))
		_roof(canvas, transform * lot["at"], lot["size"] * unit, Vector2.DOWN, lot["roof"], large)
	for id: String in Town.SERVICE_SIGNS:
		var at: Vector2 = transform * Town.BUILDINGS[id]["at"]
		_badge(canvas, Town.SERVICE_SIGNS[id], at, 24.0 if large else 10.0)
		if large:
			_label(canvas, at + Vector2.UP * (Town.BUILDINGS[id]["size"].y * unit * 0.5 + 9.0), Town.title(id), PARCHMENT)
	_gate(canvas, transform * Town.STREET[0], unit * 1.15)


static func _interior(canvas: Control, transform: Transform2D, area_id: String, indoor: TownArea, floor_index: int, large: bool) -> void:
	var castle := indoor.castle if is_instance_valid(indoor) else null
	var plan := castle.floor_rect(floor_index) if castle else Town.ROOM_BOUNDS
	var blocks: Array = []
	if castle:
		blocks = castle.floor_blocks[floor_index]
	elif is_instance_valid(indoor):
		blocks = indoor.obstacles
	var unit := transform.x.x
	var rect := transform * plan
	var backdrop := Color("#5d4d3d")
	var flooring := Color("#b0ab9b") if area_id == "royal_keep" else Color("#cbb386")
	_paper(canvas, rect.grow(unit * 0.28), backdrop)
	canvas.draw_rect(rect, flooring)
	var tile := 1.25 if area_id == "royal_keep" else 0.90
	if large:
		for y in ceili(plan.size.y / tile):
			for x in ceili(plan.size.x / tile):
				if (x + y) % 2 == 1:
					var patch := Rect2(plan.position + Vector2(x, y) * tile, Vector2.ONE * tile).intersection(plan)
					canvas.draw_rect(transform * patch, flooring.darkened(0.14))
	for block: Rect2 in blocks:
		if not plan.grow(-0.2).has_point(block.get_center()):
			continue
		var furniture := transform * block.intersection(plan)
		if minf(furniture.size.x, furniture.size.y) > (1.15 if large else 0.8):
			canvas.draw_rect(furniture, Color("#786556"))
			if large:
				canvas.draw_rect(furniture.grow(-0.5), Color("#b89b75"), false, 0.75)
	if castle:
		for wall: Rect2 in castle.floor_partitions[floor_index]:
			canvas.draw_rect(transform * wall, Color("#5a4c3c"))
		if area_id == "royal_keep" and floor_index == 0:
			var hall := castle.GrandiaHall
			var notch := Rect2(plan.position.x, hall.WEST_END, hall.WEST_WALL - plan.position.x, plan.end.y - hall.WEST_END)
			canvas.draw_rect(transform * notch, backdrop)
			var width: float = hall.RUNNER_WIDTH
			var foot: float = castle.stair_rect(0).end.y
			var runner := transform * Rect2(-width * 0.5, foot, width, hall.FRONT_RUNNER - foot)
			canvas.draw_rect(runner, CARPET)
			canvas.draw_rect(runner.grow(-0.9), BRASS, false, 0.85)
		for hole: Rect2 in castle.floor_openings(floor_index):
			var opening := transform * hole.intersection(plan)
			if not opening.has_area():
				continue
			canvas.draw_rect(opening, backdrop)
			canvas.draw_rect(opening, INK, false, 1.1)
			if large:
				_hatching(canvas, opening, Color("#ad957462"))
		if floor_index > 0:
			_steps(canvas, transform * castle.stair_rect(floor_index - 1), true, large)
		if floor_index < castle.stairs.size():
			_steps(canvas, transform * castle.stair_rect(floor_index), false, large)
		if area_id == "royal_keep" and large:
			_keep_labels(canvas, transform, floor_index)
	if floor_index == 0:
		_gate(canvas, transform * Vector2(0, plan.end.y), unit * 0.70)
	elif castle and large:
		var title: String = castle.NAMES[floor_index] if area_id == "royal_keep" else "2階　回廊"
		_label(canvas, transform * Vector2(0, plan.position.y) + Vector2.UP * 9.0, title, PARCHMENT)
	if large and Town.SERVICE_SIGNS.has(area_id):
		_badge(canvas, Town.SERVICE_SIGNS[area_id], transform * Town.service_location(area_id), 24.0)


static func _keep_labels(canvas: Control, transform: Transform2D, floor_index: int) -> void:
	match floor_index:
		0:
			_label(canvas, transform * Vector2(-13, -15), "食堂", PARCHMENT)
			_label(canvas, transform * Vector2(13, -15), "詰所", PARCHMENT)
			_label(canvas, transform * Vector2(0, -4), "大広間", PARCHMENT)
		1:
			_label(canvas, transform * Vector2(-15.7, -9.6), "客室", PARCHMENT)
			_label(canvas, transform * Vector2(11, -10), "書庫", PARCHMENT)
		2:
			_label(canvas, transform * Vector2(0, -15.4), "玉座の間", PARCHMENT)
			_label(canvas, transform * Vector2(0, 0.05), "南回廊", PARCHMENT)
		3:
			_label(canvas, transform * Vector2(-8.0, -8.0), "西の居室", PARCHMENT)
			_label(canvas, transform * Vector2(8.0, -8.0), "東の居室", PARCHMENT)
		4:
			_label(canvas, transform * Vector2(0, 2.65), "展望テラス", PARCHMENT)


static func _steps(canvas: Control, box: Rect2, down: bool, large: bool) -> void:
	canvas.draw_rect(box, Color("#7d6d59") if down else Color("#c69977"))
	canvas.draw_rect(box, INK, false, 0.85)
	if box.size.y > 4.0:
		var courses := clampi(int(box.size.y / (3.0 if large else 2.5)), 3, 16)
		for i in range(1, courses):
			var y := lerpf(box.position.y, box.end.y, float(i) / courses)
			canvas.draw_line(Vector2(box.position.x + 0.55, y), Vector2(box.end.x - 0.55, y),
				Color("#a7977c") if down else Color("#8c6551"), 0.75, true)
	if large and box.size.x > 7.0:
		var at := box.get_center()
		var direction := Vector2.DOWN if down else Vector2.UP
		var reach := minf(minf(box.size.x * 0.38, box.size.y * 0.3), 9.0)
		canvas.draw_line(at - direction * reach, at + direction * reach, PARCHMENT, 1.7, true)
		canvas.draw_polyline(PackedVector2Array([at + direction * reach * 0.35 + Vector2.LEFT * reach * 0.60,
			at + direction * reach, at + direction * reach * 0.35 + Vector2.RIGHT * reach * 0.60]), PARCHMENT, 1.7, true)


static func _hatching(canvas: Control, rect: Rect2, color: Color) -> void:
	for i in range(5, int(rect.size.x + rect.size.y), 6):
		var start := rect.position + Vector2(maxf(0.0, i - rect.size.y), minf(i, rect.size.y))
		var end := rect.position + Vector2(minf(i, rect.size.x), maxf(0.0, i - rect.size.x))
		canvas.draw_line(start, end, color, 0.8, true)


static func _tree(canvas: Control, at: Vector2, radius: float) -> void:
	canvas.draw_circle(at + Vector2.ONE * 0.65, radius * 1.1, Color("#555d48"), true, -1, true)
	canvas.draw_circle(at, radius, Color("#47694f"), true, -1, true)
	canvas.draw_circle(at - Vector2.ONE * radius * 0.25, radius * 0.58, Color("#8a9c65"), true, -1, true)


static func _gate(canvas: Control, at: Vector2, half: float) -> void:
	var width := maxf(2.3, half)
	canvas.draw_line(at - Vector2.RIGHT * width, at + Vector2.RIGHT * width, INK, 3.2, true)
	canvas.draw_line(at - Vector2.RIGHT * width, at + Vector2.RIGHT * width, Color("#e9b56c"), 1.65, true)


static func _badge(canvas: Control, texture: Texture2D, at: Vector2, width: float) -> void:
	canvas.draw_circle(at + Vector2.DOWN, width * 0.53, Color("#453327"), true, -1, true)
	canvas.draw_circle(at, width * 0.51, PARCHMENT, true, -1, true)
	var size := Vector2.ONE * width
	canvas.draw_texture_rect(texture, Rect2(at - size * 0.5, size), false)


static func _label(canvas: Control, at: Vector2, title: String, color: Color, font_size := 13) -> void:
	var length := FONT.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var baseline := at + Vector2(-length * 0.5, font_size * 0.32)
	canvas.draw_string_outline(FONT, baseline, title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, INK)
	canvas.draw_string(FONT, baseline, title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
