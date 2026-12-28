extends "res://scripts/trail/castle_room.gd"
## Masonry, timber openings and scaled furnishing for shops and homes.

var outside_yaw := 0.0
var _window_requests: Array = []
var _lantern_requests: Array = []
var _installed_fittings: Array[AABB] = []


func _walls(i: int, material: String, base: String) -> void:
	var plan := floor_rect(i)
	var ground := floor_rect(0)
	var half := plan.size.x * 0.5
	var back := plan.position.y
	var front := ground.end.y
	_floor_tiles(i, plan, floor_openings(i), base, i > 0)
	_box(i, Vector3(0, h * 0.5, back - 0.12), Vector3(plan.size.x + 0.5, h, 0.24), material)
	_box(i, Vector3(0, 0.10, back + 0.03), Vector3(plan.size.x, 0.20, 0.12), "oak")
	_box(i, Vector3(0, h - 0.09, back + 0.05), Vector3(plan.size.x, 0.15, 0.14), "oak")
	for side: float in [-1.0, 1.0]:
		_box(i, Vector3(side * (half + 0.12), h * 0.5, (back + front) * 0.5), Vector3(0.24, h, front - back), material)
		_box(i, Vector3(side * (half - 0.03), 0.105, (back + front) * 0.5), Vector3(0.11, 0.21, front - back), "oak")
		for fraction: float in [0.05, 0.52, 0.98]:
			var z := lerpf(back, front, fraction)
			_solid_box(i, Vector3(side * (half - 0.04), h * 0.5, z), Vector3(0.16, h, 0.21), "oak")
		var beam_y := h - 0.105
		_box(i, Vector3(side * (half - 0.04), beam_y, (front + back) * 0.5), Vector3(0.18, 0.21, front - back), "oak")


func _house_front(height: float, material: String, door_height: float) -> void:
	var plan := floor_rect(0)
	RoomEnclosure.build_front(self, plan.size.x * 0.5, height, plan.end.y, 0.71, door_height, _mat(material), _mat("wood"), _mat("steel"))
	camera_boxes.append(AABB(Vector3(plan.position.x, 0, plan.end.y), Vector3(plan.size.x, height, 0.32)))


func _flat_roof(height: float, material: String, beams: int) -> void:
	var plan := floor_rect(0)
	var extent := plan.grow(0.15)
	RoomEnclosure.build_ceiling(self, extent.position.x, extent.end.x, extent.position.y, extent.end.y, height,
		_mat(material), _mat("oak"), beams)
	camera_boxes.append(AABB(Vector3(extent.position.x, height - 0.22, extent.position.y),
		Vector3(extent.size.x, 0.46, extent.size.y)))


func _pendant(i: int, at: Vector2, fixing: float, power: float, size := 0.46) -> void:
	var ceiling := i * h + fixing
	var lamp := RoyalProps.chandelier(levels[i], Vector3(at.x, ceiling - 0.65, at.y), ceiling, size, power)
	lamp.omni_range = 9.6
	lamp.omni_attenuation = 0.95
	_lit(lamp)


func _open_window(i: int, at: Vector3, dimensions: Vector2, yaw: float, stained := false, light := true) -> void:
	_window_requests.append([i, at, dimensions, yaw, stained, light])


func _wall_lantern(i: int, at: Vector3, yaw: float, power: float) -> void:
	_lantern_requests.append([i, at, yaw, power])


func _finish_fittings() -> void:
	# Place glazing first. Furniture, partitions, posts and adjacent fittings all
	# participate in the clearance check before fixtures are mounted.
	for entry: Array in _window_requests:
		var dimensions: Vector2 = entry[2]
		var span := Vector2(dimensions.x * 1.18 + 0.12, dimensions.y + 0.16)
		var slot := _wall_slot(entry[0], entry[1], entry[3], span, 0.39)
		if slot.is_finite():
			_fit_window(entry[0], slot, dimensions, entry[3], entry[4], entry[5])
	for entry: Array in _lantern_requests:
		var anchor := _wall_slot(entry[0], entry[1] - Vector3.UP * 0.075, entry[2], Vector2(0.57, 0.69), 0.46)
		if anchor.is_finite():
			_lantern(entry[0], anchor + Vector3.UP * 0.075, entry[2], entry[3])
	_window_requests.clear()
	_lantern_requests.clear()


func _wall_slot(i: int, desired: Vector3, yaw: float, span: Vector2, depth: float) -> Vector3:
	var tangent := Vector3.RIGHT.rotated(Vector3.UP, yaw)
	var inward := Vector3.BACK.rotated(Vector3.UP, yaw)
	var size := tangent.abs() * span.x + inward.abs() * depth + Vector3.UP * span.y
	var room := floor_rect(0).grow(-span.x * 0.5 - 0.16)
	var along_x := absf(tangent.x) > 0.5
	for shift: float in [0.0, -0.32, 0.32, -0.64, 0.64, -0.96, 0.96, -1.28, 1.28, -1.60, 1.60, -1.92, 1.92]:
		var point := desired + tangent * shift
		var coordinate := point.x if along_x else point.z
		var ends := Vector2(room.position.x, room.end.x) if along_x else Vector2(room.position.y, room.end.y)
		if coordinate < ends.x or coordinate > ends.y:
			continue
		var middle := point + inward * (depth * 0.45) + Vector3.UP * i * h
		var bounds := AABB(middle - size * 0.5, size)
		if _fitting_clear(bounds):
			_installed_fittings.append(bounds)
			return point
	return Vector3.INF


func _fitting_clear(bounds: AABB) -> bool:
	for barrier: AABB in camera_boxes:
		if barrier.intersects(bounds):
			return false
	for fitting: AABB in _installed_fittings:
		if fitting.intersects(bounds):
			return false
	return true


func _fit_window(i: int, at: Vector3, dimensions: Vector2, yaw: float, stained: bool, light: bool) -> void:
	var inward := Vector3.BACK.rotated(Vector3.UP, yaw)
	if stained:
		windows.add_opening(at + Vector3.UP * (i * h - dimensions.y * 0.5), dimensions, yaw, 0.74)
	else:
		_timber_window(i, at, dimensions, yaw)
	if light:
		_window_light(i, at + inward * 0.30, inward, 10.4)
		var latest := _daylight.back() as SpotLight3D
		latest.set_meta("window_out", (-inward).rotated(Vector3.UP, outside_yaw))


func _counter(i: int, at: Vector2, width: float) -> void:
	_solid_box(i, Vector3(at.x, 0.262, at.y), Vector3(width, 0.524, 0.54), "wood")
	_box(i, Vector3(at.x, 0.552, at.y), Vector3(width + 0.12, 0.061, 0.67), "oak")
	var panels := maxi(2, roundi(width / 0.69))
	var span := width / panels
	for k in panels:
		var x := at.x - width * 0.5 + span * (k + 0.5)
		_box(i, Vector3(x, 0.266, at.y + 0.28), Vector3(span - 0.055, 0.365, 0.075), "oak")
		_box(i, Vector3(x, 0.266, at.y + 0.322), Vector3(span - 0.16, 0.268, 0.033), "wood")
	_box(i, Vector3(at.x, 0.096, at.y + 0.327), Vector3(width, 0.043, 0.042), "gold")


func _vessel(i: int, at: Vector2, model: String, size := 0.85) -> void:
	RoyalProps.place(levels[i], model, Vector3(at.x, i * h, at.y), Vector3.ONE * size)
	var plan := Vector2.ONE * 0.75 * size
	_block(i, at, plan)
	_bound(i, Vector3(at.x, size * 0.43, at.y), Vector3(plan.x, size * 0.86, plan.y))


func _dining(i: int, at: Vector2, width: float, depth: float, turn := 0.0, dressed := true) -> void:
	_table(i, at.x, at.y, width, depth, "linen" if dressed else "", turn)
	for side: float in [-1.0, 1.0]:
		var offset := Vector3(side * (width * 0.5 + 0.36), 0, 0).rotated(Vector3.UP, turn)
		_chair(i, at.x + offset.x, at.y + offset.z, -side, turn)
	RoyalProps.place(levels[i], "Jar", Vector3(at.x, i * h + 0.648, at.y), Vector3.ONE * 0.49)


func _pew(i: int, at: Vector2, width: float) -> void:
	RoyalProps.place(levels[i], "ChapelPew", Vector3(at.x, i * h, at.y), Vector3(width / 2.0, 1.0, 1.0))
	_block(i, at, Vector2(width, 0.47))
	_bound(i, Vector3(at.x, 0.45, at.y), Vector3(width, 0.91, 0.53))
