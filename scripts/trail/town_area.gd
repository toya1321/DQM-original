extends "res://scripts/trail/landscape.gd"

const Town := preload("res://scripts/trail/town_layout.gd")
const CastleRoom := preload("res://scripts/trail/castle_room.gd")
const CityHouse := preload("res://scripts/trail/city_house.gd")
const SericaRoom := preload("res://scripts/trail/serica_room.gd")
const VIEW_LAYER := 2

var castle: CastleRoom
var storey := 0
var _stair := -1
var _at := Vector2.ZERO
var _keep := false


func build_area(id: String) -> void:
	_set_lighting(false)
	_keep = id == "royal_keep"
	_sky_environment.background_mode = Environment.BG_SKY if _keep else Environment.BG_COLOR
	_sky_environment.background_color = Color("#202029")
	_sky_environment.fog_enabled = _keep
	_sky_environment.fog_density = 0.0018
	_sun.shadow_enabled = false
	_sun.visible = _keep
	_sun.light_cull_mask = VIEW_LAYER
	if _keep:
		_sky_material = ShaderMaterial.new()
		_sky_material.shader = FIELD_SKY
		_sky_environment.sky.sky_material = _sky_material
		_sky_environment.sky.radiance_size = Sky.RADIANCE_SIZE_32
		_sky_environment.sky.process_mode = Sky.PROCESS_MODE_REALTIME
		castle = CastleRoom.new()
	elif Town.City.is_room(id):
		castle = CityHouse.new()
	else:
		castle = SericaRoom.new()
	add_child(castle)
	castle.build_room(id)
	_camera_bounds.assign(castle.camera_boxes)
	scale = Layout.WORLD_SCALE
	camera = Camera3D.new()
	camera.top_level = true
	camera.fov = 65.0 if _keep else 61.0
	camera.near = 0.10
	camera.far = 490.0 if _keep else 170.0
	camera.environment = _sky_environment
	add_child(camera)
	set_field_hour(_light_hour)


func set_field_hour(hour: float) -> void:
	_light_hour = hour
	var phase := (hour - 6.0) * TAU / 24.0
	var sun := Vector3(-cos(phase) * 0.90, sin(phase) * 0.91, 0.39).normalized()
	var day := smoothstep(-0.13, 0.36, sun.y)
	var golden := (1.0 - smoothstep(0.07, 0.55, absf(sun.y))) * smoothstep(-0.14, 0.04, sun.y)
	var sun_color := Color("#fff3d9").lerp(Color("#fcc595"), golden)
	var night := Color("#7383ae")
	_sky_environment.ambient_light_color = night.lerp(Color("#d3d5cb").lerp(sun_color, golden * 0.44), day)
	_sky_environment.ambient_light_energy = lerpf(0.34, 0.65, day) if _keep else lerpf(0.30, 0.53, day)
	castle.update_light(day, sun_color, sun)
	if _sky_material:
		_sky_material.set_shader_parameter("sun_direction", sun)
		_sky_material.set_shader_parameter("daylight", day)
		_sky_material.set_shader_parameter("twilight", golden)
		_sky_environment.fog_light_color = Color("#303d60").lerp(Color("#9bb7cb"), day)
		var direction := Vector3(sun.x, maxf(sun.y, 0.10), sun.z) if sun.y >= -0.09 else -sun
		_sun.basis = Basis.looking_at(-direction.normalized())
		_sun.light_color = night.lerp(sun_color, day)
		_sun.light_energy = lerpf(0.27, 0.96, day)


func can_walk(at: Vector2, margin := 0.25, _feet := -INF) -> bool:
	return _castle_walk(at, margin)


func _clear(blocks: Array, at: Vector2, margin: float) -> bool:
	for footprint: Rect2 in blocks:
		if footprint.grow(margin).has_point(at):
			return false
	return true


# The rails and the cutout share the tread coordinates. Only the landings connect floors.
func _castle_walk(at: Vector2, margin: float) -> bool:
	if _stair >= 0:
		var flight := castle.stair_rect(_stair)
		if at.y >= flight.position.y and at.y <= flight.end.y:
			return _between_rails(at.x, flight, margin)
		return _floor_walk(_stair + 1 if at.y < flight.position.y else _stair, at, margin)
	for i in [storey, storey - 1]:
		if i < 0 or i >= castle.stairs.size():
			continue
		var flight := castle.stair_rect(i)
		if not flight.grow(margin + 0.13).has_point(at):
			continue
		if i == storey:
			if at.y < flight.end.y:
				return _at.y >= flight.end.y - 0.018 and _between_rails(at.x, flight, margin)
		elif at.y > flight.position.y:
			return _at.y <= flight.position.y + 0.018 and _between_rails(at.x, flight, margin)
	return _floor_walk(storey, at, margin)


func _between_rails(x: float, flight: Rect2, margin: float) -> bool:
	var inset := margin + 0.16
	return x > flight.position.x + inset and x < flight.end.x - inset


func _floor_walk(level: int, at: Vector2, margin: float) -> bool:
	var plan: Array = castle.floors[level]
	if absf(at.x) > plan[0] - margin or at.y < plan[1] + margin or at.y > plan[2] - margin:
		return false
	for panel: Array in castle.floor_angles[level]:
		var relative: Vector2 = (at - panel[0]).rotated(panel[2])
		var extents: Vector2 = panel[1] * 0.5 + Vector2.ONE * margin
		if absf(relative.x) < extents.x and absf(relative.y) < extents.y:
			return false
	return _clear(castle.floor_blocks[level], at, margin)


# Called after the party moves: tracks the stair and storey it is now on.
func advance(at: Vector2) -> void:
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
	castle.show_floor(0)


# The camera turns all the way round, so it has to stop short of the walls.
func clear_camera_distance(focus: Vector3, eye: Vector3) -> float:
	var plan: Array = castle.floors[storey]
	var half: float = plan[0]
	var back: float = plan[1]
	var from := to_local(focus)
	var to := to_local(eye)
	var part := 1.0
	var span := maxf(0.01, focus.distance_to(eye))
	for box: AABB in _camera_bounds:
		var intersection: Variant = box.grow(0.04).intersects_segment(from, to)
		if intersection is Vector3 and not box.has_point(from):
			part = minf(part, maxf(0.0, (to_global(intersection).distance_to(focus) - 0.19) / span))
	if absf(to.x) > half - 0.15 and absf(to.x - from.x) > 0.001:
		part = minf(part, (signf(to.x) * (half - 0.15) - from.x) / (to.x - from.x))
	if to.z < back + 0.15 and absf(to.z - from.z) > 0.001:
		part = minf(part, (back + 0.15 - from.z) / (to.z - from.z))
	var front: float = castle.floors[0 if castle is CityHouse else storey][2]
	if to.z > front + 0.10 and to.z > from.z:
		part = minf(part, (front + 0.10 - from.z) / (to.z - from.z))
	return focus.distance_to(eye) * clampf(part, 0.0, 1.0)


func natural_height(at: Vector2) -> float:
	for i in [_stair, storey, storey - 1]:
		if i >= 0 and i < castle.stairs.size():
			var rect := castle.stair_rect(i)
			if rect.has_point(at):
				return castle.h * (i + clampf((rect.end.y - at.y) / rect.size.y, 0.0, 1.0))
			if i == _stair:
				return castle.h * (i + 1 if at.y < rect.position.y else i)
	return castle.h * storey

