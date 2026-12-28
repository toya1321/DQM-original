extends Node3D
## The fire sits inside an open masonry chamber, so the flames and logs have depth.

const FIRE = preload("res://scripts/trail/hearth_fire.gdshader")
const WOOD = preload("res://assets/town/wood.webp")

var _lamp: OmniLight3D
var _time := 0.0
var _power := 1.0


func set_daylight(daylight: float) -> void:
	_power = lerpf(1.25, 0.55, daylight)


func build(stone: Material, trim: Material) -> void:
	var soot := _finish(Color("#2b201e"), 1.0)
	var bark := _finish(Color("#663e2c"), 0.96)
	bark.albedo_texture = WOOD
	var ends := _finish(Color("#6f4a2f"), 0.91)
	var iron := _finish(Color("#453633"), 0.66)
	var ember := _finish(Color("#602213"), 0.93)
	ember.emission_enabled = true
	ember.emission = Color("#d74712")
	ember.emission_energy_multiplier = 0.46
	_box(Vector3(0, 0.05, 0.70), Vector3(3.15, 0.10, 1.38), trim)
	_box(Vector3(0, 0.61, 0.10), Vector3(2.10, 1.22, 0.18), soot)
	_box(Vector3(0, 1.57, 0.36), Vector3(2.41, 0.54, 0.77), stone)
	_box(Vector3(0, 1.81, 0.51), Vector3(3.05, 0.15, 1.07), trim)
	_box(Vector3(0, 1.98, 0.38), Vector3(2.38, 0.19, 0.78), stone)
	_box(Vector3(0, 0.18, 0.47), Vector3(1.87, 0.095, 0.72), soot)
	for side in [-1.0, 1.0]:
		_box(Vector3(side * 1.06, 0.69, 0.42), Vector3(0.49, 1.34, 0.84), stone)
		_box(Vector3(side * 1.14, 0.17, 0.53), Vector3(0.57, 0.13, 0.93), trim)
		_box(Vector3(side * 1.12, 0.945, 0.83), Vector3(0.29, 1.60, 0.14), trim)
		_box(Vector3(side * 0.80, 0.29, 0.46), Vector3(0.045, 0.15, 0.53), iron)
	for index in 9:
		_box(Vector3(-0.76 + index * 0.19, 0.28, 0.53), Vector3(0.035, 0.045, 0.51), iron)
	var logs := [
		[Vector3(-0.17, 0.35, 0.38), Vector3(0.66, 0.31, 0.68)],
		[Vector3(-0.72, 0.37, 0.65), Vector3(0.14, 0.38, 0.31)],
		[Vector3(-0.60, 0.36, 0.38), Vector3(0.03, 0.49, 0.53)],
		[Vector3(-0.32, 0.33, 0.72), Vector3(0.59, 0.43, 0.57)],
	]
	for log: Array in logs:
		_log(log[0], log[1], bark, ends)
	for index in 18:
		var x := cos(index * 2.4) * (0.1 + float(index % 6) * 0.106)
		var z := 0.48 + sin(index * 2.4) * 0.19
		_box(Vector3(x, 0.31, z), Vector3(0.05, 0.04, 0.067), ember if index % 3 != 0 else soot)
	for index in 5:
		var panel := QuadMesh.new()
		panel.size = Vector2(0.67 + 0.17 * cos(index * 2.2), 1.10 + 0.18 * sin(index * 2.2))
		var fire := ShaderMaterial.new()
		fire.shader = FIRE
		fire.set_shader_parameter("variation", 1.31 * index)
		var plane := MeshInstance3D.new()
		plane.name = "FlameSheet"
		plane.position = Vector3(-0.54 + index * 0.27, 0.26 + panel.size.y * 0.5, 0.46 + 0.10 * sin(index * 2.4))
		plane.rotation.y = 0.82 if index % 2 == 0 else -0.78
		plane.mesh = panel
		plane.material_override = fire
		plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(plane, true)
	_lamp = OmniLight3D.new()
	_lamp.position = Vector3(0, 0.73, 0.84)
	_lamp.light_color = Color("#ff9a52")
	_lamp.omni_range = 6.3
	_lamp.omni_attenuation = 1.35
	add_child(_lamp)
	_sparks(ember)


func _process(delta: float) -> void:
	if _lamp != null:
		_time += delta
		_lamp.light_energy = _power * (1.13 + sin(_time * 5.2) * 0.14 + sin(_time * 8.7) * 0.09 + sin(_time * 15.1) * 0.045)


func _finish(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


func _box(at: Vector3, size: Vector3, material: Material) -> void:
	var block := BoxMesh.new()
	block.size = size
	var piece := MeshInstance3D.new()
	piece.mesh = block
	piece.material_override = material
	piece.position = at
	add_child(piece)


func _log(a: Vector3, b: Vector3, bark: Material, ends: Material) -> void:
	var shape := CylinderMesh.new()
	shape.top_radius = 0.083
	shape.bottom_radius = 0.10
	shape.radial_segments = 10
	shape.height = a.distance_to(b)
	var piece := MeshInstance3D.new()
	piece.mesh = shape
	piece.material_override = bark
	piece.position = (a + b) * 0.5
	piece.quaternion = Quaternion(Vector3.UP, a.direction_to(b))
	add_child(piece)
	for at in [a, b]:
		var cap := CylinderMesh.new()
		cap.top_radius = 0.080
		cap.bottom_radius = 0.080
		cap.height = 0.009
		cap.radial_segments = 10
		var slice := MeshInstance3D.new()
		slice.mesh = cap
		slice.material_override = ends
		slice.position = at
		slice.quaternion = piece.quaternion
		add_child(slice)


func _sparks(material: Material) -> void:
	var ash := CPUParticles3D.new()
	ash.position = Vector3(0, 0.50, 0.48)
	ash.amount = 18
	ash.lifetime = 0.76
	ash.preprocess = 0.76
	ash.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	ash.emission_box_extents = Vector3(0.65, 0.07, 0.20)
	ash.direction = Vector3.UP
	ash.spread = 16.0
	ash.gravity = Vector3(0.13, -0.19, 0.03)
	ash.initial_velocity_min = 0.28
	ash.initial_velocity_max = 0.82
	var size_over_life := Curve.new()
	size_over_life.add_point(Vector2(0.0, 0.75))
	size_over_life.add_point(Vector2(0.2, 0.95))
	size_over_life.add_point(Vector2(1.0, 0.0))
	ash.scale_amount_curve = size_over_life
	var speck := SphereMesh.new()
	speck.radius = 0.014
	speck.height = 0.028
	speck.radial_segments = 4
	speck.rings = 2
	ash.mesh = speck
	ash.material_override = material
	ash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ash)
