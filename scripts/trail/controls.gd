extends Control

signal direction_changed(direction: Vector2)
signal jump_pressed
signal sprint_changed(enabled: bool)
signal camera_dragged(movement: Vector2)
signal interact_pressed

const Layout := preload("res://scripts/trail/field_layout.gd")

const WindowStyle := preload("res://scripts/window_style.gd")

var sprint := false
var interaction_label := ""
var blocks_pointer: Callable
var _interaction_id := -2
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
	_interaction_id = -2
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


func _interaction_center() -> Vector2:
	return Vector2(size.x - 82, size.y - 167)


func set_interaction(site: String) -> void:
	interaction_label = {"inn": "泊まる", "royal_inn":"泊まる", "royal_shop":"交換", "royal_tavern":"話す", "royal_fusion":"配合", "royal_archive":"閲覧", "fusion": "配合", "church": "祈る", "keeper": "預かり所", "elder": "話す", "weaver": "話す", "farmer": "話す"}.get(site, "")
	if site.begins_with("go:"):
		interaction_label = "進む"
	elif site.begins_with("talk:"):
		interaction_label = "話す"
	elif site.begins_with("search:"):
		interaction_label = "調べる"
	elif site.begins_with("door:"):
		interaction_label = "入る"
	elif site.begins_with("ladder:"):
		interaction_label = "登る" if site.ends_with(":up") else "降りる"
	elif site.begins_with("loot:"):
		interaction_label = "開ける" if Layout.LOOT[site.get_slice(":", 1)].get("chest", false) else "拾う"
	queue_redraw()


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
	if key == KEY_E and event.pressed and not interaction_label.is_empty():
		interact_pressed.emit()
		get_viewport().set_input_as_handled()
	elif key == KEY_SPACE and event.pressed:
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
		if id == _interaction_id:
			_interaction_id = -2
			queue_redraw()
			if not canceled and not interaction_label.is_empty() and at.distance_to(_interaction_center()) <= 39.0:
				interact_pressed.emit()
			return true
		return false
	if not Rect2(Vector2.ZERO, size).has_point(at):
		return false
	if blocks_pointer.is_valid() and blocks_pointer.call(get_global_transform_with_canvas() * at):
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
	if not interaction_label.is_empty() and at.distance_to(_interaction_center()) <= 39.0:
		_interaction_id = id
		queue_redraw()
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
	_draw_disc(center, 73, false, Color(1, 1, 1, 0.88))
	const POINTERS := [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]
	for direction in POINTERS:
		var point: Vector2 = center + direction * 38
		var selected := _direction.dot(direction) > 0.59
		_draw_disc(point, 23, selected)
		var sideways: Vector2 = direction.orthogonal()
		draw_colored_polygon(PackedVector2Array([
			point + direction * 10.0,
			point - direction * 7.0 + sideways * 9.0,
			point - direction * 7.0 - sideways * 9.0,
		]), WindowStyle.INK)
	_draw_disc(center, 9, not _direction.is_zero_approx())
	_draw_action(_sprint_center(), 29, "走る", sprint, 15)
	_draw_action(_jump_center(), 38, "ジャンプ", _jump_id != -2, 16)
	if not interaction_label.is_empty():
		_draw_action(_interaction_center(), 36, interaction_label, _interaction_id != -2, 18)


func _draw_action(at: Vector2, radius: float, text: String, active: bool, font_size: int) -> void:
	_draw_disc(at, radius + 2, active)
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, at + Vector2(-width / 2, font_size * 0.31), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, WindowStyle.INK)


func _draw_disc(at: Vector2, radius: float, active: bool, tint := Color.WHITE) -> void:
	var extent := Vector2.ONE * radius
	var texture := WindowStyle.DIAL_ACTIVE if active else WindowStyle.DIAL
	draw_texture_rect(texture, Rect2(at - extent, extent * 2.0), false, tint)
