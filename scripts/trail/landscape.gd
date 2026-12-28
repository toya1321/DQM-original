extends Node3D

const Layout := preload("res://scripts/trail/field_layout.gd")
const Scenery := preload("res://scripts/trail/field_scenery.gd")
const FIELD_SKY := preload("res://scripts/trail/field_sky.gdshader")
const FIELD_WATER := preload("res://scripts/trail/river.gdshader")

const OAK := preload("res://assets/3d/oak.glb")
const PINE := preload("res://assets/3d/pine.glb")
const ROCK := preload("res://assets/3d/rock.glb")
const BORDER := Rect2(-21.0, -30.0, 42.0, 52.0)
const POND := Vector2(11.5, -8.0)
const VILLAGE_APPROACH := Vector2(0.0, 19.1)
const SHORE_START := Vector2(16.7, -16.1)
const FUSION_SITE := Vector2(3.9, 14.9)
const RUINS := Vector2(0.0, -24.0)

var field: Scenery
var _field_mode := false
var _obstacle_cells: Dictionary = {}
var obstacles: Array[Rect2] = []
var _camera_bounds: Array[AABB] = []
var _terrain_vertices: Dictionary[Vector2i, float] = {}
var _bridge_profiles: Dictionary = {}
var _oriented_solids: Array[Dictionary] = []
var _oriented_cells: Dictionary = {}
var camera: Camera3D
var _sky_environment: Environment
var _sun: DirectionalLight3D
var _sky_material: ShaderMaterial
var _pond_water: ShaderMaterial
var _lake_water: ShaderMaterial
var _light_hour := 8.0
var _encounter_shade := 0.0
var rng := RandomNumberGenerator.new()


func build(is_arena := false, fusion_enabled := true) -> void:
	rng.seed = 7294
	_field_mode = not is_arena
	_set_lighting()
	if is_arena:
		_make_ground()
		_make_hills()
	_make_pond()
	if _field_mode:
		field = Scenery.new()
		add_child(field)
	_build_gate(RUINS)
	if not is_arena:
		_build_wilderness_sites(fusion_enabled)
	_populate(is_arena)
	_make_foliage(is_arena)
	if _field_mode:
		for footprint in obstacles:
			_index_footprint(footprint)
		field.build(self)
	camera = Camera3D.new()
	camera.fov = 50.0
	camera.near = 0.12
	camera.far = 360.0 if _field_mode else 155.0
	add_child(camera)
	if _field_mode:
		# Scenery and collision bounds were built in map coordinates.
		camera.top_level = true
		scale = Layout.WORLD_SCALE
		set_field_hour(_light_hour)
	camera.current = true


func _set_lighting(use_world_environment := true) -> void:
	var environment := Environment.new()
	_sky_environment = environment
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("#5792c4") if _field_mode else Color("#72a6ca")
	sky_material.sky_horizon_color = Color("#cbdcd7") if _field_mode else Color("#e1e5ba")
	sky_material.ground_horizon_color = Color("#b8c3a3")
	sky_material.ground_bottom_color = Color("#537671")
	if _field_mode:
		_sky_material = ShaderMaterial.new()
		_sky_material.shader = FIELD_SKY
		sky.sky_material = _sky_material
		sky.radiance_size = Sky.RADIANCE_SIZE_32
		sky.process_mode = Sky.PROCESS_MODE_REALTIME
	else:
		sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#e0dcc8")
	environment.ambient_light_energy = 0.53
	environment.fog_enabled = true
	environment.fog_light_color = Color("#9cbcb9") if _field_mode else Color("#bfcfae")
	environment.fog_density = 0.0021 if _field_mode else 0.009
	environment.fog_sky_affect = 0.12 if _field_mode else 0.38
	if use_world_environment:
		var ambient := WorldEnvironment.new()
		ambient.environment = environment
		add_child(ambient)
	var sun := DirectionalLight3D.new()
	_sun = sun
	sun.rotation_degrees = Vector3(-51, -34, 0)
	sun.light_color = Color("#ffe5ad")
	sun.light_energy = 0.89
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90 if _field_mode else 50
	if _field_mode:
		sun.directional_shadow_split_1 = 0.10
		sun.directional_shadow_split_2 = 0.24
		sun.directional_shadow_split_3 = 0.49
		sun.shadow_normal_bias = 0.95
		sun.top_level = true
	add_child(sun)


func set_scout_lighting(weight: float) -> void:
	if _field_mode:
		_encounter_shade = weight
		set_field_hour(_light_hour)
		return
	_sun.light_energy = lerpf(0.89, 0.15, weight)
	_sky_environment.ambient_light_energy = lerpf(0.53, 0.24, weight)
	_sky_environment.ambient_light_color = Color("#e0dcc8").lerp(Color("#658ac2"), weight)
	_sky_environment.background_energy_multiplier = lerpf(1.0, 0.35, weight)
	_sky_environment.fog_light_color = (Color("#9cbcb9") if _field_mode else Color("#bfcfae")).lerp(Color("#35506a"), weight)


func set_field_hour(hour: float) -> void:
	_light_hour = hour
	if not _sky_material:
		return
	var phase := (hour - 6.0) * TAU / 24.0
	var sun_vector := Vector3(-cos(phase) * 0.90, sin(phase) * 0.91, 0.39).normalized()
	var day := smoothstep(-0.19, 0.33, sun_vector.y)
	var warm := (1.0 - smoothstep(0.045, 0.42, absf(sun_vector.y))) * smoothstep(-0.26, 0.02, sun_vector.y)
	var height := maxf(sun_vector.y, 0.08)
	var light_direction := Vector3(sun_vector.x, height, sun_vector.z).normalized() if sun_vector.y > -0.10 else -sun_vector
	var shade := _encounter_shade
	_sun.look_at_from_position(Vector3.ZERO, -light_direction, Vector3.UP)
	_sun.light_color = Color("#9bb5e7").lerp(Color("#fff4e3").lerp(Color("#ffac72"), warm * 0.78), day)
	_sun.light_energy = lerpf(0.15, 0.76, day) * lerpf(1.0, 0.25, shade)
	_sky_environment.ambient_light_energy = lerpf(0.30, 0.39, day) * lerpf(1.0, 0.63, shade)
	var ambient := Color("#8298c9").lerp(Color("#becde5"), day).lerp(Color("#d6a797"), warm * 0.46)
	_sky_environment.ambient_light_color = ambient
	var air := Color("#3c4b69").lerp(Color("#87abc8"), day).lerp(Color("#bf9e91"), warm * 0.41)
	_sky_environment.fog_density = lerpf(0.0032, 0.0021, day)
	_sky_environment.fog_light_color = air.lerp(Color("#354d6b"), shade * 0.72)
	_sky_material.set_shader_parameter("sun_direction", sun_vector)
	_sky_material.set_shader_parameter("daylight", day)
	_sky_material.set_shader_parameter("twilight", warm)
	_sky_material.set_shader_parameter("encounter_shade", shade)
	for water: ShaderMaterial in [_pond_water, _lake_water]:
		if water:
			water.set_shader_parameter("daylight", day * lerpf(1.0, 0.33, shade))
			water.set_shader_parameter("sky_warmth", warm)
			water.set_shader_parameter("sky_sun", light_direction)
	if field:
		field.set_water_light(day * lerpf(1.0, 0.33, shade), warm, light_direction)


func floor_height(at: Vector2) -> float:
	if not _field_mode:
		return natural_height(at)
	var step := Layout.City.terrace_step(at)
	if step >= 0:
		return grandia_tread_height(step)
	for x: float in Layout.BRIDGES:
		if Layout.bridge_rect(x).has_point(at):
			return maxf(ground_surface(at), bridge_floor(x, at.y))
	return ground_surface(at)


func grandia_tread_height(index: int) -> float:
	var z := Layout.City.TERRACE_FOOT - Layout.City.TERRACE_TREAD * (index + 1)
	# This hill is planar across the stair. Put the tread over the high edge.
	return ground_surface(Vector2(Layout.City.TERRACE_X, z)) + 0.045


func ground_surface(at: Vector2) -> float:
	var origin := Vector2i(at.floor())
	var uv := at - Vector2(origin)
	var corner := terrain_vertex(origin)
	var diagonal := terrain_vertex(origin + Vector2i.ONE)
	# The ground tiles use this same diagonal, so feet contact the visible mesh.
	if uv.x < uv.y:
		var south := terrain_vertex(origin + Vector2i.DOWN)
		return corner + (south - corner) * uv.y + (diagonal - south) * uv.x
	var east := terrain_vertex(origin + Vector2i.RIGHT)
	return corner + (east - corner) * uv.x + (diagonal - east) * uv.y


func terrain_vertex(at: Vector2i) -> float:
	if not _terrain_vertices.has(at):
		_terrain_vertices[at] = natural_height(Vector2(at))
	return _terrain_vertices[at]


func bridge_floor(x: float, z: float) -> float:
	if not _bridge_profiles.has(x):
		var samples := PackedFloat32Array()
		var center := Layout.river_axis(x)
		var north := ground_surface(Vector2(x, center - Layout.BRIDGE_HALF_SPAN))
		var south := ground_surface(Vector2(x, center + Layout.BRIDGE_HALF_SPAN))
		var crown := maxf(maxf(north, south) + 0.24, Layout.RIVER_LEVEL + (1.48 if x < 0 else 1.21))
		for step in Layout.BRIDGE_COURSES + 1:
			var offset := float(step) * 2.0 / Layout.BRIDGE_COURSES - 1.0
			var bank := north if offset < 0.0 else south
			samples.append(lerpf(crown, bank, smoothstep(0.14, 1.0, absf(offset))))
		_bridge_profiles[x] = samples
	var heights: PackedFloat32Array = _bridge_profiles[x]
	var u := clampf((z - Layout.river_axis(x) + Layout.BRIDGE_HALF_SPAN) / (Layout.BRIDGE_HALF_SPAN * 2.0), 0, 1)
	var course := u * Layout.BRIDGE_COURSES
	var lower := mini(floori(course), Layout.BRIDGE_COURSES - 1)
	return lerpf(heights[lower], heights[lower + 1], course - lower)


func natural_height(at: Vector2) -> float:
	var base := _hill_height(at)
	if not _field_mode:
		return base
	var extent := Layout.BOUNDS
	var edges := minf(minf(at.x - extent.position.x, extent.end.x - at.x), minf(at.y - extent.position.y, extent.end.y - at.y))
	var distance := absf(at.y - Layout.river_axis(at.x))
	var sides := (1.0 - smoothstep(-7.0, 6.0, edges)) * smoothstep(4.5, 11.5, distance)
	var coast := Layout.coast_weight(at) * smoothstep(150.0, 163.0, at.x)
	var rim := (1.0 - coast) * sides * (7.0 + 2.0 * sin(at.x * 0.27 + at.y * 0.19) + 2.1 * cos(at.y * 0.22))
	return Layout.village_grade(at, Layout.natural_height(at, base) + rim)


func _hill_height(at: Vector2) -> float:
	var ripple := sin(at.x * 0.19) * 0.46 + sin(at.y * 0.21) * 0.52
	var slope := 0.40 + smoothstep(1.0, 21.0, -at.y) * 1.15
	var ridge := smoothstep(3.0, 18.0, -at.x) * 1.45
	var basin := 1.55 * (1.0 - smoothstep(0.47, 1.30, _pond_radius(at)))
	return ripple + slope + ridge - basin


func _pond_radius(at: Vector2) -> float:
	return ((at - POND) / Vector2(6.2, 7.8)).length()


func locate(at: Vector2) -> Vector3:
	return Vector3(at.x, floor_height(at), at.y)


func field_position(at: Vector2) -> Vector3:
	return to_global(locate(at))


func can_walk(at: Vector2, margin := 0.25, feet := -INF) -> bool:
	var bounds := Layout.BOUNDS if _field_mode else BORDER
	if not bounds.grow(-margin).has_point(at) or _pond_radius(at) < 1.06:
		return false
	var footprints: Array = obstacles
	var solids: Array = _oriented_solids
	if _field_mode:
		if Layout.barrier(at, margin) or (Layout.VILLAGE_BOUNDS.has_point(at) and Layout.Town.brook_blocked(Layout.Town.from_field(at), margin)):
			return false
		var cell := Vector2i((at / 6.0).floor())
		footprints = _obstacle_cells.get(cell, [])
		solids = _oriented_cells.get(cell, [])
	for footprint: Rect2 in footprints:
		if footprint.grow(margin).has_point(at):
			return false
	for wall: Dictionary in solids:
		var top: float = wall["jump_top"]
		if _inside_solid(wall, at, margin) and (is_inf(top) or feet + 0.018 < _solid_top(top)):
			return false
	return true


func _inside_solid(wall: Dictionary, at: Vector2, margin: float) -> bool:
	if not (wall["bounds"] as Rect2).grow(margin * sqrt(2.0)).has_point(at):
		return false
	var local: Vector2 = (at - (wall["center"] as Vector2)).rotated(wall["yaw"])
	var extent: Vector2 = wall["half"] + Vector2.ONE * margin
	return absf(local.x) < extent.x and absf(local.y) < extent.y


func _solid_top(local_height: float) -> float:
	return to_global(Vector3.UP * local_height).y


func support_height(at: Vector2, feet: float, margin: float) -> float:
	var ground := field_position(at).y
	var cell := Vector2i((at / 6.0).floor())
	for wall: Dictionary in _oriented_cells.get(cell, []):
		var top: float = wall["jump_top"]
		if is_inf(top) or not _inside_solid(wall, at, margin):
			continue
		var height := _solid_top(top)
		if feet + 0.018 >= height:
			ground = maxf(ground, height)
	return ground


func add_footprint(footprint: Rect2) -> void:
	obstacles.append(footprint)
	_index_footprint(footprint)


func _index_footprint(footprint: Rect2) -> void:
	_index_collision(_obstacle_cells, footprint, footprint)


func _index_collision(cells: Dictionary, area: Rect2, shape: Variant) -> void:
	var padding := area.grow(1.1)
	var first := Vector2i((padding.position / 6.0).floor())
	var last := Vector2i((padding.end / 6.0).floor())
	for z in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			var cell := Vector2i(x, z)
			if not cells.has(cell):
				cells[cell] = []
			cells[cell].append(shape)


func add_solid_box(at: Vector3, size: Vector3, yaw: float = 0.0, jumpable := false) -> void:
	var center := Vector2(at.x, at.z)
	var half := Vector2(size.x, size.z) * 0.5
	var width := Vector2(absf(cos(yaw)), absf(sin(yaw)))
	var outer := Vector2(half.dot(width), half.dot(Vector2(width.y, width.x)))
	var bounds := Rect2(center - outer, outer * 2.0)
	var top := at.y + size.y * 0.5 if jumpable else INF
	var solid := {"center": center, "half": half, "yaw": yaw, "bounds": bounds, "jump_top": top}
	_oriented_solids.append(solid)
	_index_collision(_oriented_cells, bounds, solid)


func add_camera_box(box: AABB) -> void:
	_camera_bounds.append(box)


func _protected_site(at: Vector2) -> bool:
	if Layout.VILLAGE_BOUNDS.grow(0.5).has_point(at) or Layout.ABBEY_BOUNDS.has_point(at) or Layout.City.inside(at):
		return true
	if at.distance_squared_to(Layout.MEADOW_COVE) < 27.0:
		return true
	if at.x > Layout.FALL_X and ((at - Layout.spring_center()) / Layout.SPRING_RADII).length_squared() < 1.72:
		return true
	for item: Dictionary in Layout.LOOT.values():
		if at.distance_squared_to(item["at"]) < 4.8:
			return true
	for site: Dictionary in Layout.LADDER_SITES:
		if at.distance_squared_to(site["foot"]) < 10.0 or at.distance_squared_to(site["top"]) < 9.0:
			return true
	return false


func can_decorate(at: Vector2, path_gap: float) -> bool:
	return can_walk(at, 0.7) and Layout.path_distance(at) > path_gap and not _protected_site(at)


func move_step(at: Vector2, motion: Vector2, margin := 0.25, feet := -INF) -> Vector2:
	if motion.is_zero_approx():
		return at
	# Sweep along every step so moving diagonally or at a low frame rate
	# cannot cross a narrow rail or land on the far side of a ledge.
	var steps := maxi(1, ceili(motion.length() / 0.17))
	var stride := motion / steps
	for index in steps:
		var desired := at + stride
		if _walk_step(at, desired, margin, feet):
			at = desired
			continue
		var horizontal := at + Vector2(stride.x, 0)
		var vertical := at + Vector2(0, stride.y)
		if _walk_step(at, horizontal, margin, feet) and horizontal != at:
			at = horizontal
		elif _walk_step(at, vertical, margin, feet):
			at = vertical
	return at


func _walk_step(from: Vector2, to: Vector2, margin: float, feet: float) -> bool:
	return can_walk(to, margin, feet) and absf(floor_height(to) - floor_height(from)) <= 0.30


func sees(from: Vector2, to: Vector2, margin := 0.06) -> bool:
	var samples := maxi(2, ceili(from.distance_to(to) / 0.20))
	for step in range(1, samples + 1):
		if not can_walk(from.lerp(to, float(step) / samples), margin):
			return false
	return true


func nearby_walkable(at: Vector2, fallback: Vector2, margin: float) -> Vector2:
	if not at.is_finite():
		return fallback
	if can_walk(at, margin):
		return at
	if _field_mode and at.x <= Layout.FALL_X + 1.0:
		var axis := Layout.river_axis(at.x)
		if absf(at.y - axis) < Layout.river_bank_top(at.x) + margin:
			# Saves made on the old river slope can return to the same bank.
			var side := -1.0 if at.y < axis else 1.0
			for expansion in [0.22, 0.85, 1.53, 2.34, 3.2]:
				for offset in [0.0, -0.65, 0.65, -1.4, 1.4]:
					var x: float = at.x + offset
					var bank := Vector2(x, Layout.river_axis(x) + side * (Layout.river_bank_top(x) + margin + float(expansion)))
					if can_walk(bank, margin):
						return bank
	var height := floor_height(at)
	for ring in range(1, 12):
		for step in 16:
			var point := at + Vector2.from_angle(step * TAU / 16.0) * (ring * 0.24)
			if can_walk(point, margin) and absf(floor_height(point) - height) < 1.6:
				return point
	return fallback


func clear_camera_distance(focus: Vector3, eye: Vector3) -> float:
	var local_focus := to_local(focus)
	var local_eye := to_local(eye)
	var clear := focus.distance_to(eye)
	for box in _camera_bounds:
		var intersection: Variant = box.intersects_segment(local_focus, local_eye)
		if intersection is Vector3:
			clear = minf(clear, maxf(0.0, focus.distance_to(to_global(intersection)) - 0.21))
	var steps := maxi(1, ceili(clear / 0.45))
	var direction := focus.direction_to(eye)
	for index in range(1, steps + 1):
		var distance := clear * float(index) / steps
		var sample := focus + direction * distance
		if sample.y < field_position(Layout.map_point(sample)).y + 0.25:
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
	if _field_mode:
		_make_field_pond()
		return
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


func _make_field_pond() -> void:
	_pond_water = _basin_water("PondWater", POND, Vector2(6.95, 8.35), 0.38)
	_lake_water = _basin_water("LakeWater", Layout.LAKE_CENTER, Layout.LAKE_RADII * 1.11, Layout.LAKE_LEVEL)


func _basin_water(name_hint: String, center: Vector2, radii: Vector2, height: float) -> ShaderMaterial:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in 72:
		var start := Vector2.from_angle(TAU * index / 72.0) * radii
		var finish := Vector2.from_angle(TAU * (index + 1) / 72.0) * radii
		for at: Vector2 in [Vector2.ZERO, start, finish]:
			mesh.set_normal(Vector3.UP)
			mesh.add_vertex(Vector3(center.x + at.x, height, center.y + at.y))
	var water := MeshInstance3D.new()
	water.name = name_hint
	water.mesh = mesh.commit()
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = FIELD_WATER
	material.set_shader_parameter("pond", true)
	water.material_override = material
	add_child(water)
	return material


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


func _build_gate(center: Vector2) -> void:
	var rock := Color("#87928b")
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


func _build_wilderness_sites(fusion_enabled: bool) -> void:
	if not fusion_enabled:
		return
	var altar := locate(FUSION_SITE)
	obstacles.append(Rect2(FUSION_SITE - Vector2(0.76, 0.59), Vector2(1.52, 1.18)))
	_block(altar + Vector3.UP * 0.22, Vector3(1.40, 0.40, 1.06), Color("#827d6d"))
	_block(altar + Vector3.UP * 0.49, Vector3(1.52, 0.14, 1.18), Color("#beb49b"))
	var crest := _block(altar + Vector3.UP * 0.75, Vector3.ONE * 0.32, Color("#9acbb7"))
	crest.rotation.z = PI / 4.0
	_label_site(altar, "野外の配合台")


func _label_site(origin: Vector3, caption: String) -> void:
	var label := Label3D.new()
	label.text = caption
	label.font_size = 48
	label.outline_size = 10
	label.pixel_size = 0.010
	label.modulate = Color("#fff2c8")
	label.outline_modulate = Color("#233d37")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = origin + Vector3.UP * 1.43
	add_child(label)


func _block(at: Vector3, dimensions: Vector3, color: Color) -> MeshInstance3D:
	var object := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = dimensions
	object.mesh = box
	if _field_mode:
		object.material_override = field.surface_material("gravel", color)
	else:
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
		if not is_arena and (Layout.path_distance(at) < 3.15 or _protected_site(at)):
			continue
		if at.distance_to(VILLAGE_APPROACH) < 5.2 or at.distance_to(RUINS) < 5:
			continue
		var reference: PackedScene = [PINE, OAK, ROCK][index % 3]
		var prop := reference.instantiate() as Node3D
		var new_tree := not is_arena and reference != ROCK
		var factor := rng.randf_range(1.15, 2.45)
		if not new_tree:
			add_child(prop)
		prop.position = locate(at)
		prop.rotation.y = rng.randf_range(0, TAU)
		prop.scale = Vector3.ONE * factor
		for mesh in prop.find_children("*", "MeshInstance3D", true, false):
			if not is_arena and not new_tree:
				_camera_bounds.append((mesh.global_transform * mesh.get_aabb()).grow(0.14))
			for surface in mesh.mesh.get_surface_count():
				var base := mesh.mesh.surface_get_material(surface) as StandardMaterial3D
				if not base:
					continue
				var variation := rng.randf()
				if new_tree:
					continue
				var colors := base.duplicate() as StandardMaterial3D
				if base.resource_name.begins_with("leaf") or base.resource_name == "grass":
					colors.albedo_color = Color("#588451").lightened(variation * 0.17)
				else:
					colors.albedo_color = Color("#857b5f").darkened(variation * 0.18)
				mesh.set_surface_override_material(surface, colors)
		if new_tree:
			field.queue_tree(reference == PINE, prop.position, prop.scale, prop.rotation.y, Color("#6b845a"), floori(index / 3.0))
			# Preserve the placement seed while using the new tree meshes.
			prop.free()
			var trunk := factor * 0.22
			_camera_bounds.append(AABB(locate(at) - Vector3(trunk, 0.1, trunk), Vector3(trunk * 2.0, factor * 1.2, trunk * 2.0)))
		if BORDER.has_point(at):
			var radius := factor * (0.42 if reference == ROCK else 0.22)
			obstacles.append(Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2))


func _make_foliage(is_arena: bool) -> void:
	if not is_arena:
		return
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
	for index in 480:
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
