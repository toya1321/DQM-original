extends Node3D

signal encountered(data: Dictionary)
signal exit_reached
signal noticed_player

const Landscape := preload("res://scripts/trail/landscape.gd")
const Actor := preload("res://scripts/trail/actor.gd")
const START := Vector2(0.0, 9.3)
const WALK_SPEED := 5.20
const RUN_SPEED := 8.00
const CAMERA_HEIGHTS := [7.0, 15.0, 31.0]
const DEFAULT_CAMERA_HEIGHT := 1
const CAMERA_DISTANCE := 6.55
const LOWEST_PITCH := -12.0
const HIGHEST_PITCH := 64.0
const SPOTS := {
	"sprout": Vector2(-6.2, 2.5), "pebble": Vector2(6.1, 2.0),
	"ember": Vector2(-6.6, -8.8), "reed": Vector2(3.7, -13.8),
	"cinder": Vector2(0.8, -21.8),
}

enum Mode { WANDER, ALERT, CHASE, RETURN, COOLDOWN }

var level: Landscape
var traveler: Actor
var flat_position := START
var input_direction := Vector2.ZERO
var sprint := false
var enabled := false
var jumping := 0.0
var jump_queued := false
var creatures: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _grid := AStarGrid2D.new()
var _pending: Dictionary = {}
var _hint_texture: ImageTexture
var _jump_age := 0.0
var _land_time := 0.0
var _arrival_grace := 0.0
var _heading := Vector3.FORWARD
var _speed := 0.0
var _step_velocity := Vector2.ZERO
var _camera_target := Vector3.ZERO
var camera_yaw := 0.0
var camera_pitch := deg_to_rad(CAMERA_HEIGHTS[DEFAULT_CAMERA_HEIGHT])
var camera_height := DEFAULT_CAMERA_HEIGHT
var invert_vertical := false
var _camera_distance := CAMERA_DISTANCE
var _view_yaw := 0.0
var _view_pitch := deg_to_rad(CAMERA_HEIGHTS[DEFAULT_CAMERA_HEIGHT])


func _ready() -> void:
	_rng.seed = 16803
	level = Landscape.new()
	add_child(level)
	level.build()
	level.camera.fov = 53.0
	traveler = Actor.new()
	add_child(traveler)
	traveler.configure("traveler", 1.65)
	_make_grid()
	_hint_texture = _exclamation_texture()
	set_location(START)


func configure(markers: Array, beaten: bool) -> void:
	for state in creatures:
		state["visual"].queue_free()
	creatures.clear()
	_pending = {}
	for original in markers:
		var data: Dictionary = original.duplicate()
		var species: String = data.get("species", "")
		if not SPOTS.has(species) or (data["kind"] == "guardian" and beaten):
			continue
		_spawn(data, SPOTS[species])
	_spawn({"kind": "wild", "species": "reed"}, SPOTS["reed"])


func set_location(requested: Vector2) -> void:
	flat_position = requested if level.can_walk(requested, 0.38) else START
	_step_velocity = Vector2.ZERO
	jumping = 0.0
	_jump_age = 0.0
	_land_time = 0.0
	_arrival_grace = 1.45
	traveler.play("idle")
	traveler.position = level.locate(flat_position)
	traveler.face(_heading)
	_camera_target = traveler.position
	_update_camera(1.0)


func suspend() -> void:
	enabled = false
	input_direction = Vector2.ZERO
	_step_velocity = Vector2.ZERO
	jump_queued = false


func resume() -> void:
	enabled = true


func orbit_camera(movement: Vector2) -> void:
	if not enabled:
		return
	camera_yaw = wrapf(camera_yaw - movement.x * 0.0066, -PI, PI)
	var vertical_motion := -movement.y if invert_vertical else movement.y
	camera_pitch = clampf(camera_pitch - vertical_motion * 0.0044, deg_to_rad(LOWEST_PITCH), deg_to_rad(HIGHEST_PITCH))


func set_camera_height(preset: int) -> void:
	camera_height = clampi(preset, 0, CAMERA_HEIGHTS.size() - 1)
	camera_pitch = deg_to_rad(CAMERA_HEIGHTS[camera_height])
	_update_camera(1.0)


func center_camera() -> void:
	camera_yaw = atan2(-_heading.x, -_heading.z)
	camera_pitch = deg_to_rad(CAMERA_HEIGHTS[camera_height])
	_update_camera(1.0)


func queue_jump() -> void:
	if enabled and jumping == 0:
		jump_queued = true


func finish_encounter(outcome: String) -> void:
	if _pending.is_empty():
		return
	if outcome == "guardian":
		_pending["visual"].queue_free()
		creatures.erase(_pending)
	else:
		_pending["mode"] = Mode.COOLDOWN
		_pending["timer"] = 4.0 if outcome == "fled" else 8.0
		_pending["at"] = _pending["home"]
		_pending["visual"].position = level.locate(_pending["home"])
		_pending["path"] = PackedVector2Array()
	_pending = {}


func _physics_process(delta: float) -> void:
	if not enabled:
		return
	_arrival_grace = maxf(0.0, _arrival_grace - delta)
	_update_player(delta)
	if not enabled:
		return
	for creature in creatures:
		_update_creature(creature, delta)
		if not enabled:
			break
	_update_camera(1.0 - exp(-delta * 5.4))


func _update_player(delta: float) -> void:
	var relative := Vector3(input_direction.x, 0, input_direction.y).rotated(Vector3.UP, _view_yaw)
	var wanted := Vector2(relative.x, relative.z).limit_length() * (RUN_SPEED if sprint else WALK_SPEED)
	_step_velocity = _step_velocity.move_toward(wanted, delta * (35.0 if wanted.length_squared() > 0 else 43.0))
	var next := level.move_step(flat_position, _step_velocity * delta, 0.38)
	_speed = flat_position.distance_to(next) / delta
	flat_position = next
	if _speed > 0.03:
		_heading = Vector3(_step_velocity.x, 0, _step_velocity.y).normalized()
		traveler.face(_heading, 1.0 - exp(-delta * 17.0))
	if jump_queued and jumping == 0:
		jumping = 0.001
		_jump_age = 0
	jump_queued = false
	var lift := 0.0
	if jumping > 0:
		_jump_age += delta
		if _jump_age >= 0.61:
			jumping = 0
			_land_time = 0.13
			traveler.play("land")
		else:
			lift = sin(PI * _jump_age / 0.61) * 1.09
			traveler.play("jump" if _jump_age < 0.19 else "air")
	elif _land_time > 0:
		_land_time -= delta
	else:
		if _speed > 0.16:
			var pace := clampf(_speed / (7.5 if sprint else 4.8), 0.68, 1.18)
			traveler.play("run" if sprint else "walk", pace)
		else:
			traveler.play("idle")
	traveler.position = level.locate(flat_position) + Vector3.UP * lift
	if flat_position.distance_to(Landscape.GATE) < 1.10:
		suspend()
		exit_reached.emit()


func _update_camera(weight: float) -> void:
	_view_yaw = lerp_angle(_view_yaw, camera_yaw, weight)
	_view_pitch = lerpf(_view_pitch, camera_pitch, weight)
	var ground := level.locate(flat_position)
	var forward := Vector3(_step_velocity.x, 0, _step_velocity.y).limit_length() * 0.38
	_camera_target = _camera_target.lerp(ground + forward, weight)
	var pivot := _camera_target + Vector3.UP * 1.14
	var orbit := Vector3(0, sin(_view_pitch), cos(_view_pitch)).rotated(Vector3.UP, _view_yaw)
	var desired := pivot + orbit * CAMERA_DISTANCE
	desired.y = maxf(desired.y, level.floor_height(Vector2(desired.x, desired.z)) + 0.54)
	var range_to_eye := maxf(1.32, level.clear_camera_distance(pivot, desired))
	_camera_distance = minf(range_to_eye, lerpf(_camera_distance, range_to_eye, weight))
	var eye := pivot + pivot.direction_to(desired) * _camera_distance
	eye.y = maxf(eye.y, level.floor_height(Vector2(eye.x, eye.z)) + 0.42)
	level.camera.position = eye
	var ahead := 2.8 * cos(_view_pitch) * clampf(_camera_distance / CAMERA_DISTANCE, 0.42, 1.0)
	var upward := maxf(0.0, -sin(_view_pitch)) * 2.7
	var target := Vector3(0, 1.31 + upward, -ahead).rotated(Vector3.UP, _view_yaw)
	level.camera.look_at(_camera_target + target)


func _make_grid() -> void:
	_grid.region = Rect2i(-21, -30, 42, 52)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for z in range(-30, 22):
		for x in range(-21, 21):
			if not level.can_walk(Vector2(x, z), 0.52):
				_grid.set_point_solid(Vector2i(x, z))


func _nearby_cell(point: Vector2) -> Vector2i:
	var rounded := Vector2i(point.round())
	var nearest := rounded
	var distance := INF
	for z in range(-2, 3):
		for x in range(-2, 3):
			var candidate := rounded + Vector2i(x, z)
			if _grid.region.has_point(candidate) and not _grid.is_point_solid(candidate):
				var gap := Vector2(candidate).distance_squared_to(point)
				if gap < distance:
					nearest = candidate
					distance = gap
	return nearest


func _set_route(creature: Dictionary, target: Vector2) -> void:
	var at: Vector2 = creature["at"]
	if level.sees(at, target, 0.48):
		creature["path"] = PackedVector2Array([target])
		return
	var start := _nearby_cell(at)
	var finish := _nearby_cell(target)
	if not _grid.region.has_point(start) or not _grid.region.has_point(finish):
		creature["path"] = PackedVector2Array()
		return
	var path := _grid.get_point_path(start, finish, true)
	if path.size() > 1 and level.sees(at, path[1], 0.48):
		path.remove_at(0)
	creature["path"] = path


func _spawn(data: Dictionary, at: Vector2) -> void:
	if not level.can_walk(at, 0.5):
		at = Vector2(_nearby_cell(at))
	var visual := Actor.new()
	add_child(visual)
	var guardian: bool = data["kind"] == "guardian"
	visual.configure(data["species"], 2.05 if guardian else 1.08)
	visual.position = level.locate(at)
	var notice := Sprite3D.new()
	notice.texture = _hint_texture
	notice.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	notice.pixel_size = 0.014
	notice.no_depth_test = false
	notice.position.y = visual.height + 0.40
	notice.visible = false
	visual.add_child(notice)
	creatures.append({
		"data": data, "visual": visual, "notice": notice,
		"at": at, "home": at, "path": PackedVector2Array(),
		"mode": Mode.WANDER, "timer": _rng.randf_range(0.15, 0.9),
		"heading": Vector2.DOWN, "repath": 0.0,
	})


func _update_creature(creature: Dictionary, delta: float) -> void:
	var visual: Actor = creature["visual"]
	var notice: Sprite3D = creature["notice"]
	var position_2d: Vector2 = creature["at"]
	var distance := position_2d.distance_to(flat_position)
	creature["timer"] -= delta
	notice.visible = creature["mode"] == Mode.ALERT or (creature["mode"] == Mode.CHASE and creature["timer"] > 0)
	if creature["mode"] == Mode.COOLDOWN:
		visual.visible = creature["timer"] < 1.7
		if creature["timer"] <= 0 and distance > 2.4:
			creature["mode"] = Mode.WANDER
		return
	visual.visible = true
	if creature["mode"] == Mode.ALERT:
		visual.face(Vector3(flat_position.x - position_2d.x, 0, flat_position.y - position_2d.y), 0.22)
		if creature["timer"] <= 0:
			creature["mode"] = Mode.CHASE
			creature["timer"] = 0.62
			creature["repath"] = 0.0
		return
	if creature["mode"] == Mode.WANDER:
		var toward := position_2d.direction_to(flat_position)
		if _arrival_grace <= 0 and (distance < 2.8 or (distance < 7.7 and toward.dot(creature["heading"]) > -0.10)) and level.sees(position_2d, flat_position):
			creature["mode"] = Mode.ALERT
			creature["timer"] = 0.59
			notice.show()
			noticed_player.emit()
			visual.play("idle")
			return
		if creature["timer"] <= 0:
			_wander(creature)
	if creature["mode"] == Mode.CHASE:
		if distance < 0.77 and jumping == 0:
			_pending = creature
			notice.hide()
			suspend()
			encountered.emit(creature["data"])
			return
		var home: Vector2 = creature["home"]
		if distance > 14.0 or position_2d.distance_to(home) > 16.0:
			creature["mode"] = Mode.RETURN
			_set_route(creature, home)
		else:
			creature["repath"] -= delta
			if creature["repath"] <= 0:
				_set_route(creature, flat_position)
				creature["repath"] = 0.23
	if creature["mode"] == Mode.RETURN and (creature["path"] as PackedVector2Array).is_empty():
		creature["mode"] = Mode.WANDER
		creature["timer"] = 1.1
	_follow(creature, delta)


func _wander(creature: Dictionary) -> void:
	var center: Vector2 = creature["home"]
	var at: Vector2 = creature["at"]
	for attempt in 7:
		var candidate := center + Vector2.from_angle(_rng.randf_range(0, TAU)) * _rng.randf_range(1.8, 4.7)
		if candidate.distance_to(at) < 1.2 or not level.can_walk(candidate, 0.48):
			continue
		_set_route(creature, candidate)
		if not (creature["path"] as PackedVector2Array).is_empty():
			creature["timer"] = _rng.randf_range(2.3, 4.0)
			return
	creature["timer"] = 0.45


func _follow(creature: Dictionary, delta: float) -> void:
	var actor: Actor = creature["visual"]
	var route: PackedVector2Array = creature["path"]
	if route.is_empty():
		actor.play("idle")
		return
	var at: Vector2 = creature["at"]
	var offset := route[0] - at
	if offset.length() < 0.34:
		route.remove_at(0)
		creature["path"] = route
		return
	var chasing: bool = creature["mode"] == Mode.CHASE
	var speed := 5.75 if chasing else 1.45
	if creature["data"]["kind"] == "guardian":
		speed *= 0.86
	var intention := offset.normalized()
	var now := level.move_step(at, intention * minf(offset.length(), speed * delta), 0.46)
	if at.distance_squared_to(now) < 0.0001:
		actor.play("idle")
		return
	creature["at"] = now
	creature["heading"] = intention
	actor.position = level.locate(now)
	actor.face(Vector3(intention.x, 0, intention.y), 1.0 - exp(-delta * 12.0))
	actor.play("run" if chasing else "walk")


func _exclamation_texture() -> ImageTexture:
	var image := Image.create_empty(64, 68, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	for y in 68:
		for x in 64:
			var p := Vector2(x, y)
			var radius := (p - Vector2(31.5, 26.5)) / Vector2(30, 25)
			var tail := y >= 45 and y <= 63 and x >= 23 + (y - 45) * 0.25 and x <= 42 - (y - 45) * 0.58
			if radius.length_squared() < 1 or tail:
				image.set_pixel(x, y, Color("#be793f"))
			if radius.length_squared() < 0.83 or (tail and y < 60 and x > 26 + (y - 45) * 0.25 and x < 39 - (y - 45) * 0.48):
				image.set_pixel(x, y, Color("#fff1d2"))
			if ((x >= 28 and x <= 36 and y >= 10 and y <= 29) or p.distance_to(Vector2(32, 36)) < 4.7):
				image.set_pixel(x, y, Color("#d45532"))
	return ImageTexture.create_from_image(image)
