extends Node3D

signal encountered(data: Dictionary)
signal site_changed(site: String)
signal interacted(site: String)
signal region_changed(label: String)
signal noticed_player
signal time_changed

const Layout := preload("res://scripts/trail/field_layout.gd")
const City := preload("res://scripts/trail/capital_layout.gd")
const Town := preload("res://scripts/trail/town_layout.gd")
const TownFolk := preload("res://scripts/trail/town_folk.gd")
const TownProxy := preload("res://scripts/trail/town_proxy.gd")
const TownArea := preload("res://scripts/trail/town_area.gd")
const Landscape := preload("res://scripts/trail/landscape.gd")
const Actor := preload("res://scripts/trail/actor.gd")
const DAY_LENGTH_SECONDS := 18.0 * 60.0
const MINUTES_PER_DAY := 1440.0
const START_MINUTES := 8.0 * 60.0
const START := Landscape.VILLAGE_APPROACH
const WALK_SPEED := 5.20
const RUN_SPEED := 8.00
const CAMERA_HEIGHTS := [7.0, 14.0, 28.0]
const DEFAULT_CAMERA_HEIGHT := 1
const CAMERA_DISTANCE := 5.2
const DEFAULT_YAW := PI / 6.0
const CLIMB_SPEED := 2.35
const CLIMB_ALIGN_TIME := 0.27
const JUMP_PREPARE := 0.12
const JUMP_FLIGHT := 0.63
const JUMP_LANDING := 0.24
const JUMP_HINT_SITE := "hint:jump"
const ACTOR_CLEARANCE := 0.38 / Layout.PLANAR_SCALE
const FOLLOW_SPACING := 1.28 / Layout.PLANAR_SCALE
const FOLLOW_RUN_ENTER_SPEED := (WALK_SPEED + RUN_SPEED) * 0.5
const FOLLOW_RUN_EXIT_SPEED := WALK_SPEED + 0.35
const TRACK_STEP := 0.20 / Layout.PLANAR_SCALE
const LOWEST_PITCH := -12.0
const HIGHEST_PITCH := 64.0
enum Mode { WANDER, ALERT, CHASE, RETURN, COOLDOWN }

var level: Landscape
var area_id := ""
var _outdoors: Landscape
var _settlement: TownArea
var _shown_town := ""
var folk: TownFolk
var searched: Array[String] = []
var _folk_area := "-"
var _town_views: Dictionary = {}
var _field_yaw := DEFAULT_YAW
var _field_pitch := deg_to_rad(CAMERA_HEIGHTS[DEFAULT_CAMERA_HEIGHT])
var traveler: Actor
var followers: Array[Actor] = []
var follower_party: Array[String] = []
var _tracks := PackedVector3Array()
var _encounter_notice: Sprite3D
var flat_position := START
var field_minutes := START_MINUTES
var _light_update := 0.0
var input_direction := Vector2.ZERO
var sprint := false
var enabled := false
var jump_queued := false
var creatures: Array[Dictionary] = []
var nearby_site := ""
var collected: Array[String] = []
var _ladder: Dictionary = {}
var _ladder_start := Vector3.ZERO
var _ladder_end := Vector3.ZERO
var _ladder_exit := Vector2.ZERO
var _ladder_lip := Vector3.ZERO
var _ladder_elapsed := 0.0
var _ladder_climb_time := 0.0
var fusion_enabled := true
var region_label := Layout.VILLAGE
var _rng := RandomNumberGenerator.new()
var _grid := AStarGrid2D.new()
var _pending: Dictionary = {}
var _battle_visibility: Dictionary = {}
var _hint_texture: ImageTexture
var _jump_age := -1.0
var _jump_stride := 0.0
var _jump_start_offset := 0.0
var _arrival_grace := 0.0
var _heading := Vector3.FORWARD
var _speed := 0.0
var _step_velocity := Vector2.ZERO
var _camera_target := Vector3.ZERO
var camera_yaw := DEFAULT_YAW
var camera_pitch := deg_to_rad(CAMERA_HEIGHTS[DEFAULT_CAMERA_HEIGHT])
var camera_height := DEFAULT_CAMERA_HEIGHT
var invert_vertical := false
var _camera_distance := CAMERA_DISTANCE
var _view_yaw := DEFAULT_YAW
var _view_pitch := deg_to_rad(CAMERA_HEIGHTS[DEFAULT_CAMERA_HEIGHT])


func _ready() -> void:
	_rng.seed = 16803
	_outdoors = Landscape.new()
	level = _outdoors
	add_child(level)
	level.build(false, fusion_enabled)
	level.camera.fov = 58.0
	traveler = Actor.new()
	add_child(traveler)
	traveler.configure("traveler", Actor.TRAVELER_HEIGHT)
	_make_grid()
	_hint_texture = _exclamation_texture()
	_encounter_notice = Sprite3D.new()
	_encounter_notice.texture = _hint_texture
	_encounter_notice.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_encounter_notice.pixel_size = 0.014
	_encounter_notice.position.y = 2.18
	traveler.add_child(_encounter_notice)
	_encounter_notice.hide()
	camera_yaw = wrapf(PI + DEFAULT_YAW, -PI, PI)
	_heading = Vector3.BACK
	_build_town_views()
	folk = TownFolk.new()
	add_child(folk)
	load_location(Town.VILLAGE, Town.VILLAGE_ARRIVAL)


func configure(encounters: Array, cleared: Array[String]) -> void:
	var current_level := level
	level = _outdoors
	for state in creatures:
		state["visual"].queue_free()
	creatures.clear()
	_pending = {}
	for item in encounters:
		var data: Dictionary = item
		if data["kind"] == "guardian" and data.get("region", "") in cleared:
			continue
		var position_data: Array = data["position"]
		var count := creatures.size()
		_spawn(data, Vector2(float(position_data[0]), float(position_data[1])))
		if creatures.size() > count and not str(data.get("needs", "")).is_empty() and data["needs"] not in cleared:
			creatures.back()["locked"] = true
	level = current_level
	_show_field_creatures(not Town.is_room(area_id))


func unlock(region: String) -> void:
	for creature in creatures:
		if creature["data"].get("needs", "") == region:
			creature["locked"] = false


func interact() -> void:
	if not enabled or nearby_site.is_empty() or not _ladder.is_empty() or traveler.action == "jump_air":
		return
	if nearby_site.begins_with("ladder:"):
		_begin_climb(int(nearby_site.get_slice(":", 1)), nearby_site.ends_with(":up"))
	else:
		interacted.emit(nearby_site)


func set_collected(ids: Array[String]) -> void:
	collected.assign(ids)
	_outdoors.field.set_collected(collected)
	_update_place()


func _begin_climb(index: int, ascending: bool) -> void:
	if _jump_age >= 0.0:
		return
	_ladder = Layout.LADDER_SITES[index]
	_ladder_elapsed = 0.0
	_ladder_start = level.field_position(_ladder["foot"] if ascending else _ladder["top"])
	_ladder_exit = _ladder["top"] if ascending else _ladder["foot"]
	_ladder_end = level.field_position(_ladder_exit)
	_ladder_climb_time = absf(_ladder_end.y - _ladder_start.y) / CLIMB_SPEED
	var bottom := level.locate(_ladder["foot"])
	var top := level.locate(_ladder["top"])
	_ladder_lip = level.to_global(Layout.ladder_lip(bottom, top))
	_heading = top - bottom
	_heading.y = 0.0
	_heading = _heading.normalized()
	var eye_side := -_heading if ascending else _heading
	camera_yaw = wrapf(atan2(eye_side.x, eye_side.z) + 0.62, -PI, PI)
	_step_velocity = Vector2.ZERO
	jump_queued = false
	nearby_site = ""
	site_changed.emit("")
	for follower in followers:
		follower.play("idle")


func _update_climb(delta: float) -> void:
	_ladder_elapsed += delta
	var going_up := _ladder_end.y > _ladder_start.y
	var foot := _ladder_start if going_up else _ladder_end
	var top := _ladder_end if going_up else _ladder_start
	var walk_time := Layout.LADDER_RUNOUT * Layout.PLANAR_SCALE / WALK_SPEED
	var travel_time := _ladder_climb_time + walk_time
	var elapsed := clampf(_ladder_elapsed - CLIMB_ALIGN_TIME, 0.0, travel_time)
	var progress := elapsed if going_up else travel_time - elapsed
	var bottom := foot + _heading * (0.19 * Layout.PLANAR_SCALE)
	var facing := _heading
	if _ladder_elapsed < CLIMB_ALIGN_TIME:
		traveler.position = traveler.position.lerp(_ladder_start, 1.0 - exp(-delta * 24.0))
		traveler.play("idle")
	elif progress < _ladder_climb_time:
		traveler.position = bottom.lerp(_ladder_lip, progress / _ladder_climb_time)
		traveler.play("climb" if going_up else "climb_down")
	else:
		traveler.position = _ladder_lip.lerp(top, clampf((progress - _ladder_climb_time) / walk_time, 0.0, 1.0))
		facing = _heading if going_up else -_heading
		traveler.play("walk")
	traveler.face(facing, 1.0 - exp(-delta * 24.0))
	if elapsed < travel_time:
		return
	flat_position = _ladder_exit
	traveler.position = _ladder_end
	traveler.play("idle")
	_ladder = {}
	_arrival_grace = 1.5
	_reset_tracks()
	_update_place()


func set_party(members: Array[String]) -> void:
	if follower_party == members:
		return
	for actor in followers:
		actor.hide()
		actor.queue_free()
	followers.clear()
	follower_party.assign(members)
	for member in members:
		var actor := Actor.new()
		add_child(actor)
		actor.configure(member.get_slice("#", 0), 0.88)
		followers.append(actor)
	_reset_tracks()


func show_battle_formation() -> void:
	suspend()
	_encounter_notice.hide()
	_battle_visibility.clear()
	_hide_for_battle(traveler)
	for follower in followers:
		_hide_for_battle(follower)
	for creature: Dictionary in creatures:
		_hide_for_battle(creature["visual"])


func _hide_for_battle(actor: Actor) -> void:
	_battle_visibility[actor] = actor.visible
	actor.hide()


func restore_field_view() -> void:
	for actor in _battle_visibility:
		if is_instance_valid(actor):
			actor.visible = _battle_visibility[actor]
	_battle_visibility.clear()
	level.set_scout_lighting(0.0)
	level.camera.make_current()
	_update_camera(1.0)


func show_encounter_notice() -> Vector2:
	_encounter_notice.show()
	var pixel := level.camera.unproject_position(_encounter_notice.global_position)
	return (pixel / get_viewport().get_visible_rect().size).clamp(Vector2.ZERO, Vector2.ONE)


func _reset_tracks() -> void:
	_tracks.clear()
	var backward := -Vector2(_heading.x, _heading.z)
	var first := flat_position
	for index in range(ceili(FOLLOW_SPACING * followers.size() / TRACK_STEP)):
		var next := first + backward * TRACK_STEP
		if not level.can_walk(next, ACTOR_CLEARANCE):
			break
		first = next
		_tracks.append(level.field_position(first))
	_tracks.reverse()
	_tracks.append(traveler.position)
	for index in followers.size():
		var actor := followers[index]
		actor.visible = not Town.is_room(area_id)
		actor.position = _follow_point((index + 1) * FOLLOW_SPACING)
		actor.face(_heading)
		actor.play("idle")


func _follow_point(gap: float) -> Vector3:
	var point := traveler.position
	for index in range(_tracks.size() - 1, -1, -1):
		var previous := _tracks[index]
		var segment := Layout.map_point(point).distance_to(Layout.map_point(previous))
		if segment <= 0.0001:
			continue
		if gap <= segment:
			return point.lerp(previous, gap / segment)
		gap -= segment
		point = previous
	return point


func _update_followers(delta: float) -> void:
	if Layout.map_point(_tracks[-1]).distance_to(flat_position) >= TRACK_STEP:
		_tracks.append(traveler.position)
		if _tracks.size() > 48:
			_tracks.remove_at(0)
	for index in followers.size():
		var actor := followers[index]
		var current := Layout.map_point(actor.position)
		var target := _follow_point((index + 1) * FOLLOW_SPACING)
		var motion := (Layout.map_point(target) - current).limit_length((RUN_SPEED + 2.0) / Layout.PLANAR_SCALE * delta)
		var feet := move_toward(actor.position.y, target.y, delta * 6.2)
		var radius := 0.32 / Layout.PLANAR_SCALE
		var clearance_y := maxf(feet, actor.position.y)
		var next := level.move_step(current, motion, radius, clearance_y)
		var step := next - current
		actor.position = level.field_position(next)
		actor.position.y = maxf(feet, level.support_height(next, clearance_y, radius))
		if step.length() > 0.007:
			# Trail interpolation can put successive steps on either side of walking speed.
			var speed := step.length() * Layout.PLANAR_SCALE / delta
			var run_threshold := FOLLOW_RUN_EXIT_SPEED if actor.action == "run" else FOLLOW_RUN_ENTER_SPEED
			actor.face(Vector3(step.x, 0, step.y), 1.0 - exp(-delta * 18.0))
			actor.play("run" if speed >= run_threshold else "walk")
		else:
			actor.play("idle")


func _update_place() -> void:
	if Town.is_room(area_id):
		var indoor := Town.site_at(area_id, flat_position) if map_room().storey == 0 else ""
		var near := folk.nearest(flat_position)
		# A resident behind a counter keeps the counter's service; others are spoken to.
		_apply_place(indoor if not indoor.is_empty() else near, Town.title(area_id))
		return
	area_id = Town.VILLAGE if Town.FIELD_BOUNDS.has_point(flat_position) else (City.ID if City.inside(flat_position) else "")
	var site := ""
	if area_id == Town.VILLAGE:
		site = Town.site_at(Town.VILLAGE, Town.from_field(flat_position))
	elif area_id == City.ID:
		site = City.site(flat_position)
	if site.is_empty() and fusion_enabled and flat_position.distance_to(Landscape.FUSION_SITE) < 1.85:
		site = "fusion"
	if site.is_empty():
		var nearest := 2.45 / Layout.PLANAR_SCALE
		for index in Layout.LADDER_SITES.size():
			var placement: Dictionary = Layout.LADDER_SITES[index]
			for end in ["foot", "top"]:
				var distance := flat_position.distance_to(placement[end])
				if distance < nearest:
					nearest = distance
					site = "ladder:%d:%s" % [index, "up" if end == "foot" else "down"]
		for id in Layout.LOOT:
			if id in collected:
				continue
			var distance := flat_position.distance_to(Layout.LOOT[id]["at"])
			if distance < nearest:
				nearest = distance
				site = "loot:" + id
	if site.is_empty() and "meadow_cove" not in collected:
		if flat_position.distance_to(Layout.MEADOW_STEP) < 1.6 and flat_position.y > Layout.MEADOW_STEP.y:
			site = JUMP_HINT_SITE
	if site.is_empty() and not area_id.is_empty():
		site = folk.nearest(flat_position)
	_apply_place(site, Layout.zone(flat_position))


func _apply_place(site: String, label: String) -> void:
	if site != nearby_site:
		nearby_site = site
		site_changed.emit(site)
	if label != region_label:
		region_label = label
		region_changed.emit(label)


func travel_through(site: String) -> void:
	if site == City.KEEP_ENTRY_SITE and area_id == City.ID:
		load_location("royal_keep", Town.ROOM_ARRIVAL)
	elif site.begins_with("gate:"):
		# Step a little past the gate so the party does not stand on the boundary.
		var ahead := Vector2(_heading.x, _heading.z).normalized() * 1.2
		set_location(flat_position + ahead)
	elif site == "leave_room" and Town.is_room(area_id):
		if City.is_room(area_id):
			if City.INTERIORS.has(area_id):
				var inner: Dictionary = City.INTERIORS[area_id]
				load_location(inner["parent"], inner["back"])
			else:
				load_location(City.ID, City.outside(area_id), City.door_facing(area_id))
		else:
			var exit_at := Town.outside_door(area_id)
			var forward := Town.to_field(exit_at) - Town.to_field(Town.door(area_id))
			load_location(Town.VILLAGE, exit_at, forward.normalized())
	elif site.begins_with("go:") and site == nearby_site:
		load_location(site.trim_prefix("go:"), Vector2(0, 2.48))
	elif site.begins_with("door:") and area_id in [Town.VILLAGE, City.ID] and site == nearby_site:
		var id := site.get_slice(":", 1)
		if Town.is_room(id):
			load_location(id, Town.ROOM_ARRIVAL)


func map_location() -> Vector2:
	return Town.from_field(flat_position) if area_id == Town.VILLAGE else flat_position


func map_heading() -> Vector2:
	var heading := Vector2(_heading.x, _heading.z)
	return -heading if area_id == Town.VILLAGE else heading


func map_room() -> TownArea:
	return level as TownArea


const OLD_CASTLE_ROOMS := ["royal_hall_w", "royal_hall_e", "upper_keep", "castle_gallery", "castle_guest", "castle_throne", "castle_royal", "castle_princess", "castle_top"]


func load_location(area: String, at: Vector2, exit_facing := Vector2.ZERO) -> void:
	if area in OLD_CASTLE_ROOMS:
		area = "royal_keep"
	var current_room := Town.is_room(area_id)
	var room := Town.is_room(area)
	if area == Town.VILLAGE:
		at = Town.to_field(at)
	elif area != City.ID and not area.is_empty() and not room:
		at = Town.FIELD_GATE - Vector2.DOWN
		area = ""
	if room and not current_room:
		_field_yaw = camera_yaw
		_field_pitch = camera_pitch
	if (room or current_room) and area_id != area:
		if is_instance_valid(_settlement):
			_settlement.hide()
			_settlement.queue_free()
			_settlement = null
		_outdoors.visible = not room
		level = _outdoors
		if room:
			_settlement = TownArea.new()
			add_child(_settlement)
			_settlement.build_area(area)
			level = _settlement
		level.camera.make_current()
		level.set_field_hour(field_minutes / 60.0)
		camera_yaw = 0.0 if room else _field_yaw
		camera_pitch = deg_to_rad(0.0 if area == "royal_keep" else 20.0) if room else _field_pitch
		_camera_distance = (4.8 if area == "royal_keep" else 3.9) if room else CAMERA_DISTANCE
		_heading = Vector3.FORWARD
		_show_field_creatures(not room)
	if not exit_facing.is_zero_approx():
		_heading = Vector3(exit_facing.x, 0, exit_facing.y)
		camera_yaw = atan2(-exit_facing.x, -exit_facing.y)
	area_id = area
	set_location(at)


func _show_field_creatures(outdoors: bool) -> void:
	for state in creatures:
		var actor: Node3D = state["visual"]
		actor.visible = outdoors
		actor.set_process(outdoors)
		state["notice"].hide()


func set_location(requested: Vector2) -> void:
	if level != null and level.has_method("reset_storey"):
		level.reset_storey(requested)
	_ladder = {}
	if requested.is_finite() and level.can_walk(requested, ACTOR_CLEARANCE, level.support_height(requested, INF, ACTOR_CLEARANCE)):
		flat_position = requested
	else:
		var fallback := Town.ROOM_ARRIVAL if Town.is_room(area_id) else START
		flat_position = level.nearby_walkable(requested, fallback, ACTOR_CLEARANCE)
	_step_velocity = Vector2.ZERO
	_jump_age = -1.0
	jump_queued = false
	_arrival_grace = 1.45
	traveler.play("idle")
	traveler.position = level.field_position(flat_position)
	traveler.position.y = level.support_height(flat_position, INF, ACTOR_CLEARANCE)
	traveler.face(_heading)
	_show_town(_town_at(flat_position))
	_populate()
	_reset_tracks()
	_camera_target = traveler.position
	_update_place()
	_update_camera(1.0)


func suspend() -> void:
	enabled = false
	input_direction = Vector2.ZERO
	_step_velocity = Vector2.ZERO
	jump_queued = false


func resume() -> void:
	enabled = true
	_encounter_notice.hide()


func orbit_camera(movement: Vector2) -> void:
	if not enabled:
		return
	camera_yaw = wrapf(camera_yaw - movement.x * 0.0066, -PI, PI)
	var vertical_motion := -movement.y if invert_vertical else movement.y
	camera_pitch = clampf(camera_pitch - vertical_motion * 0.0044, deg_to_rad(-30.0 if area_id == "royal_keep" else LOWEST_PITCH), deg_to_rad(HIGHEST_PITCH))
	if Town.is_room(area_id):
		camera_pitch = clampf(camera_pitch, deg_to_rad(-30 if area_id == "royal_keep" else 6), deg_to_rad(42))


func set_camera_height(preset: int) -> void:
	camera_height = clampi(preset, 0, CAMERA_HEIGHTS.size() - 1)
	camera_pitch = deg_to_rad(CAMERA_HEIGHTS[camera_height])
	_update_camera(1.0)


func center_camera() -> void:
	camera_yaw = wrapf(atan2(-_heading.x, -_heading.z) + DEFAULT_YAW, -PI, PI)
	camera_pitch = deg_to_rad(CAMERA_HEIGHTS[camera_height])
	_update_camera(1.0)


func queue_jump() -> void:
	if enabled and _jump_age < 0.0 and _ladder.is_empty():
		jump_queued = traveler.position.y - level.support_height(flat_position, traveler.position.y, ACTOR_CLEARANCE) <= 0.055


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
		_pending["visual"].position = level.field_position(_pending["home"])
		_pending["path"] = PackedVector2Array()
	_pending = {}


func set_field_minutes(minutes: float) -> void:
	if not is_finite(minutes):
		return
	field_minutes = fposmod(minutes, MINUTES_PER_DAY)
	level.set_field_hour(field_minutes / 60.0)
	time_changed.emit()


func _advance_clock(delta: float) -> void:
	var previous := floori(field_minutes)
	field_minutes = fposmod(field_minutes + delta * MINUTES_PER_DAY / DAY_LENGTH_SECONDS, MINUTES_PER_DAY)
	_light_update += delta
	if _light_update >= 0.20:
		_light_update = 0.0
		level.set_field_hour(field_minutes / 60.0)
	if floori(field_minutes) != previous:
		time_changed.emit()


func clock_text() -> String:
	var minutes := floori(field_minutes)
	var hour := floori(minutes / 60.0)
	var period := "夜"
	if hour >= 5 and hour < 9:
		period = "朝"
	elif hour >= 9 and hour < 17:
		period = "昼"
	elif hour >= 17 and hour < 20:
		period = "夕"
	return "%s %02d:%02d" % [period, hour, minutes % 60]


func _physics_process(delta: float) -> void:
	if not enabled:
		return
	_advance_clock(delta)
	_arrival_grace = maxf(0.0, _arrival_grace - delta)
	if not _ladder.is_empty():
		_update_climb(delta)
		_update_camera(1.0 - exp(-delta * 7.0))
		return
	var room := Town.is_room(area_id)
	var before := flat_position
	_update_player(delta)
	if not room and area_id == City.ID and City.crosses_keep_entrance(before, flat_position):
		interacted.emit(City.KEEP_ENTRY_SITE)
		return
	if room and map_room().storey == 0 and flat_position.y > before.y and flat_position.y >= Town.ROOM_GATE.y - 0.12 and absf(flat_position.x) < 0.49 and _jump_age < 0.0:
		interacted.emit("leave_room")
		return
	if not room and _town_at(flat_position) != _shown_town:
		interacted.emit("gate:" + _town_at(flat_position))
		return
	if not room:
		_update_followers(delta)
	if not enabled:
		return
	if room and level.has_method("advance"):
		level.advance(flat_position)
		folk.show_floor(level)
	folk.update(delta, flat_position)
	if not room and _shown_town.is_empty():
		for creature in creatures:
			_update_creature(creature, delta)
			if not enabled:
				break
	_update_camera(1.0 - exp(-delta * 5.4))


func _update_player(delta: float) -> void:
	var relative := Vector3(input_direction.x, 0, input_direction.y).rotated(Vector3.UP, _view_yaw)
	var wanted := Vector2(relative.x, relative.z).limit_length() * (RUN_SPEED if sprint else WALK_SPEED)
	if jump_queued and _jump_age < 0.0:
		_jump_age = 0.0
		_jump_stride = clampf(maxf(_step_velocity.length(), wanted.length() * 0.65) / RUN_SPEED, 0.0, 1.0)
		_jump_start_offset = maxf(0.0, traveler.position.y - level.field_position(flat_position).y)
	jump_queued = false
	var air := _jump_age >= JUMP_PREPARE and _jump_age < JUMP_PREPARE + JUMP_FLIGHT
	var acceleration := 35.0 if wanted.length_squared() > 0.0 else 43.0
	if air:
		acceleration = 16.0 if wanted.length_squared() > 0.0 else 6.0
	_step_velocity = _step_velocity.move_toward(wanted, delta * acceleration)
	var old_feet := traveler.position.y
	var next := level.move_step(flat_position, _step_velocity * delta / Layout.PLANAR_SCALE, ACTOR_CLEARANCE, old_feet)
	if not can_walk_past_folk(next):
		next = flat_position
		_step_velocity = Vector2.ZERO
	var motion := next - flat_position
	_speed = motion.length() * Layout.PLANAR_SCALE / delta
	flat_position = next
	if _speed > 0.03:
		_heading = Vector3(motion.x, 0, motion.y).normalized()
		traveler.face(_heading, 1.0 - exp(-delta * 17.0))
	var lift := _advance_jump(delta)
	var position_on_ground := level.field_position(flat_position)
	var support := level.support_height(flat_position, old_feet, ACTOR_CLEARANCE)
	var feet := maxf(support, move_toward(old_feet, support, delta * 5.8))
	if traveler.action == "jump_air":
		feet = position_on_ground.y + _jump_start_offset + lift
		var falling := _jump_age > JUMP_PREPARE + JUMP_FLIGHT * 0.5
		if falling and feet < support:
			_jump_age = JUMP_PREPARE + JUMP_FLIGHT
			traveler.play_jump("jump_land", 0.0, _jump_stride)
		feet = maxf(feet, support)
	if _jump_age < 0.0:
		if _speed > 0.16:
			var pace := clampf(_speed / (7.5 if sprint else 4.8), 0.68, 1.18)
			traveler.play("run" if sprint else "walk", pace)
		else:
			traveler.play("idle")
	traveler.position = position_on_ground
	traveler.position.y = feet
	_update_place()


func _advance_jump(delta: float) -> float:
	if _jump_age < 0.0:
		return 0.0
	_jump_age += delta
	if _jump_age < JUMP_PREPARE:
		traveler.play_jump("jump_prepare", _jump_age / JUMP_PREPARE, _jump_stride)
		return 0.0
	var flight := (_jump_age - JUMP_PREPARE) / JUMP_FLIGHT
	if flight < 1.0:
		traveler.play_jump("jump_air", flight, _jump_stride)
		return 4.0 * lerpf(0.86, 1.04, _jump_stride) * flight * (1.0 - flight)
	var landing := (_jump_age - JUMP_PREPARE - JUMP_FLIGHT) / JUMP_LANDING
	if landing < 1.0:
		traveler.play_jump("jump_land", landing, _jump_stride)
	else:
		_jump_age = -1.0
	return 0.0


func _update_camera(weight: float) -> void:
	var room := Town.is_room(area_id)
	var target_yaw := camera_yaw
	var target_pitch := clampf(camera_pitch, deg_to_rad(-30 if area_id == "royal_keep" else -16), deg_to_rad(42)) if room else camera_pitch
	_view_yaw = lerp_angle(_view_yaw, target_yaw, weight)
	_view_pitch = lerpf(_view_pitch, target_pitch, weight)
	var ground := traveler.position if not _ladder.is_empty() else level.field_position(flat_position)
	var forward := Vector3(_step_velocity.x, 0, _step_velocity.y).limit_length() * 0.38
	_camera_target = _camera_target.lerp(ground + forward, weight)
	var pivot := _camera_target + Vector3.UP * 1.15
	var orbit := Vector3(0, sin(_view_pitch), cos(_view_pitch)).rotated(Vector3.UP, _view_yaw)
	var camera_span := (4.8 if area_id == "royal_keep" else 3.9) if room else CAMERA_DISTANCE
	var desired := pivot + orbit * camera_span
	var camera_floor := ground.y if room else level.field_position(Layout.map_point(desired)).y
	desired.y = maxf(desired.y, camera_floor + 0.54)
	var town_camera := room or area_id in [Town.VILLAGE, City.ID]
	var range_to_eye := maxf(0.18 if town_camera else 1.32, level.clear_camera_distance(pivot, desired))
	_camera_distance = minf(range_to_eye, lerpf(_camera_distance, range_to_eye, weight))
	var eye := pivot + pivot.direction_to(desired) * _camera_distance
	if not room:
		eye.y = maxf(eye.y, level.field_position(Layout.map_point(eye)).y + 0.42)
	level.camera.position = eye
	var ahead := (0.95 if room else 1.85) * cos(_view_pitch) * clampf(_camera_distance / camera_span, 0.42, 1.0)
	var upward := maxf(0.0, -sin(_view_pitch)) * 3.0
	var lift := 1.7 if room and area_id == "royal_keep" else 0.94
	var target := Vector3(0, lift + upward, -ahead).rotated(Vector3.UP, _view_yaw)
	level.camera.look_at(_camera_target + target)


func _make_grid() -> void:
	_grid.region = Rect2i(Layout.BOUNDS)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for z in range(_grid.region.position.y, _grid.region.end.y):
		for x in range(_grid.region.position.x, _grid.region.end.x):
			if Town.FIELD_BOUNDS.has_point(Vector2(x, z)) or City.inside(Vector2(x, z)) or not level.can_walk(Vector2(x, z), 0.52):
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
	if not level.can_walk(at, 0.46):
		visual.free()
		return
	add_child(visual)
	var guardian: bool = data["kind"] == "guardian"
	visual.configure(data["species"], 2.05 if guardian else 1.08)
	visual.position = level.field_position(at)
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
		"mode": Mode.WANDER, "timer": _rng.randf_range(0.15, 0.9), "locked": false,
		"heading": Vector2.DOWN, "repath": 0.0,
	})


func _update_creature(creature: Dictionary, delta: float) -> void:
	var visual: Actor = creature["visual"]
	var notice: Sprite3D = creature["notice"]
	var position_2d: Vector2 = creature["at"]
	var distance := position_2d.distance_to(flat_position) * Layout.PLANAR_SCALE
	creature["timer"] -= delta
	if distance > 65.0:
		if visual.visible:
			visual.hide()
			visual.set_process(false)
			creature["at"] = creature["home"]
			visual.position = level.field_position(creature["home"])
			creature["path"] = PackedVector2Array()
			if creature["mode"] != Mode.COOLDOWN:
				creature["mode"] = Mode.WANDER
		return
	visual.set_process(true)
	notice.visible = creature["mode"] == Mode.ALERT or (creature["mode"] == Mode.CHASE and creature["timer"] > 0)
	if creature["mode"] == Mode.COOLDOWN:
		visual.visible = creature["timer"] < 1.7
		if creature["timer"] <= 0 and distance > 2.4:
			creature["mode"] = Mode.WANDER
		return
	visual.visible = true
	var village_safe := Layout.VILLAGE_BOUNDS.has_point(flat_position) or City.inside(flat_position)
	if creature["locked"] or village_safe:
		notice.hide()
		if creature["mode"] in [Mode.ALERT, Mode.CHASE]:
			creature["mode"] = Mode.RETURN
			_set_route(creature, creature["home"])
		if creature["locked"]:
			visual.play("idle")
			return
	if creature["mode"] == Mode.ALERT:
		visual.face(Vector3(flat_position.x - position_2d.x, 0, flat_position.y - position_2d.y), 0.22)
		if creature["timer"] <= 0:
			creature["mode"] = Mode.CHASE
			creature["timer"] = 0.62
			creature["repath"] = 0.0
		return
	if creature["mode"] == Mode.WANDER:
		var toward := position_2d.direction_to(flat_position)
		if not village_safe and _arrival_grace <= 0 and (distance < 2.8 or (distance < 7.7 and toward.dot(creature["heading"]) > -0.10)) and level.sees(position_2d, flat_position):
			creature["mode"] = Mode.ALERT
			creature["timer"] = 0.59
			notice.show()
			noticed_player.emit()
			visual.play("idle")
			return
		if creature["timer"] <= 0:
			_wander(creature)
	if creature["mode"] == Mode.CHASE:
		if distance < 0.77 and _jump_age < 0.0:
			_pending = creature
			notice.hide()
			suspend()
			encountered.emit(creature["data"])
			return
		var home: Vector2 = creature["home"]
		if distance > 14.0 or position_2d.distance_to(home) * Layout.PLANAR_SCALE > 20.0:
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
		var candidate := center + Vector2.from_angle(_rng.randf_range(0, TAU)) * (_rng.randf_range(1.8, 4.7) / Layout.PLANAR_SCALE)
		if Layout.VILLAGE_BOUNDS.has_point(candidate) or candidate.distance_to(at) < 1.2 / Layout.PLANAR_SCALE or not level.can_walk(candidate, 0.48):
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
	if offset.length() < 0.34 / Layout.PLANAR_SCALE:
		route.remove_at(0)
		creature["path"] = route
		return
	var chasing: bool = creature["mode"] == Mode.CHASE
	var speed := 5.75 if chasing else 1.45
	if creature["data"]["kind"] == "guardian":
		speed *= 0.86
	var intention := offset.normalized()
	var now := level.move_step(at, intention * minf(offset.length(), speed * delta / Layout.PLANAR_SCALE), 0.46 / Layout.PLANAR_SCALE)
	if Town.FIELD_BOUNDS.has_point(now) or City.inside(now):
		creature["path"] = PackedVector2Array()
		actor.play("idle")
		return
	if at.distance_squared_to(now) < 0.0001:
		actor.play("idle")
		return
	creature["at"] = now
	creature["heading"] = intention
	actor.position = level.field_position(now)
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


func _town_at(at: Vector2) -> String:
	if Town.FIELD_BOUNDS.has_point(at):
		return Town.VILLAGE
	return City.ID if City.inside(at) else ""


func _build_town_views() -> void:
	for pair in [[Town.VILLAGE, "SericaVillage"], [City.ID, "Grandia"]]:
		var detail: Node3D = _outdoors.find_child(pair[1], true, false)
		if detail == null:
			push_error("Missing town scenery: " + pair[1])
			continue
		var proxy := TownProxy.new()
		proxy.transform = detail.transform
		detail.get_parent().add_child(proxy)
		if pair[0] == Town.VILLAGE:
			proxy.build_village(detail)
		else:
			_outdoors.field.grandia_proxy = proxy.build_city(detail.terrain)
		_town_views[pair[0]] = [detail, proxy]


func _show_town(id: String) -> void:
	if Town.is_room(area_id):
		return
	_shown_town = id
	for key: String in _town_views:
		_town_views[key][0].visible = key == id
		_town_views[key][1].visible = key != id
	_show_field_creatures(id.is_empty())


func _populate() -> void:
	var area := area_id if Town.is_room(area_id) else _shown_town
	if area == _folk_area:
		return
	_folk_area = area
	folk.populate(area, level, searched)
	_update_place()


func can_walk_past_folk(at: Vector2) -> bool:
	for entry: Dictionary in folk.spots:
		if not folk.same_floor(entry):
			continue
		var gap: float = at.distance_to(entry["at"])
		if gap < 0.42 and gap < flat_position.distance_to(entry["at"]):
			return false
	return true
