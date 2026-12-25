extends ScrollContainer

const DRAG_THRESHOLD := 9.0
const WHEEL_STEP := 60.0
const MOUSE_POINTER := -1
const NO_POINTER := -2

var _pointer := NO_POINTER
var _down := Vector2.ZERO
var _scroll_start := 0
var _dragging := false
var _pressed_button: BaseButton


func _ready() -> void:
	horizontal_scroll_mode = SCROLL_MODE_DISABLED
	follow_focus = true
	visibility_changed.connect(_clear_pointer)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventMouse:
		_mouse_input(event)
	elif event is InputEventScreenTouch:
		if _pointer != NO_POINTER and _pointer != event.index:
			return
		if event.pressed:
			_begin(event.index, event.position)
		elif _pointer == event.index:
			_end(event.position, event.canceled)
	elif event is InputEventScreenDrag and _pointer == event.index:
		_move(event.position)


func _mouse_input(event: InputEventMouse) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		# Native touch captures the gesture from the start, including over buttons.
		if _pointer >= 0 or _inside(self, event.position):
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_begin(MOUSE_POINTER, event.position)
			elif _pointer == MOUSE_POINTER:
				_end(event.position, event.canceled)
		elif event.pressed and _inside(self, event.position):
			var direction := 0.0
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				direction = -1.0
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				direction = 1.0
			if direction != 0.0:
				scroll_vertical += roundi(WHEEL_STEP * direction * maxf(1.0, event.factor))
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _pointer == MOUSE_POINTER:
		_move(event.position)


func _begin(pointer: int, at: Vector2) -> void:
	if _pointer != NO_POINTER or not _inside(self, at):
		return
	# Leave the physical scrollbar available to native GUI input.
	var bar := get_v_scroll_bar()
	if pointer == MOUSE_POINTER and bar.is_visible_in_tree() and _inside(bar, at):
		return
	_pointer = pointer
	_down = get_global_transform_with_canvas().affine_inverse() * at
	_scroll_start = scroll_vertical
	_pressed_button = _button_at(self, at)
	get_viewport().set_input_as_handled()


func _move(at: Vector2) -> void:
	var here := get_global_transform_with_canvas().affine_inverse() * at
	var delta := here - _down
	if not _dragging and delta.length() >= DRAG_THRESHOLD:
		_dragging = true
		_pressed_button = null
	if _dragging:
		scroll_vertical = _scroll_start - roundi(delta.y)
	get_viewport().set_input_as_handled()


func _end(at: Vector2, canceled: bool) -> void:
	var choice := _pressed_button
	var click := not canceled and not _dragging and is_instance_valid(choice)
	_clear_pointer()
	get_viewport().set_input_as_handled()
	if click and not choice.disabled and choice.is_visible_in_tree() and _inside(self, at) and _inside(choice, at):
		if choice.focus_mode != FOCUS_NONE:
			choice.grab_focus()
		choice.pressed.emit()


func _clear_pointer() -> void:
	_pointer = NO_POINTER
	_dragging = false
	_pressed_button = null


func _button_at(parent: Control, at: Vector2) -> BaseButton:
	for index in range(parent.get_child_count() - 1, -1, -1):
		var child := parent.get_child(index) as Control
		if child == null or not child.is_visible_in_tree() or not _inside(child, at):
			continue
		if child is BaseButton:
			return child if not child.disabled else null
		var nested := _button_at(child, at)
		if nested != null:
			return nested
	return null


func _inside(control: Control, at: Vector2) -> bool:
	return Rect2(Vector2.ZERO, control.size).has_point(control.get_global_transform_with_canvas().affine_inverse() * at)
