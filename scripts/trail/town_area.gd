extends "res://scripts/trail/landscape.gd"

const Town := preload("res://scripts/trail/town_layout.gd")
const TownScenery := preload("res://scripts/trail/town_scenery.gd")

const CastleRoom := preload("res://scripts/trail/castle_room.gd")
const CityHouse := preload("res://scripts/trail/city_house.gd")

var castle: CastleRoom
var storey := 0
var _stair := -1
var _at := Vector2.ZERO


func build_area(id: String) -> void:
	_set_lighting(false)
	_sky_environment.background_mode = Environment.BG_COLOR
	_sky_environment.background_color = Color("#302531")
	_sky_environment.fog_enabled = false
	_sky_environment.ambient_light_color = Color("#f3d6bc")
	_sky_environment.ambient_light_energy = 0.64
	_sun.rotation_degrees = Vector3(-54, -27, 0)
	_sun.light_energy = 0.54
	var scenery: Node3D
	if id == "royal_keep" or Town.City.is_room(id):
		castle = CastleRoom.new() if id == "royal_keep" else CityHouse.new()
		add_child(castle)
		castle.build_room(id)
		scenery = castle
		_sky_environment.ambient_light_color = Color("#d5d8ee")
		_sky_environment.ambient_light_energy = 0.8
		_sun.light_energy = 0.4
	else:
		scenery = TownScenery.new()
		add_child(scenery)
		scenery.build_room(id)
		scenery.scale = Vector3(1.0, 0.62, 1.0)
	obstacles.assign(scenery.footprints)
	_camera_bounds.assign(scenery.camera_boxes)
	scale = Layout.WORLD_SCALE
	camera = Camera3D.new()
	camera.top_level = true
	camera.fov = 61.0
	camera.near = 0.10
	camera.far = 170.0
	camera.environment = _sky_environment
	add_child(camera)


func can_walk(at: Vector2, margin := 0.25, _feet := -INF) -> bool:
	if castle != null:
		return _castle_walk(at, margin)
	if not Town.ROOM_BOUNDS.grow(-margin).has_point(at):
		return false
	return _clear(obstacles, at, margin)


func _clear(blocks: Array, at: Vector2, margin: float) -> bool:
	for footprint: Rect2 in blocks:
		if footprint.grow(margin).has_point(at):
			return false
	return true


# A stair is entered only from its foot (lower storey) or its head (upper storey).
func _castle_walk(at: Vector2, margin: float) -> bool:
	for i in castle.stairs.size():
		var rect := castle.stair_rect(i)
		var within := at.x > rect.position.x + margin and at.x < rect.end.x - margin
		if _stair == i:
			if at.y >= rect.position.y and at.y <= rect.end.y:
				return within
			return _floor_walk(i + 1 if at.y < rect.position.y else i, at, margin)
		if rect.grow(margin).has_point(at):
			if storey == i:
				return within and _at.y >= rect.end.y - 0.02
			if storey == i + 1:
				return within and _at.y <= rect.position.y + 0.02
	return _floor_walk(storey, at, margin)


func _floor_walk(level: int, at: Vector2, margin: float) -> bool:
	var plan: Array = castle.floors[level]
	if absf(at.x) > plan[0] - margin or at.y < plan[1] + margin or at.y > plan[2] - margin:
		return false
	return _clear(castle.floor_blocks[level], at, margin)


# Called after the party moves: tracks the stair and storey it is now on.
func advance(at: Vector2) -> void:
	if castle == null:
		return
	if _stair >= 0:
		var old := castle.stair_rect(_stair)
		if at.y < old.position.y or at.y > old.end.y:
			storey = _stair + 1 if at.y < old.position.y else _stair
			_stair = -1
	if _stair < 0:
		for i in [storey, storey - 1]:
			if i >= 0 and i < castle.stairs.size() and castle.stair_rect(i).has_point(at):
				_stair = i
	_at = at
	castle.show_floor(floori(natural_height(at) / castle.h + 0.5))


func reset_storey(at: Vector2) -> void:
	storey = 0
	_stair = -1
	_at = at
	if castle != null:
		castle.show_floor(0)


# The camera turns all the way round, so it has to stop short of the walls.
func clear_camera_distance(focus: Vector3, eye: Vector3) -> float:
	var half := 3.7
	var back := -3.8
	if castle != null:
		var plan: Array = castle.floors[storey]
		half = plan[0]
		back = plan[1]
	var from := to_local(focus)
	var to := to_local(eye)
	var part := 1.0
	if absf(to.x) > half - 0.15 and absf(to.x - from.x) > 0.001:
		part = minf(part, (signf(to.x) * (half - 0.15) - from.x) / (to.x - from.x))
	if to.z < back + 0.15 and absf(to.z - from.z) > 0.001:
		part = minf(part, (back + 0.15 - from.z) / (to.z - from.z))
	return focus.distance_to(eye) * clampf(part, 0.0, 1.0)


func natural_height(at: Vector2) -> float:
	if castle == null:
		return 0.0
	for i in [_stair, storey, storey - 1]:
		if i >= 0 and i < castle.stairs.size():
			var rect := castle.stair_rect(i)
			if rect.has_point(at):
				return castle.h * (i + clampf((rect.end.y - at.y) / rect.size.y, 0.0, 1.0))
			if i == _stair:
				return castle.h * (i + 1 if at.y < rect.position.y else i)
	return castle.h * storey

