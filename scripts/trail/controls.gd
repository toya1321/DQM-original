extends Control

signal direction_changed(direction: Vector2)
signal jump_pressed
signal sprint_changed(enabled: bool)
signal camera_dragged(movement: Vector2)

const RIM := Color("#d9b87c")
const PAPER := Color("#f6e6c6")
const CENTER := Color("#1b302cdd")
const KEY := Color("#2d4943")
const ACTIVE := Color("#a6763c")

var sprint := false
var _stick_id := -2
var _direction := Vector2.ZERO
var _keys: Dictionary = {}
var _jump_id := -2
var _camera_id := -2
var _camera_point := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func reset() -> void:
	_stick_id = -2
	_jump_id = -2
	_camera_id = -2
	_keys.clear()
	_set_direction(Vector2.ZERO)
	queue_redraw()


func _local_point(point: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * point


func _stick_center() -> Vector2:
	return Vector2(110, size.y - 101)


func _jump_center() -> Vector2:
	return Vector2(size.x - 81, size.y - 77)


func _sprint_center() -> Vector2:
	return Vector2(size.x - 170, size.y - 53)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if _pointer(event.index, _local_point(event.position), event.pressed, event.canceled):
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if _drag(event.index, _local_point(event.position)):
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
		if _pointer(-1, _local_point(event.position), event.pressed, event.canceled):
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			if _drag(-1, _local_point(event.position)):
				get_viewport().set_input_as_handled()
		else:
			_pointer(-1, _local_point(event.position), false, false)
	elif event is InputEventKey:
		_keyboard(event)


func _keyboard(event: InputEventKey) -> void:
	if event.echo:
		return
	var key := event.physical_keycode
	if key == KEY_SPACE and event.pressed:
		jump_pressed.emit()
		get_viewport().set_input_as_handled()
	elif key == KEY_SHIFT and event.pressed:
		_toggle_sprint()
		get_viewport().set_input_as_handled()
	else:
		var mapping := {
			KEY_W: Vector2.UP, KEY_UP: Vector2.UP, KEY_S: Vector2.DOWN, KEY_DOWN: Vector2.DOWN,
			KEY_A: Vector2.LEFT, KEY_LEFT: Vector2.LEFT, KEY_D: Vector2.RIGHT, KEY_RIGHT: Vector2.RIGHT,
		}
		if not mapping.has(key):
			return
		if event.pressed:
			_keys[key] = mapping[key]
		else:
			_keys.erase(key)
		if _stick_id == -2:
			_set_direction(_key_direction())
		get_viewport().set_input_as_handled()


func _key_direction() -> Vector2:
	var total := Vector2.ZERO
	for direction in _keys.values():
		total += direction
	return total.limit_length()


func _pointer(id: int, at: Vector2, pressed: bool, canceled: bool) -> bool:
	if not pressed or canceled:
		if id == _stick_id:
			_stick_id = -2
			_set_direction(_key_direction())
			return true
		if id == _jump_id:
			_jump_id = -2
			queue_redraw()
			return true
		if id == _camera_id:
			_camera_id = -2
			return true
		return false
	if not Rect2(Vector2.ZERO, size).has_point(at):
		return false
	if _stick_id == -2 and at.distance_to(_stick_center()) <= 90:
		_stick_id = id
		_update_direction(at)
		return true
	if at.distance_to(_jump_center()) <= 43:
		_jump_id = id
		jump_pressed.emit()
		queue_redraw()
		return true
	if at.distance_to(_sprint_center()) <= 33:
		_toggle_sprint()
		return true
	if _camera_id == -2 and at.x >= size.x * 0.50:
		_camera_id = id
		_camera_point = at
		return true
	return false


func _drag(id: int, at: Vector2) -> bool:
	if id == _stick_id:
		_update_direction(at)
		return true
	if id == _camera_id:
		var offset := at - _camera_point
		_camera_point = at
		if offset.length_squared() > 0.01:
			camera_dragged.emit(offset)
		return true
	return false


func _toggle_sprint() -> void:
	sprint = not sprint
	sprint_changed.emit(sprint)
	queue_redraw()


func _update_direction(at: Vector2) -> void:
	var offset := at - _stick_center()
	if offset.length() < 17:
		_set_direction(Vector2.ZERO)
	else:
		_set_direction(Vector2.from_angle(roundf(offset.angle() / (PI / 4.0)) * (PI / 4.0)))


func _set_direction(direction: Vector2) -> void:
	if direction.is_equal_approx(_direction):
		return
	_direction = direction
	direction_changed.emit(_direction)
	queue_redraw()


func _draw() -> void:
	var center := _stick_center()
	draw_circle(center + Vector2(0, 5), 87, Color(0.03, 0.07, 0.07, 0.45), true, -1, true)
	draw_circle(center, 86, CENTER, true, -1, true)
	draw_arc(center, 85, 0, TAU, 72, Color("#c5aa7588"), 2, true)
	const POINTERS := [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]
	for direction in POINTERS:
		var point: Vector2 = center + direction * 47
		var selected := _direction.dot(direction) > 0.59
		draw_circle(point, 30, ACTIVE if selected else KEY, true, -1, true)
		draw_arc(point, 29, 0, TAU, 32, RIM if selected else Color("#809275"), 1.5, true)
		var sideways: Vector2 = direction.orthogonal()
		draw_colored_polygon(PackedVector2Array([
			point + direction * 10.0,
			point - direction * 7.0 + sideways * 9.0,
			point - direction * 7.0 - sideways * 9.0,
		]), PAPER)
	draw_circle(center, 12, Color("#42594d"), true, -1, true)
	draw_arc(center, 12, 0, TAU, 24, Color("#a79166"), 1.5, true)
	_draw_action(_sprint_center(), 32, "走る", sprint, 15)
	_draw_action(_jump_center(), 42, "ジャンプ", _jump_id != -2, 16)


func _draw_action(at: Vector2, radius: float, text: String, active: bool, font_size: int) -> void:
	draw_circle(at + Vector2(0, 4), radius + 1, Color("#121f1dbb"), true, -1, true)
	draw_circle(at, radius, ACTIVE if active else CENTER, true, -1, true)
	draw_arc(at, radius - 2, 0, TAU, 48, RIM, 2, true)
	draw_arc(at, radius - 6, 0, TAU, 48, Color("#e5c58d55"), 1, true)
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, at + Vector2(-width / 2, font_size * 0.31), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, PAPER)
