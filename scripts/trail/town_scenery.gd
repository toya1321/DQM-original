extends Node3D

const WINDOW_PART := preload("res://scripts/trail/town_static_batches.gd").WINDOW_PART
const RoyalProps := preload("res://scripts/trail/royal_props.gd")
const Flowers := preload("res://scripts/trail/flower_geometry.gd")
const VillagePlants := preload("res://scripts/trail/plant_geometry.gd")

const Town := preload("res://scripts/trail/town_layout.gd")
const PAINT := preload("res://scripts/trail/town_surface.gdshader")
const GRASS := preload("res://assets/terrain/meadow_albedo.webp")
const SOIL_TEXTURE := preload("res://assets/terrain/trail_albedo.webp")
const STONE_TEXTURE := preload("res://assets/town/stone.webp")
const PLASTER_TEXTURE := preload("res://assets/town/plaster.webp")
const ROOF_TEXTURE := preload("res://assets/town/roof.webp")
const WOOD_TEXTURE := preload("res://assets/town/wood.webp")
const STONE_COLOR := Color("#dcc097")
const WOOD_COLOR := Color("#8a533a")
const PLASTER_COLOR := Color("#f6dfb9")
const BINDING := Color("#4d3026")

var footprints: Array[Rect2] = []
var camera_boxes: Array[AABB] = []
const BROOK := preload("res://scripts/trail/river.gdshader")

var brook_surface: ShaderMaterial
var ground_height: Callable
var _surface_cache: Dictionary = {}


func build_village(field_floor: Callable) -> void:
	ground_height = field_floor
	for id: String in Town.BUILDINGS:
		_house(Town.BUILDINGS[id], id)
	_make_brook()
	_masonry_well(Vector2(4.8, 3.15))
	_fence()
	_greenery()
	_village_gate()
	for row in 3:
		_vegetable_row(Vector2(-12.86, 5.72 + row * 0.55), row)
	for bench_at: Vector2 in [Vector2(-1.9, 5.3), Vector2(14.8, 5.9), Vector2(-1.45, -12.1)]:
		_bench(_ground(bench_at), 1.6)


func _ground(at: Vector2) -> Vector3:
	return Vector3(at.x, ground_height.call(Town.to_field(at)) - Town.FIELD_FLOOR, at.y)


func _make_brook() -> void:
	var flow := SurfaceTool.new()
	flow.begin(Mesh.PRIMITIVE_TRIANGLES)
	for step in 46:
		var z := -10.2 + 0.53 * step
		var front := z + 0.53
		var width := func(t: float) -> float: return 1.05 * smoothstep(-10.2, -8.6, t) * (1.0 - smoothstep(12.4, 14.2, t))
		var a := Vector3(Town.brook_x(z), Town.brook_water(z) - Town.FIELD_FLOOR, z)
		var b := Vector3(Town.brook_x(front), Town.brook_water(front) - Town.FIELD_FLOOR, front)
		var edge_a: Vector3 = Vector3.RIGHT * width.call(z)
		var edge_b: Vector3 = Vector3.RIGHT * width.call(front)
		for vertex: Vector3 in [a - edge_a, a + edge_a, b + edge_b, a - edge_a, b + edge_b, b - edge_b]:
			flow.set_normal(Vector3.UP)
			flow.set_uv(Vector2(vertex.x, vertex.z))
			flow.add_vertex(vertex)
	var water := MeshInstance3D.new()
	water.mesh = flow.commit()
	brook_surface = ShaderMaterial.new()
	brook_surface.shader = BROOK
	brook_surface.set_shader_parameter("falls_center", Vector2(1000, 1000))
	water.material_override = brook_surface
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	var bridge := _ground(Vector2(Town.brook_x(Town.BROOK_CROSSING), Town.BROOK_CROSSING))
	for board in 13:
		var p := bridge + Vector3((board - 6) * 0.25, 0.08, 0)
		_tile(p, Vector3(0.247, 0.15, 1.72), "wood", WOOD_COLOR.lightened(float(board % 3) * 0.06))
	for side in [-1.0, 1.0]:
		var rail := bridge + Vector3(0, 0.61, side * 0.83)
		_solid(rail, Vector3(3.26, 0.11, 0.12), "wood", BINDING)
		for x in [-1.48, 0.0, 1.48]:
			_tile(rail + Vector3(x, -0.18, 0), Vector3(0.16, 0.89, 0.16), "wood", WOOD_COLOR)
	for step in 14:
		var z := -8.2 + step * 1.50
		if absf(z - Town.BROOK_CROSSING) > 1.3:
			for bank in [-1, 1]:
				var p := _ground(Vector2(Town.brook_x(z) + bank * (1.30 + 0.10 * sin(step * 1.9)), z))
				_crop(p, step % 3)


func _house(entry: Dictionary, id: String) -> void:
	var at: Vector2 = entry["at"]
	var size: Vector2 = entry["size"]
	var half := size * 0.5
	var p := _ground(at)
	var height: float = entry["height"]
	var roof: Color = entry["roof"]
	var front := half.y + 0.04
	var front_at := p + Vector3(0, 0, front)
	var wall_color: Color = {
		"inn": Color("#f5d4ab"), "keeper": Color("#af8054"), "elder": Color("#e6cdaa"),
		"weaver": Color("#c4c9a3"), "farmer": Color("#baae87"), "church": Color("#c2b9a1"),
	}[id]
	var wall_style: String = {"church": "stone", "keeper": "wood", "farmer": "stone"}.get(id, "plaster")
	_solid(p + Vector3.UP * height * 0.5, Vector3(size.x, height, size.y), wall_style, wall_color)
	_tile(p + Vector3.UP * 0.05, Vector3(size.x + 0.16, 0.68, size.y + 0.16), "stone", STONE_COLOR.darkened(0.13))
	var eaves := Vector2(half.x + 0.28, half.y + 0.30)
	_tile(p + Vector3.UP * (height - 0.02), Vector3(eaves.x * 2.0, 0.20, eaves.y * 2.0), "wood", BINDING)
	match id:
		"inn":
			_hip_roof(p, eaves, height, 2.0, roof, true)
			_veranda(front_at, 4.75, 1.42, 2.15, roof)
			for x in [-1.46, 1.46]:
				_shutters(front_at + Vector3(x, 1.45, 0.02), Color("#6c5951"))
				_flower_box(front_at + Vector3(x, 0.84, 0.19), 1)
			_chimney(p + Vector3(1.74, height + 1.25, -0.78), 2.5)
			_door_lamp(front_at + Vector3(-0.75, 1.92, 0.018))
		"keeper":
			_gable_roof(p, half, height, roof, 1.5)
			_veranda(front_at + Vector3(0.50, 0, 0), 3.95, 1.34, 1.96, roof.darkened(0.12))
			for x in [-1.47, 1.62]:
				_shutters(front_at + Vector3(x, 1.37, 0.02), Color("#647650"))
			for z in [-1.5, -0.18, 1.15]:
				_tile(p + Vector3(-half.x - 0.03, 1.08, z), Vector3(0.14, 2.15, 0.19), "wood", BINDING)
			_crate(_ground(at + Vector2(-2.1, half.y + 0.69)), 0.56)
		"church":
			_gable_roof(p, half, height, roof, 1.8)
			var tower := p + Vector3(-half.x + 0.89, 0, -1.20)
			_solid(tower + Vector3.UP * 2.65, Vector3(1.43, 5.30, 1.52), "stone", wall_color)
			_hip_roof(tower, Vector2(0.86, 0.87), 5.3, 1.26, roof.darkened(0.11), false)
			_tile(tower + Vector3(0, 6.78, 0), Vector3(0.10, 0.63, 0.11), "", Color("#b68a57"))
			_tile(tower + Vector3(0, 6.86, 0), Vector3(0.43, 0.10, 0.11), "", Color("#b68a57"))
			for x in [-1.61, 1.61]:
				_stained_window(front_at + Vector3(x, 1.93, 0.07))
			for z in [-1.69, 0.16, 1.78]:
				for side in [-1.0, 1.0]:
					_tile(p + Vector3(side * (half.x + 0.10), 1.0, z), Vector3(0.51, 2.04, 0.42), "stone", wall_color.darkened(0.08))
		"elder":
			_hip_roof(p, eaves, height, 2.15, roof, false)
			_veranda(front_at, 3.05, 1.31, 2.12, roof)
			_tile(front_at + Vector3(0, 2.20, -0.045), Vector3(size.x, 0.20, 0.22), "wood", BINDING)
			for x in [-2.18, 0.0, 2.18]:
				_shutters(front_at + Vector3(x, 3.02, 0.02), Color("#496351"))
			for x in [-1.97, 1.97]:
				_shutters(front_at + Vector3(x, 1.43, 0.02), Color("#496351"))
			_chimney(p + Vector3(-1.94, height + 1.5, -1.30), 2.4)
		"weaver":
			_hip_roof(p, eaves, height, 1.7, roof, true)
			_flower_box(front_at + Vector3(-1.32, 0.79, 0.19), 2)
			for x in [-1.32, 1.27]:
				_shutters(front_at + Vector3(x, 1.39, 0.02), Color("#5a6b6b"))
		"farmer":
			_gable_roof(p, half, height, roof, 1.45)
			_chimney(p + Vector3(-1.33, height + 0.95, -1.10), 2.2)
			_shutters(front_at + Vector3(-1.26, 1.35, 0.02), Color("#764d37"))
			_crate(_ground(at + Vector2(1.30, half.y + 0.80)), 0.70)
			_crate(_ground(at + Vector2(1.92, half.y + 0.39)), 0.43)
	for side in [-1.0, 1.0]:
		_tile(front_at + Vector3(side * (half.x - 0.10), height * 0.50, 0), Vector3(0.18, height, 0.18), "wood" if wall_style != "stone" else wall_style, BINDING if wall_style != "stone" else wall_color)
	if id != "church":
		for side in [-1.0, 1.0]:
			for z in [-half.y * 0.51, half.y * 0.38]:
				_side_window(p + Vector3(side * half.x, 1.44, z), side, wall_color.darkened(0.24))
	_door(front_at, id)
	_architecture(p, half, height, id, roof)
	_character(p, half, height, id)
	if wall_style == "plaster":
		_timber_frame(p, half, height)
	if id == "church":
		_facility_sign(front_at + Vector3(0, 2.39, 0.18), id)
	elif Town.SERVICE_SIGNS.has(id):
		var post := _ground(at + Vector2(-half.x - 0.20, half.y + 0.74))
		_solid(post + Vector3.UP * 0.16, Vector3(0.33, 0.32, 0.33), "stone", STONE_COLOR)
		_solid(post + Vector3.UP * 0.92, Vector3(0.14, 1.55, 0.14), "wood", BINDING)
		_tile(post + Vector3(0.22, 1.68, 0), Vector3(0.61, 0.11, 0.12), "wood", BINDING)
		for x: float in [0.13, 0.34]:
			_tile(post + Vector3(x, 1.55, 0.026), Vector3(0.036, 0.18, 0.039), "", Color("#494340"))
		_facility_sign(post + Vector3(0.24, 1.24, 0.037), id)


func _door(front: Vector3, id: String) -> void:
	var dark := BINDING.lightened(0.08)
	for index in 9:
		var angle := PI * index / 8.0
		var stone := _tile(front + Vector3(cos(angle) * 0.68, 1.55 + sin(angle) * 0.48, 0.12), Vector3(0.24, 0.20, 0.18), "stone", STONE_COLOR.lightened(0.08 * (index % 2)))
		stone.rotation.z = angle - PI * 0.5
	for side in [-1.0, 1.0]:
		for course in 5:
			_tile(front + Vector3(side * 0.69, 0.16 + course * 0.29, 0.10), Vector3(0.22 + 0.05 * (course % 2), 0.27, 0.15), "stone", STONE_COLOR)
	var frame := 1.18 if id in ["elder", "church"] else 1.04
	_tile(front + Vector3(0, 0.90, 0.05), Vector3(frame + 0.14, 1.80, 0.16), "wood", dark)
	for plank in 6:
		var x := (float(plank) - 2.5) * frame / 6.0
		_tile(front + Vector3(x, 0.85, 0.139), Vector3(frame / 6.1, 1.63, 0.069), "wood", WOOD_COLOR.lightened((plank % 3) * 0.045))
	for y in [0.39, 1.26]:
		_tile(front + Vector3(0, y, 0.187), Vector3(frame, 0.078, 0.042), "wood", dark)
	_tile(front + Vector3(0.34, 0.90, 0.20), Vector3(0.073, 0.082, 0.062), "", Color("#c99a58"))
	_tile(front + Vector3(0, 0.023, 0.30), Vector3(frame + 0.27, 0.13, 0.66), "stone", STONE_COLOR)

	# The jamb and arch project past the collision wall behind them.
	_add_camera_box(AABB(front + Vector3(-0.86, 0, -0.03), Vector3(1.72, 2.17, 0.28)))
	_add_camera_box(AABB(front + Vector3(-(frame + 0.27) * 0.5, -0.043, -0.03), Vector3(frame + 0.27, 0.135, 0.66)))


func _facility_sign(at: Vector3, id: String) -> void:
	var signboard := Sprite3D.new()
	signboard.texture = Town.SERVICE_SIGNS[id]
	signboard.pixel_size = 0.0082
	signboard.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	signboard.shaded = true
	signboard.position = at + Vector3(0, 0, 0.054)
	_tile(at, Vector3(0.60, 0.59, 0.08), "wood", BINDING)
	add_child(signboard)


func _shutters(p: Vector3, tint: Color) -> void:
	_window(p, Color("#f0c47d"))
	for side in [-1.0, 1.0]:
		_window_tile(p + Vector3(side * 0.42, 0.0, 0.025), Vector3(0.19, 0.65, 0.12), "wood", tint)
		for band in [-0.19, 0.19]:
			_window_tile(p + Vector3(side * 0.42, band, 0.09), Vector3(0.22, 0.046, 0.045), "wood", BINDING)


func _side_window(p: Vector3, side: float, tint: Color) -> void:
	_window_tile(p + Vector3(side * 0.038, 0, 0), Vector3(0.09, 0.63, 0.61), "wood", BINDING)
	_window_tile(p + Vector3(side * 0.090, 0.01, 0), Vector3(0.028, 0.52, 0.48), "", Color("#615548"))
	_window_tile(p + Vector3(side * 0.107, 0.01, 0), Vector3(0.047, 0.54, 0.06), "wood", BINDING)
	_window_tile(p + Vector3(side * 0.107, 0.01, 0), Vector3(0.047, 0.052, 0.50), "wood", BINDING)
	_window_tile(p + Vector3(side * 0.12, -0.33, 0), Vector3(0.19, 0.11, 0.74), "wood", tint)


func _stained_window(p: Vector3) -> void:
	_window_tile(p, Vector3(0.67, 1.20, 0.14), "stone", STONE_COLOR.darkened(0.32))
	for x in [-1, 0, 1]:
		for y in 5:
			var blue := Color("#6faaa9").lerp(Color("#dbb270"), float(posmod(x + y, 4)) * 0.24)
			_window_tile(p + Vector3(x * 0.17, -0.38 + y * 0.19, 0.085), Vector3(0.15, 0.17, 0.035), "", blue)


func _flower_box(p: Vector3, variant: int) -> void:
	RoyalProps.place(self, "WindowTrough", p).set_meta("settlement_batch", true)
	for index in 3:
		_place_plant(p + Vector3((index - 1) * 0.242, 0.141, 0.038 if index == 1 else -0.008),
			posmod(variant + (1 if index == 1 else 0), 3), 0.68 + 0.08 * (index % 2), 1.25 * index)


func _courtyard_planter(p: Vector3, variant: int, width := 1.0) -> void:
	RoyalProps.place(self, "CourtyardPlanter", p, Vector3(width, 1.0, 1.0))
	for index in 5:
		var angle := index * TAU / 5.0
		var offset := Vector3(cos(angle) * width, 0, sin(angle)) * 0.260
		_place_plant(p + offset + Vector3.UP * 0.783, posmod(variant + index % 2, 3), 0.84 + 0.08 * (index % 3), angle)


func _place_plant(p: Vector3, variety: int, size: float, yaw: float) -> void:
	var node := MeshInstance3D.new()
	node.mesh = Flowers.get_mesh(variety)
	node.set_meta("settlement_batch", true)
	node.position = p
	node.rotation.y = yaw
	node.scale = Vector3.ONE * size
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _chimney(p: Vector3, height: float) -> void:
	_tile(p, Vector3(0.53, height, 0.61), "stone", STONE_COLOR.darkened(0.22))
	_tile(p + Vector3.UP * (height * 0.5), Vector3(0.68, 0.16, 0.75), "stone", STONE_COLOR)
	_tile(p + Vector3.UP * (height * 0.5 + 0.078), Vector3(0.34, 0.012, 0.37), "", BINDING)


func _veranda(front: Vector3, width: float, depth: float, height: float, tint: Color) -> void:
	var sill := front + Vector3(0, 0, depth * 0.52)
	_tile(sill, Vector3(width, 0.09, depth), "stone", STONE_COLOR)
	for side in [-1.0, 1.0]:
		_solid(sill + Vector3(side * (width * 0.5 - 0.21), height * 0.5, depth * 0.39), Vector3(0.18, height, 0.18), "wood", BINDING)
	var canopy := _tile(sill + Vector3(0, height + 0.04, -0.04), Vector3(width + 0.39, 0.15, depth + 0.37), "roof", tint)
	canopy.rotation.x = 0.16
	_add_camera_box(canopy.transform * canopy.mesh.get_aabb())
	var lintel := _tile(sill + Vector3(0, height - 0.14, depth * 0.48), Vector3(width + 0.24, 0.15, 0.16), "wood", BINDING)
	_add_camera_box(lintel.transform * lintel.mesh.get_aabb())


func _hip_roof(p: Vector3, half: Vector2, eave: float, rise: float, tint: Color, horizontal: bool) -> void:
	var edge := [Vector3(-half.x, eave, -half.y), Vector3(half.x, eave, -half.y), Vector3(half.x, eave, half.y), Vector3(-half.x, eave, half.y)]
	var axis := Vector3(half.x * 0.61, 0, 0) if horizontal else Vector3(0, 0, half.y * 0.55)
	var peak := Vector3.UP * (eave + rise)
	var inner := [peak - axis, peak + axis, peak + axis, peak - axis] if horizontal else [peak - axis, peak - axis, peak + axis, peak + axis]
	var roof := SurfaceTool.new()
	roof.begin(Mesh.PRIMITIVE_TRIANGLES)
	for corner in 4:
		var next := (corner + 1) % 4
		for vertex: Vector3 in [edge[corner], edge[next], inner[next]]:
			roof.add_vertex(vertex)
		if inner[corner] != inner[next]:
			for vertex: Vector3 in [edge[corner], inner[next], inner[corner]]:
				roof.add_vertex(vertex)
	roof.generate_normals()
	_mesh(roof.commit(), p, "roof", tint)
	_tile(p + peak, Vector3(axis.x * 2.0 + 0.15, 0.15, axis.z * 2.0 + 0.15), "roof", tint.darkened(0.12))


func _gable_roof(p: Vector3, half: Vector2, height: float, tint: Color, rise := 1.15) -> void:
	var reach := half.x + 0.25
	var angle := atan2(rise, reach)
	var span := reach / cos(angle)
	var ridge := height + rise
	for side in [-1.0, 1.0]:
		var panel := _tile(p + Vector3(side * reach * 0.5, (ridge + height) * 0.5, 0), Vector3(span + 0.07, 0.17, half.y * 2.0 + 0.60), "roof", tint)
		panel.rotation.z = -side * angle
	var gable := SurfaceTool.new()
	gable.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.0, 1.0]:
		var z: float = side * half.y
		gable.set_normal(Vector3(0, 0, side))
		gable.add_vertex(Vector3(half.x * side, height - 0.04, z))
		gable.add_vertex(Vector3(-half.x * side, height - 0.04, z))
		gable.add_vertex(Vector3(0, ridge, z))
	var fill := MeshInstance3D.new()
	fill.mesh = gable.commit()
	fill.material_override = _surface("plaster", PLASTER_COLOR)
	fill.position = p
	add_child(fill)
	_tile(p + Vector3(0, ridge + 0.04, 0), Vector3(0.18, 0.17, half.y * 2.0 + 0.66), "roof", tint)


func _fence() -> void:
	for x in [Vector2(-14.1, 15.2), Vector2(-12.1, 15.2), Vector2(-10.1, 15.2), Vector2(6.0, 16.0), Vector2(8.0, 16.0), Vector2(-10.2, -12.6), Vector2(-8.2, -12.4), Vector2(6.1, -13.1), Vector2(8.1, -13.0)]:
		_fence_section(x, x + Vector2(1.95, 0))
	for z in [-5.7, -3.7, 8.1, 10.1]:
		var at := Vector2(-14.2, z)
		_fence_section(at, at + Vector2(0, 1.95))
	for i in 12:
		var start := Vector2(-5.65 + i * 0.58, -9.8 + sin(i * 0.47) * 0.65)
		if start.x < -3.0:
			var size := Vector3(0.65, 0.42 + (i % 3) * 0.08, 0.48)
			_solid(_ground(start) + Vector3.UP * 0.19, size, "stone", STONE_COLOR.darkened(0.16))


func _fence_section(at: Vector2, end: Vector2) -> void:
	var a := _ground(at)
	var b := _ground(end)
	_tile(a + Vector3.UP * 0.39, Vector3(0.17, 0.86, 0.18), "wood", WOOD_COLOR)
	var span := a.distance_to(b)
	for y in [0.30, 0.64]:
		var rail := _tile((a + b) * 0.5 + Vector3.UP * y, Vector3(0.12, 0.13, span), "wood", WOOD_COLOR)
		rail.basis = Basis.looking_at(b - a)
	footprints.append(Rect2(at.min(end) - Vector2.ONE * 0.10, (end - at).abs() + Vector2.ONE * 0.20))


func _vegetable_row(start: Vector2, row: int) -> void:
	var shape := SurfaceTool.new()
	shape.begin(Mesh.PRIMITIVE_TRIANGLES)
	var offsets := [-0.267, -0.17, 0.0, 0.17, 0.267]
	var height := [-0.053, 0.026, 0.083, 0.026, -0.053]
	var previous := PackedVector3Array()
	for sample in 20:
		var x := lerpf(-0.31, 3.43, sample / 19.0)
		var cap := smoothstep(-0.31, 0.0, x) * (1.0 - smoothstep(3.12, 3.43, x))
		var ring := PackedVector3Array()
		for edge in offsets.size():
			var drift := sin(sample * 2.2 + edge * 1.18 + row) * 0.011
			var p := _ground(start + Vector2(x, offsets[edge] * (0.55 + 0.45 * cap) + drift))
			p.y += lerpf(-0.045, height[edge] + drift, cap)
			ring.append(p)
		if sample > 0:
			for edge in offsets.size() - 1:
				for vertex in [previous[edge], ring[edge], ring[edge + 1], previous[edge], ring[edge + 1], previous[edge + 1]]:
					shape.add_vertex(vertex)
		previous = ring
	shape.generate_normals()
	_mesh(shape.commit(), Vector3.ZERO, "soil", Color("#997150"))
	for column in 7:
		var p := _ground(start + Vector2(column * 0.52, sin(column * 2.46 + row) * 0.048))
		_crop(p + Vector3.UP * 0.068, row)


func _crop(at: Vector3, variant: int) -> void:
	_place_plant(at, 3 + variant, 0.91 + 0.14 * sin(at.x * 4.43 + at.z * 3.16), at.x * 0.81 + at.z)


func _masonry_well(at: Vector2) -> void:
	var p := _ground(at)
	RoyalProps.place(self, "VillageWell", p)
	footprints.append(Rect2(at - Vector2.ONE * 1.04, Vector2.ONE * 2.08))
	_add_camera_box(AABB(p + Vector3(-1.02, 0, -1.02), Vector3(2.04, 0.75, 2.04)))
	for x in [-0.85, 0.85]:
		_add_camera_box(AABB(p + Vector3(x - 0.10, 0.75, -0.19), Vector3(0.20, 1.3, 0.24)))


func _bench(p: Vector3, width: float) -> void:
	RoyalProps.place(self, "GardenBench", p, Vector3(width / 1.6, 1.0, 1.0))
	footprints.append(Rect2(Vector2(p.x - width * 0.5, p.z - 0.23), Vector2(width, 0.50)))
	_add_camera_box(AABB(p - Vector3(width * 0.5, 0, 0.23), Vector3(width, 0.82, 0.50)))


func _window(p: Vector3, color: Color) -> void:
	_window_tile(p + Vector3(0, -0.50, 0.08), Vector3(0.88, 0.10, 0.24), "stone", STONE_COLOR)
	_window_tile(p + Vector3(0, 0.51, 0.05), Vector3(0.86, 0.13, 0.16), "wood", WOOD_COLOR)
	for side in [-1.0, 1.0]:
		_window_tile(p + Vector3(side * 0.47, 0, 0.04), Vector3(0.22, 0.84, 0.07), "wood", Color("#5f8a72"))
		for y in [-0.24, 0.24]:
			_window_tile(p + Vector3(side * 0.47, y, 0.085), Vector3(0.23, 0.07, 0.03), "wood", BINDING)
	_window_tile(p, Vector3(0.70, 0.88, 0.12), "wood", BINDING)
	_window_tile(p + Vector3(0, 0, 0.075), Vector3(0.56, 0.71, 0.032), "", color)
	_window_tile(p + Vector3(0, 0.035, 0.105), Vector3(0.53, 0.046, 0.033), "wood", BINDING)
	_window_tile(p + Vector3(0, 0, 0.105), Vector3(0.045, 0.70, 0.032), "wood", BINDING)


func _door_lamp(p: Vector3) -> void:
	RoyalProps.place(self, "GateLantern", p + Vector3.UP * 0.19, Vector3.ONE * 0.69)


func _crate(p: Vector3, size: float) -> void:
	RoyalProps.place(self, "CargoCrate", p, Vector3.ONE * size)
	footprints.append(Rect2(Vector2(p.x, p.z) - Vector2.ONE * size * 0.52, Vector2.ONE * size * 1.04))
	_add_camera_box(AABB(p - Vector3(size * 0.52, 0, size * 0.52), Vector3(size * 1.04, size, size * 1.04)))


func _solid(at: Vector3, dimensions: Vector3, style: String, tint: Color) -> void:
	_tile(at, dimensions, style, tint)
	var plane_size := Vector2(dimensions.x, dimensions.z)
	footprints.append(Rect2(Vector2(at.x, at.z) - plane_size * 0.5, plane_size))
	_add_camera_box(AABB(at - dimensions * 0.5, dimensions))


func _add_camera_box(bounds: AABB) -> void:
	camera_boxes.append(bounds)


func _window_tile(at: Vector3, dimensions: Vector3, style: String, tint: Color) -> void:
	_tile(at, dimensions, style, tint).set_meta(WINDOW_PART, true)


func _tile(at: Vector3, dimensions: Vector3, style: String, tint: Color) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = dimensions
	return _mesh(box, at, style, tint)


func _mesh(shape: Mesh, at: Vector3, style: String, tint: Color) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = shape
	piece.position = at
	piece.material_override = _surface(style, tint)
	add_child(piece)
	return piece


func _surface(style: String, tint: Color) -> Material:
	var key := [style, tint.to_rgba32()]
	if not _surface_cache.has(key):
		var paint := ShaderMaterial.new()
		paint.shader = PAINT
		paint.set_shader_parameter("tint", tint)
		paint.set_shader_parameter("paint_type", ["", "grass", "soil", "stone", "plaster", "wood", "roof", "cloth"].find(style))
		var texture: Texture2D = {"grass": GRASS, "soil": SOIL_TEXTURE, "stone": STONE_TEXTURE, "plaster": PLASTER_TEXTURE, "wood": WOOD_TEXTURE, "roof": ROOF_TEXTURE}.get(style, SOIL_TEXTURE)
		paint.set_shader_parameter("albedo", texture)
		_surface_cache[key] = paint
	return _surface_cache[key]


func _timber_frame(p: Vector3, half: Vector2, height: float) -> void:
	for side in [-1.0, 1.0]:
		_tile(p + Vector3(0, height - 0.34, side * (half.y + 0.035)), Vector3(half.x * 2.0, 0.14, 0.09), "wood", BINDING)
		_tile(p + Vector3(side * (half.x + 0.035), height - 0.34, 0), Vector3(0.09, 0.14, half.y * 2.0), "wood", BINDING)
		for z in [-half.y, 0.0, half.y]:
			_tile(p + Vector3(side * (half.x + 0.035), height * 0.5, z), Vector3(0.09, height, 0.14), "wood", BINDING)
		var brace := _tile(p + Vector3(side * (half.x - 0.42), height - 0.66, half.y + 0.045), Vector3(0.11, 0.80, 0.07), "wood", BINDING)
		brace.rotation.z = side * 0.80


# Decoration only: nothing here blocks walking.
func _greenery() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 8
	var plants := VillagePlants.new()
	for id: String in Town.BUILDINGS:
		var lot: Dictionary = Town.BUILDINGS[id]
		var half: Vector2 = lot["size"] * 0.5
		var groups := [[], [], [], []]
		for index in 18:
			var side := -1.0 if index % 2 == 0 else 1.0
			var offset := Vector2(side * random.randf_range(1.02, half.x + 0.30), half.y + random.randf_range(0.25, 0.65))
			if index % 3 == 0:
				offset = Vector2(side * (half.x + random.randf_range(0.30, 0.59)), random.randf_range(-half.y, half.y))
			var p := _ground(lot["at"] + offset) - Vector3.UP * 0.022
			var yaw := random.randf() * TAU
			var size := random.randf_range(0.65, 1.13)
			var group := 3 if index % 5 == 0 else posmod(index + id.length(), 3)
			groups[group].append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), p))
		for variety in groups.size():
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.mesh = plants.ground("shrub") if variety == 3 else plants.ground("flower", variety)
			batch.instance_count = groups[variety].size()
			for index in batch.instance_count:
				batch.set_instance_transform(index, groups[variety][index])
			var node := MultiMeshInstance3D.new()
			node.multimesh = batch
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(node)


func _architecture(p: Vector3, half: Vector2, height: float, id: String, roof: Color) -> void:
	# Corner stones of uneven width give the walls some depth.
	for side in [-1.0, 1.0]:
		for end in [-1.0, 1.0]:
			for course in 4:
				var wide := 0.42 if course % 2 == 0 else 0.28
				_tile(p + Vector3(side * (half.x - wide * 0.4), 0.16 + course * 0.27, end * (half.y - wide * 0.4)), Vector3(wide, 0.25, wide), "stone", STONE_COLOR.darkened(0.05 * (course % 2)))
	if id in ["inn", "elder", "weaver"]:
		_dormer(p + Vector3(0, height + 0.12, half.y - 0.35), roof)
	if id in ["weaver", "farmer"]:
		var hood := p + Vector3(0, 2.04, half.y + 0.36)
		var awning := _tile(hood, Vector3(1.65, 0.11, 0.80), "roof", roof)
		awning.rotation.x = 0.42
		for side in [-0.68, 0.68]:
			_tile(hood + Vector3(side, -0.20, -0.18), Vector3(0.09, 0.42, 0.09), "wood", BINDING)


func _dormer(at: Vector3, roof: Color) -> void:
	_tile(at + Vector3(0, 0.40, -0.35), Vector3(1.05, 0.80, 0.90), "plaster", PLASTER_COLOR)
	_window(at + Vector3(0, 0.40, 0.12), Color("#f0c47d"))
	for side in [-1.0, 1.0]:
		var slope := _tile(at + Vector3(side * 0.33, 1.02, -0.30), Vector3(0.82, 0.11, 1.15), "roof", roof)
		slope.rotation.z = -side * 0.66


# One landmark feature per building so each reads differently.
func _character(p: Vector3, half: Vector2, height: float, id: String) -> void:
	var front := p + Vector3(0, 0, half.y)
	match id:
		"inn":
			_tile(front + Vector3(0, 2.25, 0.42), Vector3(half.x * 1.8, 0.12, 0.80), "wood", WOOD_COLOR)
			_tile(front + Vector3(0, 2.72, 0.80), Vector3(half.x * 1.8, 0.09, 0.09), "wood", BINDING)
			for i in 11:
				_tile(front + Vector3((i - 5) * half.x * 0.17, 2.50, 0.80), Vector3(0.07, 0.45, 0.07), "wood", BINDING)
		"elder":
			for side in [-1.0, 1.0]:
				_tile(front + Vector3(side * 1.05, 1.15, 0.55), Vector3(0.22, 2.30, 0.22), "stone", STONE_COLOR)
			_tile(front + Vector3(0, 2.38, 0.40), Vector3(2.60, 0.18, 0.95), "roof", Color("#876e59"))
		"weaver":
			var location := Vector2(p.x - half.x - 0.79, p.z - 0.52)
			var rack := _ground(location)
			for side: float in [-1.0, 1.0]:
				var foot := _ground(location + Vector2(0, side * 0.84))
				var length := rack.y + 1.30 - foot.y
				_solid(foot + Vector3.UP * length * 0.5, Vector3(0.13, length, 0.14), "wood", WOOD_COLOR)
				_tile(foot + Vector3.UP * 0.045, Vector3(0.32, 0.12, 0.30), "stone", STONE_COLOR)
			_tile(rack + Vector3.UP * 1.30, Vector3(0.13, 0.094, 1.88), "wood", BINDING)
			for i in 3:
				var dye: Color = [Color("#bd8c6d"), Color("#5c7480"), Color("#b7996f")][i]
				var fabric := rack + Vector3(0.015, 1.09, -0.55 + i * 0.54)
				_tile(fabric, Vector3(0.09, 0.42, 0.41), "cloth", dye)
				_tile(fabric - Vector3.UP * 0.156, Vector3(0.096, 0.037, 0.42), "cloth", dye.darkened(0.37))
		"farmer":
			for i in 3:
				var base := _ground(Vector2(p.x + half.x + 0.57, p.z - 0.70 + mini(i, 1) * 0.84))
				if i == 2:
					base = _ground(Vector2(p.x + half.x + 0.57, p.z + 0.14)) + Vector3(0.02, 0.429, 0.01)
				RoyalProps.place(self, "HarvestBale", base, Vector3.ONE, i * 0.51)
				if i < 2:
					footprints.append(Rect2(Vector2(base.x - 0.40, base.z - 0.35), Vector2(0.80, 0.70)))
					_add_camera_box(AABB(base - Vector3(0.4, 0.0, 0.35), Vector3(0.80, 0.43, 0.70)))
		"keeper":
			var trellis := p + Vector3(-half.x - 0.105, 0, -1.08)
			for end: float in [-0.58, 0.55]:
				_tile(trellis + Vector3(0, 0.82, end), Vector3(0.09, 1.64, 0.080), "wood", BINDING)
			for y: float in [0.31, 0.69, 1.07, 1.46]:
				_tile(trellis + Vector3(0, y, 0), Vector3(0.065, 0.054, 1.15), "wood", WOOD_COLOR)
			var plants := VillagePlants.new()
			for i in 5:
				var leaves := MeshInstance3D.new()
				leaves.mesh = plants.ground("shrub")
				leaves.position = trellis + Vector3(-0.12, 0.015 + i * 0.248, -0.39 + i * 0.20)
				leaves.rotation.y = i * 1.65
				leaves.scale = Vector3(0.46, 0.80, 0.68)
				add_child(leaves)
		"church":
			for side in [-1.0, 1.0]:
				_tile(front + Vector3(side * 1.9, 0.9, 0.22), Vector3(0.45, 1.8, 0.55), "stone", STONE_COLOR)


func _village_gate() -> void:
	var at := _ground(Vector2(0, 18.6))
	for side in [-1.9, 1.9]:
		_tile(at + Vector3(side, 0.3, 0), Vector3(0.62, 0.6, 0.62), "stone", STONE_COLOR)
		_tile(at + Vector3(side, 1.5, 0), Vector3(0.36, 3.0, 0.36), "wood", WOOD_COLOR)
		footprints.append(Rect2(Vector2(side - 0.31, 18.29), Vector2(0.62, 0.62)))
	_tile(at + Vector3(0, 2.75, 0), Vector3(4.5, 0.30, 0.28), "wood", BINDING)
	for side in [-1.0, 1.0]:
		var slope := _tile(at + Vector3(side * 1.2, 3.3, 0), Vector3(2.65, 0.16, 1.0), "roof", Color("#c4573a"))
		slope.rotation.z = -side * 0.26
	_tile(at + Vector3(0, 3.66, 0), Vector3(0.3, 0.18, 1.06), "roof", Color("#a8462f"))


func ground_from(other: Node3D) -> void:
	ground_height = other.ground_height
