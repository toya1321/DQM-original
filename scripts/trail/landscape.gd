extends Node3D

const OAK := preload("res://assets/3d/oak.glb")
const PINE := preload("res://assets/3d/pine.glb")
const ROCK := preload("res://assets/3d/rock.glb")
const BORDER := Rect2(-21.0, -30.0, 42.0, 52.0)
const POND := Vector2(11.5, -8.0)
const GATE := Vector2(0.0, 18.5)
const RUINS := Vector2(0.0, -24.0)

var obstacles: Array[Rect2] = []
var _camera_bounds: Array[AABB] = []
var camera: Camera3D
var rng := RandomNumberGenerator.new()


func build(is_arena := false) -> void:
	rng.seed = 7294
	_set_lighting()
	_make_ground()
	_make_pond()
	_make_hills()
	_build_gate(RUINS, true)
	_build_gate(GATE, false)
	_populate(is_arena)
	_make_foliage(is_arena)
	camera = Camera3D.new()
	camera.fov = 50.0
	camera.near = 0.12
	camera.far = 155.0
	add_child(camera)
	camera.current = true


func _set_lighting() -> void:
	var ambient := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("#72a6ca")
	sky_material.sky_horizon_color = Color("#e1e5ba")
	sky_material.ground_horizon_color = Color("#b8c3a3")
	sky_material.ground_bottom_color = Color("#537671")
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#b7d3ca")
	environment.ambient_light_energy = 0.53
	environment.fog_enabled = true
	environment.fog_light_color = Color("#bfcfae")
	environment.fog_density = 0.009
	environment.fog_sky_affect = 0.38
	ambient.environment = environment
	add_child(ambient)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-51, -34, 0)
	sun.light_color = Color("#ffe5ad")
	sun.light_energy = 0.89
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 50
	add_child(sun)


func floor_height(at: Vector2) -> float:
	var ripple := sin(at.x * 0.19) * 0.46 + sin(at.y * 0.21) * 0.52
	var slope := 0.40 + smoothstep(1.0, 21.0, -at.y) * 1.15
	var ridge := smoothstep(3.0, 18.0, -at.x) * 1.45
	var basin := 1.55 * (1.0 - smoothstep(0.47, 1.30, _pond_radius(at)))
	return ripple + slope + ridge - basin


func _pond_radius(at: Vector2) -> float:
	return ((at - POND) / Vector2(6.2, 7.8)).length()


func locate(at: Vector2) -> Vector3:
	return Vector3(at.x, floor_height(at), at.y)


func can_walk(at: Vector2, margin := 0.25) -> bool:
	if not BORDER.grow(-margin).has_point(at) or _pond_radius(at) < 1.06:
		return false
	for footprint in obstacles:
		if footprint.grow(margin).has_point(at):
			return false
	return true


func move_step(at: Vector2, motion: Vector2, margin := 0.25) -> Vector2:
	var next := at + motion
	if can_walk(next, margin):
		return next
	var horizontal := at + Vector2(motion.x, 0)
	if can_walk(horizontal, margin):
		return horizontal
	var vertical := at + Vector2(0, motion.y)
	return vertical if can_walk(vertical, margin) else at


func sees(from: Vector2, to: Vector2, margin := 0.06) -> bool:
	var samples := maxi(2, ceili(from.distance_to(to) / 0.65))
	for step in range(1, samples):
		if not can_walk(from.lerp(to, float(step) / samples), margin):
			return false
	return true


func clear_camera_distance(focus: Vector3, eye: Vector3) -> float:
	var span := focus.distance_to(eye)
	var clear := span
	for box in _camera_bounds:
		var intersection: Variant = box.intersects_segment(focus, eye)
		if intersection is Vector3:
			clear = minf(clear, maxf(0.0, focus.distance_to(intersection) - 0.21))
	var steps := maxi(1, ceili(clear / 0.45))
	var direction := focus.direction_to(eye)
	for index in range(1, steps + 1):
		var distance := clear * float(index) / steps
		var sample := focus + direction * distance
		if sample.y < floor_height(Vector2(sample.x, sample.z)) + 0.25:
			return maxf(0.0, distance - 0.45)
	return clear


func _path_center(z: float) -> float:
	return sin(z * 0.15) * 2.15


func _earth_tint(at: Vector2) -> Color:
	var path_distance := absf(at.x - _path_center(at.y))
	var grass := Color("#82a65f").lerp(Color("#497f58"), (1.0 + sin(at.x * 0.39 + at.y * 0.22)) * 0.35)
	var dirt := Color("#b89c6e")
	if _pond_radius(at) < 1.24:
		return dirt.lerp(grass, smoothstep(1.02, 1.24, _pond_radius(at)))
	var roughness := sin(at.x * 2.75 + at.y * 1.6) * 0.10
	return dirt.lerp(grass, smoothstep(1.12, 2.75, path_distance + roughness)).darkened(rng.randf_range(0, 0.09))


func _make_ground() -> void:
	const REACH := 42
	var terrain := SurfaceTool.new()
	terrain.begin(Mesh.PRIMITIVE_TRIANGLES)
	terrain.set_smooth_group(0)
	for z in range(-REACH, REACH):
		for x in range(-REACH, REACH):
			var vertex := Vector2(x, z)
			var cell := [vertex, vertex + Vector2.RIGHT, vertex + Vector2.ONE, vertex + Vector2.DOWN]
			for index in [0, 1, 2, 0, 2, 3]:
				var point: Vector2 = cell[index]
				terrain.set_color(_earth_tint(point))
				var normal := Vector3(floor_height(point - Vector2(0.1, 0)) - floor_height(point + Vector2(0.1, 0)), 0.2, floor_height(point - Vector2(0, 0.1)) - floor_height(point + Vector2(0, 0.1)))
				terrain.set_normal(normal.normalized())
				terrain.add_vertex(locate(point))
	var surface := MeshInstance3D.new()
	surface.mesh = terrain.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.88
	surface.material_override = mat
	add_child(surface)


func _make_pond() -> void:
	var surface := CylinderMesh.new()
	surface.top_radius = 1
	surface.bottom_radius = 1
	surface.height = 0.02
	surface.radial_segments = 48
	var water := MeshInstance3D.new()
	water.mesh = surface
	water.position = Vector3(POND.x, 0.37, POND.y)
	water.scale = Vector3(6.15, 1, 7.6)
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode cull_disabled;
void fragment() {
	float a = sin(UV.x * 75.0 + TIME * 1.25 + sin(UV.y * 13.0) * 2.0);
	float b = sin(UV.y * 58.0 + TIME * 1.02);
	float ripples = smoothstep(0.82, 1.0, a * b);
	ALBEDO = mix(vec3(0.11, 0.37, 0.41), vec3(0.44, 0.69, 0.64), ripples * 0.54);
	ROUGHNESS = 0.22;
}"""
	var material := ShaderMaterial.new()
	material.shader = shader
	water.material_override = material
	add_child(water)


func _make_hills() -> void:
	var shape := SphereMesh.new()
	shape.radial_segments = 16
	shape.rings = 7
	shape.radius = 1
	shape.height = 2
	for index in 12:
		var hill := MeshInstance3D.new()
		hill.mesh = shape
		hill.position = Vector3(index * 10.0 - 53.0, -3.1, -39.0 - (index % 3) * 7.4)
		hill.scale = Vector3(15.0, 6.8 + (index % 4) * 1.65, 10.5)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("#557a69").lerp(Color("#719885"), float(index % 5) * 0.12)
		mat.roughness = 0.95
		hill.material_override = mat
		hill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(hill)


func _build_gate(center: Vector2, old: bool) -> void:
	var rock := Color("#87928b") if old else Color("#b1a78c")
	for x in [-2.05, 2.05]:
		var foot := center + Vector2(x, 0)
		obstacles.append(Rect2(foot - Vector2(0.54, 0.45), Vector2(1.08, 0.9)))
		for course in 4:
			var height := 0.58 + course * 0.79
			_block(locate(foot) + Vector3(0, height, 0), Vector3(0.98 - (course % 2) * 0.1, 0.75, 0.94), rock.lightened(course * 0.035))
		_block(locate(foot) + Vector3(0, 3.24, 0), Vector3(1.25, 0.32, 1.12), rock.darkened(0.12))
		_block(locate(foot) + Vector3(0, 1.42, 0.52), Vector3(0.22, 0.55, 0.14), Color("#d6a764"))
	for section in 7:
		var angle := float(section) / 6 * PI
		var position_on_arch := Vector3(cos(angle) * 2.02, 3.12 + sin(angle) * 1.51, 0)
		var stone := _block(locate(center) + position_on_arch, Vector3(0.88, 0.70, 0.90), rock.lightened(0.1))
		stone.rotation.z = angle - PI / 2
	for x in [-1.0, 0.0, 1.0]:
		var point := center + Vector2(x, 0.1)
		_block(locate(point) + Vector3(0, 0.015, 0), Vector3(0.93, 0.12, 1.6), rock.darkened(0.12))


func _block(at: Vector3, dimensions: Vector3, color: Color) -> MeshInstance3D:
	var object := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = dimensions
	object.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.77
	object.material_override = mat
	object.position = at
	add_child(object)
	if dimensions.y > 0.30:
		_camera_bounds.append(AABB(at - dimensions * 0.5, dimensions).grow(0.18))
	return object


func _populate(is_arena: bool) -> void:
	var prop_count := 65 if is_arena else 123
	for index in prop_count:
		var at := Vector2(rng.randf_range(-28, 28), rng.randf_range(-37, 25))
		var corridor := absf(at.x - _path_center(at.y))
		if corridor < 4.1 or _pond_radius(at) < 1.12 or (is_arena and at.distance_to(Vector2(0, -2)) < 8):
			continue
		if at.distance_to(GATE) < 4.5 or at.distance_to(RUINS) < 5:
			continue
		var reference: PackedScene = [PINE, OAK, ROCK][index % 3]
		var prop := reference.instantiate() as Node3D
		var factor := rng.randf_range(1.15, 2.45)
		add_child(prop)
		prop.position = locate(at)
		prop.rotation.y = rng.randf_range(0, TAU)
		prop.scale = Vector3.ONE * factor
		for mesh in prop.find_children("*", "MeshInstance3D", true, false):
			if not is_arena:
				_camera_bounds.append((mesh.global_transform * mesh.get_aabb()).grow(0.14))
			for surface in mesh.mesh.get_surface_count():
				var base := mesh.mesh.surface_get_material(surface) as StandardMaterial3D
				if not base:
					continue
				var colors := base.duplicate() as StandardMaterial3D
				if base.resource_name.begins_with("leaf") or base.resource_name == "grass":
					colors.albedo_color = Color("#588451").lightened(rng.randf_range(0.0, 0.17))
				else:
					colors.albedo_color = Color("#857b5f").darkened(rng.randf_range(0.0, 0.18))
				mesh.set_surface_override_material(surface, colors)
		if BORDER.has_point(at):
			var radius := factor * (0.42 if reference == ROCK else 0.22)
			obstacles.append(Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2))


func _make_foliage(is_arena: bool) -> void:
	var model := SurfaceTool.new()
	model.begin(Mesh.PRIMITIVE_TRIANGLES)
	for points in [[Vector3(-0.12, 0, 0), Vector3(0.12, 0, 0), Vector3(-0.06, 0.33, 0.02)], [Vector3(0.0, 0, -0.14), Vector3(0.01, 0, 0.15), Vector3(0.1, 0.44, 0.04)]]:
		for point in points:
			model.add_vertex(point)
	model.generate_normals()
	var grass := MultiMesh.new()
	grass.transform_format = MultiMesh.TRANSFORM_3D
	grass.use_colors = true
	grass.mesh = model.commit()
	var transforms: Array[Transform3D] = []
	for index in (480 if is_arena else 1320):
		var at := Vector2(rng.randf_range(-23, 23), rng.randf_range(-31, 20))
		if absf(at.x - _path_center(at.y)) > 2.3 and _pond_radius(at) > 1.12:
			transforms.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3.ONE * rng.randf_range(0.55, 1.35)), locate(at)))
	grass.instance_count = transforms.size()
	for index in transforms.size():
		grass.set_instance_transform(index, transforms[index])
		grass.set_instance_color(index, Color("#638c51").lerp(Color("#adba73"), rng.randf()))
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = grass
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 1.0
	batch.material_override = mat
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)
