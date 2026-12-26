extends Node3D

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
var room_id := ""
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
		for column in 7:
			var at := Vector2(-12.86 + column * 0.52, 5.72 + row * 0.55)
			var p := _ground(at)
			_tile(p, Vector3(0.53, 0.15, 0.56), "soil", Color("#8a6245"))
			_crop(p + Vector3.UP * 0.07, (row + column) % 3)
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
				_flower_box(front_at + Vector3(x, 0.90, 0.14), 1)
			_chimney(p + Vector3(1.74, height + 1.25, -0.78), 2.5)
			_door_lamp(front_at + Vector3(-0.89, 1.61, 0.11))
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
			_flower_box(front_at + Vector3(-1.32, 0.91, 0.14), 2)
			for x in [-1.32, 1.27]:
				_shutters(front_at + Vector3(x, 1.39, 0.02), Color("#5a6b6b"))
			for index in 5:
				_tile(front_at + Vector3(1.18 + index * 0.18, 1.02, 0.81), Vector3(0.145, 0.69, 0.04), "cloth", Color("#8e5d79").lerp(Color("#ba774e"), index * 0.22))
			_tile(front_at + Vector3(1.50, 1.36, 0.80), Vector3(1.35, 0.085, 0.07), "wood", BINDING)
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
		var offset := -1.42 if id == "keeper" else -1.76
		var attachment := front_at + Vector3(offset, 1.73, 1.56)
		_tile(attachment + Vector3(0, 0.29, -0.13), Vector3(0.10, 0.34, 0.36), "wood", BINDING)
		_facility_sign(attachment, id)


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
		_tile(p + Vector3(side * 0.42, 0.0, 0.025), Vector3(0.19, 0.65, 0.12), "wood", tint)
		for band in [-0.19, 0.19]:
			_tile(p + Vector3(side * 0.42, band, 0.09), Vector3(0.22, 0.046, 0.045), "wood", BINDING)


func _side_window(p: Vector3, side: float, tint: Color) -> void:
	_tile(p + Vector3(side * 0.038, 0, 0), Vector3(0.09, 0.63, 0.61), "wood", BINDING)
	_tile(p + Vector3(side * 0.090, 0.01, 0), Vector3(0.028, 0.52, 0.48), "", Color("#615548"))
	_tile(p + Vector3(side * 0.107, 0.01, 0), Vector3(0.047, 0.54, 0.06), "wood", BINDING)
	_tile(p + Vector3(side * 0.107, 0.01, 0), Vector3(0.047, 0.052, 0.50), "wood", BINDING)
	_tile(p + Vector3(side * 0.12, -0.33, 0), Vector3(0.19, 0.11, 0.74), "wood", tint)


func _stained_window(p: Vector3) -> void:
	_tile(p, Vector3(0.67, 1.20, 0.14), "stone", STONE_COLOR.darkened(0.32))
	for x in [-1, 0, 1]:
		for y in 5:
			var blue := Color("#6faaa9").lerp(Color("#dbb270"), float(posmod(x + y, 4)) * 0.24)
			_tile(p + Vector3(x * 0.17, -0.38 + y * 0.19, 0.085), Vector3(0.15, 0.17, 0.035), "", blue)


func _flower_box(p: Vector3, variant: int) -> void:
	_tile(p, Vector3(0.83, 0.19, 0.32), "wood", WOOD_COLOR)
	for index in 5:
		var at := p + Vector3(-0.30 + index * 0.15, 0.12, 0.02)
		_crop(at, variant)
		var bloom := SphereMesh.new()
		bloom.radius = 0.075
		bloom.height = 0.10
		bloom.radial_segments = 7
		bloom.rings = 3
		_mesh(bloom, at + Vector3(0, 0.20, 0.026), "", Color("#cf734c") if index % 2 == 0 else Color("#f5c692"))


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
	_tile(sill + Vector3(0, height - 0.14, depth * 0.48), Vector3(width + 0.24, 0.15, 0.16), "wood", BINDING)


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


func _crop(at: Vector3, variant: int) -> void:
	var dye: Color = [Color("#809755"), Color("#557842"), Color("#ad9752")][variant]
	for leaf in [-1, 0, 1]:
		var shape := _tile(at + Vector3(leaf * 0.055, 0.08, 0), Vector3(0.05, 0.19, 0.10), "", dye.lightened(0.05 * leaf))
		shape.rotation.z = leaf * -0.40


func _masonry_well(at: Vector2) -> void:
	var p := _ground(at)
	for index in 12:
		var yaw := float(index) / 12.0 * TAU
		var ring := Vector3(cos(yaw), 0, sin(yaw)) * 0.82
		var piece := _tile(p + ring + Vector3.UP * 0.32, Vector3(0.34, 0.64, 0.48), "stone", STONE_COLOR)
		piece.rotation.y = -yaw
	_tile(p + Vector3.UP * 0.06, Vector3(1.22, 0.11, 1.18), "", Color("#3b534a"))
	for side in [-1.0, 1.0]:
		_tile(p + Vector3(side * 0.78, 0.89, 0), Vector3(0.16, 1.78, 0.18), "wood", WOOD_COLOR)
	_tile(p + Vector3.UP * 1.76, Vector3(1.97, 0.14, 0.18), "wood", WOOD_COLOR)
	footprints.append(Rect2(at - Vector2.ONE * 1.04, Vector2.ONE * 2.08))


func build_room(id: String) -> void:
	room_id = id
	var church := room_id in ["church", "royal_fusion", "royal_archive", "royal_keep", "royal_hall_w", "royal_hall_e", "upper_keep"]
	_tile(Vector3(0, -0.14, 0), Vector3(7.58, 0.28, 7.78), "stone" if church else "wood", STONE_COLOR if church else WOOD_COLOR.lightened(0.32))
	_tile(Vector3(0, 1.22, -3.8), Vector3(7.58, 2.45, 0.16), "plaster", PLASTER_COLOR)
	_tile(Vector3(0, 0.10, -3.67), Vector3(7.3, 0.20, 0.08), "wood", BINDING)
	_tile(Vector3(0, 2.36, -3.63), Vector3(7.6, 0.17, 0.18), "wood", BINDING)
	for side in [-1.0, 1.0]:
		var lateral: float = side * 3.67
		_tile(Vector3(lateral, 1.04, -0.45), Vector3(0.18, 2.09, 6.56), "plaster", PLASTER_COLOR)
		_tile(Vector3(lateral, 0.13, 0.04), Vector3(0.26, 0.27, 7.35), "wood", BINDING)
		footprints.append(Rect2(Vector2(0.57 if side > 0.0 else -3.7, 3.44), Vector2(3.13, 0.40)))
		_tile(Vector3(side * 2.14, 0.36, 3.75), Vector3(3.13, 0.72, 0.19), "plaster", PLASTER_COLOR)
		_tile(Vector3(side * 0.59, 0.37, 3.77), Vector3(0.16, 0.74, 0.29), "wood", BINDING)
		for x in [side * 1.93, side * 3.53]:
			_tile(Vector3(x, 1.16, -3.62), Vector3(0.19, 2.31, 0.22), "wood", WOOD_COLOR)
		_room_lamp(Vector3(side * 2.75, 1.55, -3.42))
		_window(Vector3(side * 1.07, 1.62, -3.64), Color("#b6d9cd") if church else Color("#e7c181"))
	for z in [-3.36, -2.76]:
		_tile(Vector3(0, 2.29, z), Vector3(7.32, 0.19, 0.19), "wood", BINDING)
	_tile(Vector3(0, 0.017, 3.49), Vector3(1.28, 0.033, 0.48), "stone", STONE_COLOR)
	match room_id:
		"church":
			_rug(Vector2.ZERO, Vector2(1.38, 5.9), Color("#8f4f54"))
			_solid(Vector3(0, 0.42, -2.58), Vector3(2.21, 0.84, 0.83), "stone", STONE_COLOR)
			_tile(Vector3(0, 0.87, -2.58), Vector3(2.32, 0.12, 0.92), "stone", Color("#fff1d5"))
			for side in [-1.0, 1.0]:
				for row in [-0.44, 0.66, 1.75]:
					_bench(Vector3(side * 2.02, 0, row), 1.74)
				_room_lamp(Vector3(side * 0.83, 0.96, -2.58))
			_tile(Vector3(0, 1.74, -3.63), Vector3(0.14, 1.07, 0.12), "", Color("#bc9056"))
			_tile(Vector3(0, 1.94, -3.60), Vector3(0.59, 0.12, 0.13), "", Color("#bc9056"))
		"inn", "royal_inn":
			_rug(Vector2(0, 0.38), Vector2(1.60, 4.46), Color("#a36757"))
			_solid(Vector3(1.12, 0.44, -1.54), Vector3(2.30, 0.88, 0.52), "wood", WOOD_COLOR)
			_tile(Vector3(1.12, 0.91, -1.54), Vector3(2.43, 0.13, 0.66), "wood", BINDING)
			_desk_book(Vector3(1.39, 1.0, -1.54), Color("#8b573a"))
			_bed(Vector2(-2.68, -2.58), Color("#9b5f59"))
			_bed(Vector2(-2.68, -0.68), Color("#8a6866"))
			_bed(Vector2(2.66, -2.64), Color("#9b5f59"))
			_shelf(-0.63, -3.21)
			_table(Vector3(2.14, 0, 1.17), Vector2(1.07, 0.72))
			_room_lamp(Vector3(1.95, 1.0, -1.53))
		"keeper":
			_rug(Vector2(0, 0.7), Vector2(2.05, 2.63), Color("#537663"))
			_solid(Vector3(0.65, 0.48, -2.03), Vector3(3.30, 0.96, 0.55), "wood", WOOD_COLOR)
			_tile(Vector3(0.65, 0.99, -2.03), Vector3(3.46, 0.12, 0.75), "wood", BINDING)
			_desk_book(Vector3(0.90, 1.06, -1.98), Color("#58716e"))
			_shelf(-2.65, -3.18)
			_crate(Vector3(-2.88, 0.0, 0.40), 0.68)
			_crate(Vector3(-2.73, 0.0, -0.31), 0.77)
		"elder":
			_rug(Vector2(0, 0.22), Vector2(3.63, 3.71), Color("#795359"))
			_table(Vector3(0, 0, -1.94), Vector2(2.13, 0.87))
			_bench(Vector3(0, 0, -2.67), 1.38)
			_desk_book(Vector3(0.36, 0.77, -1.95), Color("#864947"))
			_desk_book(Vector3(-0.43, 0.77, -2.06), Color("#62684c"))
			_shelf(-2.65, -3.18)
			_shelf(2.6, -3.18)
		"weaver":
			_rug(Vector2(0.25, 0.68), Vector2(2.32, 3.15), Color("#75638b"))
			_table(Vector3(-1.58, 0, -1.88), Vector2(1.86, 1.0))
			for i in 7:
				var color := Color("#a8575c").lerp(Color("#eacb85"), float(i) / 10.0)
				_tile(Vector3(-2.12 + 0.17 * i, 0.80, -1.94), Vector3(0.13, 0.13, 0.55), "cloth", color)
			_bed(Vector2(2.70, -2.55), Color("#84749e"))
			_shelf(0.2, -3.2)
		"farmer":
			_rug(Vector2(0.60, 0.76), Vector2(1.6, 2.7), Color("#987247"))
			_table(Vector3(0.72, 0, -0.94), Vector2(1.66, 0.85))
			_bed(Vector2(-2.62, -2.57), Color("#8a7852"))
			_crate(Vector3(2.61, 0, -2.98), 0.82)
			_crate(Vector3(2.61, 0, -2.05), 0.72)
			var basket := CylinderMesh.new()
			basket.height = 0.23
			basket.top_radius = 0.28
			basket.bottom_radius = 0.23
			basket.radial_segments = 12
			_mesh(basket, Vector3(0.72, 0.86, -0.94), "wood", WOOD_COLOR)
			for index in 3:
				var sphere := SphereMesh.new()
				sphere.radius = 0.094
				sphere.height = 0.188
				_mesh(sphere, Vector3(0.57 + index * 0.143, 0.98, -0.94), "", Color("#dc864e"))
		"royal_shop","royal_tavern":
			var tavern := room_id == "royal_tavern"
			var tint := Color("#83534b") if tavern else Color("#55725d")
			_rug(Vector2(0,0.67),Vector2(2.36,4.35),tint)
			_solid(Vector3(0.52,0.43,-1.76),Vector3(3.28,0.88,0.62),"wood",WOOD_COLOR)
			_tile(Vector3(0.52,0.89,-1.76),Vector3(3.41,0.12,0.72),"wood",BINDING)
			for x in [-2.44,1.98]:
				_shelf(x,-3.13)
			_desk_book(Vector3(0.46,0.97,-1.76),tint)
			if tavern:
				_table(Vector3(-2.21,0,1.18),Vector2(1.55,1.00))
				_table(Vector3(2.30,0,1.18),Vector2(1.30,0.87))
				_bench(Vector3(-2.21,0,2.01),1.50)
			else:
				_crate(Vector3(-2.53,0,0.62),0.83)
				_crate(Vector3(2.57,0,0.69),0.65)
			for i in 5:
				var bottle := CylinderMesh.new()
				bottle.radial_segments=8
				bottle.top_radius=0.11
				bottle.bottom_radius=0.14
				bottle.height=0.25
				_mesh(bottle,Vector3(-0.58+i*0.49,1.095,-1.91),"",tint.lightened(i*0.07))
		"royal_fusion":
			_rug(Vector2(0,0.47),Vector2(1.91,4.45),Color("#4e696c"))
			_solid(Vector3(0,0.48,-2.57),Vector3(2.44,0.94,1.15),"stone",STONE_COLOR)
			_tile(Vector3(0,0.98,-2.57),Vector3(2.61,0.15,1.23),"stone",Color("#d2c4a6"))
			var relic := PrismMesh.new()
			relic.size=Vector3(0.57,0.91,0.57)
			var jewel := _mesh(relic,Vector3(0,1.48,-2.57),"",Color("#61af9d"))
			jewel.rotation.y=0.42
			for side in [-1.0,1.0]:
				_room_lamp(Vector3(side*0.87,1.10,-2.57))
				_stained_window(Vector3(side*1.91,1.54,-3.60))
		"royal_archive":
			_rug(Vector2(0,0.53),Vector2(1.75,4.65),Color("#6c535d"))
			for x in [-2.47,0.0,2.47]:
				_shelf(x,-3.20)
			_table(Vector3(-0.93,0,-1.49),Vector2(1.89,0.81))
			_desk_book(Vector3(-1.20,0.76,-1.48),Color("#586e7d"))
			_desk_book(Vector3(-0.53,0.76,-1.53),Color("#98594c"))
			_bench(Vector3(2.20,0,-0.19),1.45)
			_bench(Vector3(2.31,0,1.45),1.50)
	_interior_details()
	_inward_front()



func _rug(at: Vector2, size: Vector2, tint: Color) -> void:
	_tile(Vector3(at.x, 0.013, at.y), Vector3(size.x, 0.025, size.y), "cloth", tint)
	for side in [-1.0, 1.0]:
		_tile(Vector3(at.x + side * (size.x * 0.5 - 0.10), 0.029, at.y), Vector3(0.058, 0.005, size.y - 0.17), "", Color("#dfb879"))
		_tile(Vector3(at.x, 0.029, at.y + side * (size.y * 0.5 - 0.10)), Vector3(size.x - 0.17, 0.005, 0.058), "", Color("#dfb879"))
	for x in range(-1, 2):
		var weave := _tile(Vector3(at.x + x * size.x * 0.23, 0.034, at.y), Vector3(0.23, 0.005, 0.23), "", tint.lightened(0.25))
		weave.rotation.y = PI * 0.25


func _bench(p: Vector3, width: float) -> void:
	var marks := [get_child_count(), footprints.size()]
	_bench_full(p, width)
	_shrink(marks, p, 0.76)


func _bench_full(p: Vector3, width: float) -> void:
	_solid(p + Vector3.UP * 0.31, Vector3(width, 0.12, 0.44), "wood", WOOD_COLOR)
	for side in [-1.0, 1.0]:
		_tile(p + Vector3(side * (width * 0.5 - 0.13), 0.17, 0.02), Vector3(0.14, 0.34, 0.32), "wood", BINDING)
	_tile(p + Vector3(0, 0.57, 0.18), Vector3(width, 0.23, 0.09), "wood", WOOD_COLOR)


func _table(p: Vector3, size: Vector2) -> void:
	var marks := [get_child_count(), footprints.size()]
	_table_full(p, size)
	_shrink(marks, p, 0.76)


func _table_full(p: Vector3, size: Vector2) -> void:
	_solid(p + Vector3.UP * 0.71, Vector3(size.x, 0.14, size.y), "wood", WOOD_COLOR)
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			_tile(p + Vector3(x * (size.x * 0.5 - 0.09), 0.31, z * (size.y * 0.5 - 0.08)), Vector3(0.12, 0.64, 0.13), "wood", BINDING)


func _desk_book(p: Vector3, cover: Color) -> void:
	var book := _tile(p, Vector3(0.34, 0.07, 0.25), "cloth", cover)
	book.rotation.y = -0.22
	_tile(p + Vector3(0, 0.016, 0.12), Vector3(0.29, 0.035, 0.04), "", PLASTER_COLOR)


func _shelf(x: float, z: float) -> void:
	var marks := [get_child_count(), footprints.size()]
	_shelf_full(x, z)
	_shrink(marks, Vector3(x, 0, z), 0.76)


func _shelf_full(x: float, z: float) -> void:
	var p := Vector3(x, 0, z)
	_solid(p + Vector3.UP * 0.82, Vector3(1.06, 1.64, 0.45), "wood", BINDING)
	for row in 3:
		_tile(p + Vector3(0, 0.39 + row * 0.45, 0.24), Vector3(1.14, 0.085, 0.21), "wood", WOOD_COLOR)
		for column in range(1, 6):
			var color := Color("#71536e").lerp(Color("#d4a066"), float((row * 3 + column) % 6) / 5.0)
			_tile(p + Vector3(-0.49 + column * 0.15, 0.57 + row * 0.45, 0.27), Vector3(0.13, 0.27 + float(column % 3) * 0.036, 0.15), "cloth", color)


func _bed(at: Vector2, tint: Color) -> void:
	var marks := [get_child_count(), footprints.size()]
	_bed_full(at, tint)
	_shrink(marks, Vector3(at.x, 0, at.y), 0.76)


func _bed_full(at: Vector2, tint: Color) -> void:
	var p := Vector3(at.x, 0, at.y)
	_solid(p + Vector3.UP * 0.27, Vector3(1.03, 0.54, 1.61), "wood", WOOD_COLOR)
	_tile(p + Vector3.UP * 0.55, Vector3(1.03, 0.17, 1.62), "cloth", tint)
	_tile(p + Vector3(0, 0.67, -0.51), Vector3(0.67, 0.13, 0.39), "cloth", PLASTER_COLOR)
	_tile(p + Vector3(0, 0.54, -0.81), Vector3(1.10, 0.9, 0.13), "wood", BINDING)


func _crate(p: Vector3, size: float) -> void:
	_solid(p + Vector3.UP * size * 0.5, Vector3.ONE * size, "wood", WOOD_COLOR)
	for side in [-1.0, 1.0]:
		_tile(p + Vector3(side * (size * 0.5 - 0.068), size * 0.50, size * 0.5 + 0.015), Vector3(0.10, size * 0.9, 0.069), "wood", BINDING)


func _window(p: Vector3, color: Color) -> void:
	_tile(p + Vector3(0, -0.50, 0.08), Vector3(0.88, 0.10, 0.24), "stone", STONE_COLOR)
	_tile(p + Vector3(0, 0.51, 0.05), Vector3(0.86, 0.13, 0.16), "wood", WOOD_COLOR)
	for side in [-1.0, 1.0]:
		_tile(p + Vector3(side * 0.47, 0, 0.04), Vector3(0.22, 0.84, 0.07), "wood", Color("#5f8a72"))
		for y in [-0.24, 0.24]:
			_tile(p + Vector3(side * 0.47, y, 0.085), Vector3(0.23, 0.07, 0.03), "wood", BINDING)
	_tile(p, Vector3(0.70, 0.88, 0.12), "wood", BINDING)
	_tile(p + Vector3(0, 0, 0.075), Vector3(0.56, 0.71, 0.032), "", color)
	_tile(p + Vector3(0, 0.035, 0.105), Vector3(0.53, 0.046, 0.033), "wood", BINDING)
	_tile(p + Vector3(0, 0, 0.105), Vector3(0.045, 0.70, 0.032), "wood", BINDING)


func _door_lamp(p: Vector3) -> void:
	_tile(p, Vector3(0.13, 0.20, 0.15), "", Color("#efbf6b"))
	for side in [-1.0, 1.0]:
		_tile(p + Vector3(0, side * 0.11, 0), Vector3(0.21, 0.052, 0.22), "wood", BINDING)


func _room_lamp(p: Vector3) -> void:
	_door_lamp(p)
	var light := OmniLight3D.new()
	light.position = p + Vector3(0, 0.12, 0.28)
	light.light_color = Color("#ffc88a")
	light.light_energy = 0.68
	light.omni_range = 5.6
	add_child(light)


func _solid(at: Vector3, dimensions: Vector3, style: String, tint: Color) -> void:
	_tile(at, dimensions, style, tint)
	var plane_size := Vector2(dimensions.x, dimensions.z)
	footprints.append(Rect2(Vector2(at.x, at.z) - plane_size * 0.5, plane_size))
	camera_boxes.append(AABB(at - dimensions * 0.5, dimensions))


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
	for id: String in Town.BUILDINGS:
		var lot: Dictionary = Town.BUILDINGS[id]
		var half: Vector2 = lot["size"] * 0.5
		for index in 26:
			var side := -1.0 if index % 2 == 0 else 1.0
			var offset := Vector2(side * random.randf_range(1.0, half.x + 0.3), half.y + random.randf_range(0.15, 0.55))
			if index % 3 == 0:
				offset = Vector2(side * (half.x + random.randf_range(0.2, 0.55)), random.randf_range(-half.y, half.y))
			_flower_clump(_ground(lot["at"] + offset), random)


func _flower_clump(at: Vector3, random: RandomNumberGenerator) -> void:
	var petals: Color = [Color("#fff3cf"), Color("#f2b63c"), Color("#e8706a"), Color("#a98ad8")][random.randi() % 4]
	for index in 4:
		var bush := SphereMesh.new()
		bush.radius = random.randf_range(0.11, 0.19)
		bush.height = bush.radius * 1.5
		bush.radial_segments = 8
		bush.rings = 4
		var spot := at + Vector3(random.randf_range(-0.2, 0.2), 0.07, random.randf_range(-0.2, 0.2))
		_mesh(bush, spot, "", Color("#4f8a32").lightened(random.randf() * 0.15))
		var bloom := _tile(spot + Vector3(0, bush.radius * 0.78, 0), Vector3(0.09, 0.05, 0.09), "", petals)
		bloom.rotation.y = random.randf() * TAU


func _barrel(at: Vector3) -> void:
	var body := CylinderMesh.new()
	body.top_radius = 0.27
	body.bottom_radius = 0.27
	body.height = 0.72
	body.radial_segments = 12
	_mesh(body, at + Vector3.UP * 0.36, "wood", WOOD_COLOR.lightened(0.2))
	for y in [0.16, 0.56]:
		var band := CylinderMesh.new()
		band.top_radius = 0.29
		band.bottom_radius = 0.29
		band.height = 0.07
		band.radial_segments = 12
		_mesh(band, at + Vector3.UP * y, "", BINDING)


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


func _cylinder(at: Vector3, top: float, bottom: float, high: float, style: String, tint: Color) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.top_radius = top
	shape.bottom_radius = bottom
	shape.height = high
	shape.radial_segments = 16
	return _mesh(shape, at, style, tint)


func _pot(at: Vector3) -> void:
	var belly := SphereMesh.new()
	belly.radius = 0.24
	belly.height = 0.44
	_mesh(belly, at + Vector3.UP * 0.22, "plaster", Color("#b9653c"))
	_cylinder(at + Vector3.UP * 0.47, 0.15, 0.11, 0.12, "plaster", Color("#b9653c"))
	_cylinder(at + Vector3.UP * 0.54, 0.17, 0.17, 0.04, "", Color("#7d3f25"))
	footprints.append(Rect2(Vector2(at.x, at.z) - Vector2.ONE * 0.22, Vector2.ONE * 0.44))


func _room_barrel(at: Vector3) -> void:
	_cylinder(at + Vector3.UP * 0.20, 0.31, 0.25, 0.40, "wood", WOOD_COLOR.lightened(0.2))
	_cylinder(at + Vector3.UP * 0.60, 0.25, 0.31, 0.40, "wood", WOOD_COLOR.lightened(0.2))
	for y in [0.08, 0.40, 0.73]:
		_cylinder(at + Vector3.UP * y, 0.31 if y == 0.40 else 0.28, 0.31 if y == 0.40 else 0.28, 0.06, "", Color("#4a4038"))
	footprints.append(Rect2(Vector2(at.x, at.z) - Vector2.ONE * 0.31, Vector2.ONE * 0.62))


func _fireplace(at: Vector3) -> void:
	# Stands against the east wall, opening toward the room.
	for z in [-0.55, 0.55]:
		_tile(at + Vector3(0, 0.55, z), Vector3(0.42, 1.10, 0.28), "stone", STONE_COLOR)
	_tile(at + Vector3(-0.05, 1.18, 0), Vector3(0.55, 0.18, 1.55), "wood", BINDING)
	_tile(at + Vector3(0.08, 1.75, 0), Vector3(0.30, 0.98, 1.02), "stone", STONE_COLOR.darkened(0.08))
	_tile(at + Vector3(0.17, 0.55, 0), Vector3(0.05, 0.98, 0.84), "", Color("#271a16"))
	for i in 5:
		var flame := _cylinder(at + Vector3(-0.02, 0.27 + 0.04 * (i % 2), -0.26 + i * 0.13), 0.0, 0.09, 0.34, "", Color("#ffb13b"))
		var glow := StandardMaterial3D.new()
		glow.albedo_color = Color("#ffb13b")
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		flame.material_override = glow
	var light := OmniLight3D.new()
	light.position = at + Vector3(-0.45, 0.55, 0)
	light.light_color = Color("#ff9d4d")
	light.light_energy = 0.9
	light.omni_range = 4.0
	add_child(light)
	footprints.append(Rect2(Vector2(at.x - 0.3, at.z - 0.78), Vector2(0.55, 1.56)))


func _interior_details() -> void:
	var lot: Dictionary = Town.City.data(room_id)
	var style: String = lot.get("style", "")
	# Plank seams or flagstones, skirting and ceiling posts.
	var stony := style in ["palace", "grandhall", "wing", "shrine", "archive"] or room_id == "church"
	for i in range(-6, 7):
		_tile(Vector3(i * 0.58, 0.003, 0), Vector3(0.018, 0.004, 7.5), "", Color("#6a4a34") if not stony else Color("#9d8b6c"))
	if stony:
		for i in range(-6, 7):
			_tile(Vector3(0, 0.004, i * 0.58), Vector3(7.4, 0.004, 0.018), "", Color("#9d8b6c"))
	for side in [-1.0, 1.0]:
		for z in [-2.1, -0.3, 1.5]:
			_tile(Vector3(side * 3.55, 1.05, z), Vector3(0.14, 2.10, 0.18), "wood", BINDING)
	if style in ["house", "rowhouse"]:
		_furnish_home(absi(hash(room_id)))
	elif style == "wing":
		_furnish_hall()
	elif style == "palace":
		_furnish_throne()
	elif style == "grandhall":
		_columns(Color("#9a3440"))
	if style not in ["palace", "grandhall", "wing", "shrine"] and room_id != "church":
		_fireplace(Vector3(3.36, 0, -0.75))


func _furnish_home(variant: int) -> void:
	var tint: Color = [Color("#9b5f59"), Color("#56759a"), Color("#6f8a54"), Color("#86698f")][variant % 4]
	var flip := -1.0 if variant % 2 == 0 else 1.0
	_rug(Vector2(0, 0.55), Vector2(2.1 + 0.3 * (variant % 3), 2.9), tint.darkened(0.15))
	_bed(Vector2(-2.68, -2.58), tint)
	if variant % 3 == 0:
		_bed(Vector2(-2.68, -0.72), tint)
	else:
		_shelf(-2.75, -0.55)
	_shelf(2.55, -3.18)
	_table(Vector3(flip * 1.25, 0, -0.45), Vector2(1.35, 0.85))
	_bench(Vector3(flip * 1.25, 0, 0.35), 1.15)
	_cylinder(Vector3(flip * 1.25, 0.86, -0.45), 0.09, 0.12, 0.17, "plaster", Color("#d9d0b4"))
	_cylinder(Vector3(flip * 1.6, 0.81, -0.4), 0.14, 0.11, 0.08, "wood", WOOD_COLOR)


func _columns(cloth: Color) -> void:
	_rug(Vector2(0, 0.35), Vector2(1.5, 6.2), cloth)
	for side in [-1.0, 1.0]:
		for z in [-1.6, 0.9]:
			var base := Vector3(side * 2.15, 0, z)
			_cylinder(base + Vector3.UP * 1.15, 0.20, 0.23, 2.30, "stone", STONE_COLOR.lightened(0.15))
			for y in [0.10, 2.28]:
				_tile(base + Vector3.UP * y, Vector3(0.62, 0.20, 0.62), "stone", STONE_COLOR)
			footprints.append(Rect2(Vector2(base.x, base.z) - Vector2.ONE * 0.31, Vector2.ONE * 0.62))
		_tile(Vector3(side * 1.95, 1.55, -3.55), Vector3(0.70, 1.45, 0.05), "cloth", cloth)
		_tile(Vector3(side * 1.95, 1.70, -3.51), Vector3(0.30, 0.30, 0.03), "", Color("#e0b85a"))


func _furnish_hall() -> void:
	_columns(Color("#3f5f8c"))
	_table(Vector3(0, 0, -2.3), Vector2(1.9, 0.9))
	_desk_book(Vector3(0.3, 0.82, -2.3), Color("#864947"))
	for side in [-1.0, 1.0]:
		_shelf(side * 2.9, -3.18)
		_room_lamp(Vector3(side * 3.35, 1.5, 0.0))


func _furnish_throne() -> void:
	_columns(Color("#9a3440"))
	var gold := Color("#e0b85a")
	_tile(Vector3(0, 0.07, -2.85), Vector3(2.5, 0.14, 1.5), "stone", STONE_COLOR)
	_solid(Vector3(0, 0.52, -2.95), Vector3(0.82, 0.76, 0.70), "cloth", Color("#9a3440"))
	_tile(Vector3(0, 1.40, -3.28), Vector3(0.95, 1.45, 0.14), "", gold)
	_tile(Vector3(0, 1.35, -3.19), Vector3(0.66, 1.05, 0.04), "cloth", Color("#9a3440"))
	for side in [-1.0, 1.0]:
		_tile(Vector3(side * 0.48, 0.98, -2.9), Vector3(0.16, 0.14, 0.70), "", gold)
		_room_lamp(Vector3(side * 1.25, 1.15, -3.2))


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
			for i in 5:
				var dye: Color = [Color("#b8485a"), Color("#e0a23c"), Color("#4f7fa8"), Color("#6f9a54"), Color("#8a619c")][i]
				_tile(p + Vector3(half.x + 0.55, 1.15, -1.2 + i * 0.55), Vector3(0.05, 1.0, 0.42), "cloth", dye)
			_tile(p + Vector3(half.x + 0.55, 1.70, -0.1), Vector3(0.08, 0.08, 3.0), "wood", BINDING)
		"farmer":
			for i in 3:
				var bale := _cylinder(p + Vector3(half.x + 0.55, 0.33 + (0.52 if i == 2 else 0.0), -0.7 + (i if i < 2 else 0.5) * 0.72), 0.34, 0.34, 0.75, "wood", Color("#f0c75a"))
				bale.rotation.z = PI * 0.5
				for tie in [-0.2, 0.2]:
					var band := _cylinder(bale.position + Vector3(tie, 0, 0), 0.352, 0.352, 0.05, "", Color("#8a5a2c"))
					band.rotation.z = PI * 0.5
		"keeper":
			for i in 8:
				var ivy := _tile(p + Vector3(-half.x - 0.03, 0.4 + (i % 4) * 0.45, -1.4 + i * 0.36), Vector3(0.10, 0.55, 0.48), "", Color("#4f7f35").lightened(0.05 * (i % 3)))
				ivy.rotation.x = i * 0.7
		"church":
			for side in [-1.0, 1.0]:
				_tile(front + Vector3(side * 1.9, 0.9, 0.22), Vector3(0.45, 1.8, 0.55), "stone", STONE_COLOR)


# Pulls one piece of furniture in toward its own centre, with its collision.
func _shrink(marks: Array, center: Vector3, factor: float) -> void:
	# Only indoor furniture was oversized.
	if ground_height.is_valid():
		return
	for index in range(marks[0], get_child_count()):
		var piece := get_child(index) as Node3D
		piece.position = Vector3(center.x + (piece.position.x - center.x) * factor, piece.position.y, center.z + (piece.position.z - center.z) * factor)
		piece.scale *= Vector3(factor, 1.0, factor)
	for index in range(marks[1], footprints.size()):
		var box: Rect2 = footprints[index]
		var middle := Vector2(center.x, center.z) + (box.get_center() - Vector2(center.x, center.z)) * factor
		footprints[index] = Rect2(middle - box.size * factor * 0.5, box.size * factor)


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



# A front wall that only shows to a camera standing inside the room.
func _inward_front() -> void:
	for panel: Array in [[-2.19, 1.2, 3.1, 2.4], [2.19, 1.2, 3.1, 2.4], [0.0, 2.15, 1.3, 0.5]]:
		var shape := QuadMesh.new()
		shape.size = Vector2(panel[2], panel[3])
		var wall := _mesh(shape, Vector3(panel[0], panel[1], 3.84), "plaster", PLASTER_COLOR)
		wall.rotation.y = PI
		wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
