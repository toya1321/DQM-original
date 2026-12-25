extends SubViewportContainer

const Actor := preload("res://scripts/trail/actor.gd")
const NO_DRAG := -2
const MOUSE_DRAG := -1

var background := Color("#243c3b")
var platform_color := Color("#425f73")
var _stage: Node3D
var _camera: Camera3D
var _model: Actor
var _drag := NO_DRAG
var _yaw := -0.31
var _fit := 1.64
var _zoom := 1.0


func _ready() -> void:
	stretch = true
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	gui_input.connect(_handle_drag)
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	viewport.msaa_3d = Viewport.MSAA_2X
	add_child(viewport)
	_stage = Node3D.new()
	viewport.add_child(_stage)

	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = background
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("#e2efff")
	world.environment.ambient_light_energy = 0.76
	_stage.add_child(world)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-43, -30, 0)
	light.light_color = Color("#fff2da")
	light.light_energy = 1.05
	_stage.add_child(light)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-24, 144, 0)
	rim.light_color = Color("#a8cfff")
	rim.light_energy = 0.34
	_stage.add_child(rim)

	var plinth := MeshInstance3D.new()
	var base := CylinderMesh.new()
	base.top_radius = 0.91
	base.bottom_radius = 0.97
	base.height = 0.085
	var material := StandardMaterial3D.new()
	material.albedo_color = platform_color
	base.material = material
	plinth.mesh = base
	plinth.position.y = -base.height * 0.5
	_stage.add_child(plinth)

	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	_stage.add_child(_camera)
	_camera.make_current()


func set_species(id: String, zoom := 1.0) -> void:
	clear_species()
	_yaw = -0.31
	_model = Actor.new()
	_stage.add_child(_model)
	_model.configure(id, 1.0)
	if _model.animator:
		_model.animator.animation_finished.connect(_finish_action)
	_model.rotation.y = _yaw
	var center := Vector3(0, _model.height * 0.45, 0)
	_camera.position = center + Vector3(0, 0.86, 3.5)
	_camera.look_at(center)
	_fit = maxf(1.64, maxf(_model.height * 1.85, _model.body_radius * 2.85))
	set_zoom(zoom)


func clear_species() -> void:
	_drag = NO_DRAG
	if is_instance_valid(_model):
		_stage.remove_child(_model)
		_model.queue_free()
		_model = null


func set_zoom(zoom: float) -> void:
	_zoom = zoom
	var limit := 0.86 if is_instance_valid(_model) and _model.action != "idle" else _zoom
	_camera.size = _fit / maxf(minf(_zoom, limit), 0.1)


func play_action() -> void:
	if not is_instance_valid(_model) or _model.action != "idle" or not _model.animator:
		return
	# The arena attacks and jumps can move the rig out of the showcase framing.
	var action := "showcase" if _model._clips.has("showcase") else "attack"
	if _model._clips.has(action):
		_model.play(action)
		set_zoom(_zoom)


func _finish_action(_clip: StringName) -> void:
	_model.play("idle")
	set_zoom(_zoom)


func _handle_drag(event: InputEvent) -> void:
	if not is_instance_valid(_model) or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch:
		if event.pressed and _drag == NO_DRAG:
			_drag = event.index
		elif not event.pressed and _drag == event.index:
			_drag = NO_DRAG
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_drag = MOUSE_DRAG if event.pressed else NO_DRAG
	elif event is InputEventScreenDrag and event.index == _drag:
		_rotate_model(event.relative.x)
	elif event is InputEventMouseMotion and _drag == MOUSE_DRAG:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_rotate_model(event.relative.x)
		else:
			_drag = NO_DRAG


func _rotate_model(horizontal: float) -> void:
	_yaw = wrapf(_yaw + horizontal * 0.012, -PI, PI)
	_model.rotation.y = _yaw


