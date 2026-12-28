extends RefCounted
## The keep's two-storey arrival hall. Positions use castle plan coordinates.

const RoyalProps := preload("res://scripts/trail/royal_props.gd")
const CastleWindows := preload("res://scripts/trail/castle_windows.gd")
const Flowers := preload("res://scripts/trail/flower_geometry.gd")
const FLOOR_SHADER := preload("res://scripts/trail/grandia_hall_floor.gdshader")
const RUNNER_SHADER := preload("res://scripts/trail/grandia_hall_runner.gdshader")
const MARBLE := preload("res://assets/town/marble.webp")
const STONE := preload("res://assets/town/castle_wall.webp")
const WOOD := preload("res://assets/town/wood.webp")
const WEST_WALL := -9.44
const WEST_END := -1.52
const AXIS := 6.55
const FRONT_RUNNER := 3.46
const RUNNER_WIDTH := 2.88
const WINDOW_WALL := 10.48
const WINDOW_FIRST := -9.16
const WINDOW_SPACING := 3.58
const WINDOW_FOOT := 0.58
const WINDOW_HEIGHT := 3.86
const HALL_BLUE := Color("#22446b")

var floor_paint := ShaderMaterial.new()
var runner_paint := ShaderMaterial.new()
var limestone := StandardMaterial3D.new()
var heartwood := StandardMaterial3D.new()
var _windows := CastleWindows.new(false, true)
var _balusters: Array[Transform3D] = []
var _stonework: SurfaceTool
var _arches: SurfaceTool


func _init() -> void:
	floor_paint.shader = FLOOR_SHADER
	floor_paint.set_shader_parameter("marble", MARBLE)
	runner_paint.shader = RUNNER_SHADER
	limestone.albedo_texture = STONE
	limestone.albedo_color = Color("#e9cfad")
	limestone.roughness = 0.83
	limestone.uv1_triplanar = true
	limestone.uv1_world_triplanar = true
	limestone.uv1_scale = Vector3.ONE * 0.36
	heartwood.albedo_texture = WOOD
	heartwood.albedo_color = Color("#b08055")
	heartwood.roughness = 0.69
	heartwood.uv1_triplanar = true
	heartwood.uv1_world_triplanar = true
	heartwood.uv1_scale = Vector3.ONE * 0.54


func set_light(day: float, sun_color: Color, sun: Vector3) -> void:
	floor_paint.set_shader_parameter("daylight", day)
	floor_paint.set_shader_parameter("sun_glow", sun_color)
	floor_paint.set_shader_parameter("sunward", sun)
	_windows.set_daylight(day)


func ground_floor(room: Node3D) -> void:
	var plan: Rect2 = room.floor_rect(0)
	var cut := Rect2(plan.position.x, WEST_END, WEST_WALL - plan.position.x, plan.end.y - WEST_END)
	var openings: Array[Rect2] = [cut]
	room._floor_camera_bounds(0, plan, openings)
	room._block(0, cut.get_center(), cut.size)
	for panel: Rect2 in [
		Rect2(plan.position, Vector2(plan.size.x, WEST_END - plan.position.y)),
		Rect2(WEST_WALL, WEST_END, plan.end.x - WEST_WALL, plan.end.y - WEST_END),
	]:
		var middle := panel.get_center()
		room._box(0, Vector3(middle.x, -0.10, middle.y), Vector3(panel.size.x, 0.20, panel.size.y), "hall_flags")


func build(room: Node3D, gate_plane: float, gate_edge: float) -> void:
	_stonework = SurfaceTool.new()
	_stonework.begin(Mesh.PRIMITIVE_TRIANGLES)
	_stonework.set_material(limestone)
	_arches = SurfaceTool.new()
	_arches.begin(Mesh.PRIMITIVE_TRIANGLES)
	_arches.set_material(limestone)
	_ground_arcades(room)
	_west_loggia(room)
	_south_outlook(room, gate_plane, gate_edge)
	_clerestory(room)
	_gallery_edges(room)
	_coffered_roof(room)
	_furnish(room)
	_add_mesh(room.levels[0], "CarvedHallArches", _arches.commit(), true)
	_add_mesh(room.levels[0], "HallArchSpandrels", _stonework.commit(), true)
	RoyalProps.batch(room.levels[0], "HallBaluster", _balusters)
	_windows.finish(room.levels[1])


func _ground_arcades(room: Node3D) -> void:
	const BAY := 3.58
	const FIRST := -15.49
	for side: float in [-1.0, 1.0]:
		var x := side * AXIS
		for k in 5:
			var z := FIRST + BAY * k
			_pier(room, 0, Vector2(x, z), 0.68, room.h)
			if k < 4:
				var at := Vector3(x, 0, z + BAY * 0.5)
				_opening(room, at, Vector3.BACK, Vector3.RIGHT, 1.40, 2.68, 1.03, room.h, 0.31, 0.235)
				room._bound(0, at + Vector3.UP * 4.36, Vector3(0.67, 1.28, 2.82))
		room._box(0, Vector3(x, 4.86, FIRST + 2.0 * BAY), Vector3(0.98, 0.18, 4.0 * BAY + 0.82), "hall_stone")
		room._box(0, Vector3(x, 4.68, FIRST + 2.0 * BAY), Vector3(0.88, 0.15, 4.0 * BAY + 0.74), "hall_stone")
		for z: float in [-11.91, -4.75]:
			room._lantern(0, Vector3(x - side * 0.37, 2.50, z), -side * PI * 0.5, 1.50)


func _pier(room: Node3D, i: int, at: Vector2, width: float, height: float) -> void:
	var p := Vector3(at.x, 0, at.y)
	room._solid_box(i, p + Vector3.UP * height * 0.5, Vector3(width, height, width), "hall_stone")
	room._solid_box(i, p + Vector3.UP * 0.13, Vector3(width + 0.30, 0.26, width + 0.30), "hall_stone")
	room._box(i, p + Vector3.UP * 0.31, Vector3(width + 0.16, 0.14, width + 0.16), "hall_stone")
	room._box(i, p + Vector3.UP * (height - 0.19), Vector3(width + 0.24, 0.18, width + 0.24), "hall_stone")


func _west_loggia(room: Node3D) -> void:
	var front: float = room.floors[0][2]
	var z := (WEST_END + front) * 0.5
	var at := Vector3(WEST_WALL, 0, z)
	const OPENING := 1.77
	var between := (front - WEST_END) * 0.5
	for side: float in [-1.0, 1.0]:
		var centre := at + Vector3(0, room.h * 0.5, side * (OPENING + between) * 0.5)
		room._solid_box(0, centre, Vector3(0.70, room.h, between - OPENING), "hall_stone")
	_opening(room, at, Vector3.BACK, Vector3.RIGHT, OPENING, 2.81, 1.48, room.h, 0.41, 0.26)
	room._bound(0, at + Vector3.UP * 4.57, Vector3(0.83, 0.86, 3.54))
	_rail(room, 0, Vector3(WEST_WALL + 0.13, 0, z), Vector3.BACK, OPENING * 2.0 + 0.12, true)
	for edge: float in [WEST_END + 0.29, front - 0.33]:
		room._box(1, Vector3(WEST_WALL - 1.94, -0.62, edge), Vector3(4.40, 0.48, 0.43), "hall_wood")
		room._box(1, Vector3(WEST_WALL - 0.95, -0.94, edge), Vector3(2.55, 0.37, 0.38), "hall_wood")
	var side_span: float = room.floors[0][0] + WEST_WALL
	room._solid_box(0, Vector3(WEST_WALL - side_span * 0.5, room.h * 0.5, WEST_END), Vector3(side_span, room.h, 0.36), "wall")
	room._window_light(0, Vector3(WEST_WALL + 0.53, 2.72, z), Vector3.RIGHT, 8.7)


func _south_outlook(room: Node3D, wall_z: float, door_edge: float) -> void:
	const CENTRE := -6.12
	const SPAN := 1.72
	for part: Vector2 in [Vector2(WEST_WALL, CENTRE - SPAN), Vector2(CENTRE + SPAN, -door_edge)]:
		room._solid_box(0, Vector3((part.x + part.y) * 0.5, room.h * 0.5, wall_z),
			Vector3(part.y - part.x, room.h, 0.51), "hall_stone")
	var aperture := Vector3(CENTRE, 0, wall_z)
	_opening(room, aperture, Vector3.RIGHT, Vector3.BACK, SPAN, 2.76, 1.42, room.h, 0.27, 0.23)
	room._bound(0, aperture + Vector3.UP * 4.60, Vector3(SPAN * 2.0, 0.80, 0.59))
	_rail(room, 0, Vector3(CENTRE, 0, wall_z - 0.49), Vector3.RIGHT, SPAN * 2.0 + 0.07, true)
	room._window_light(0, Vector3(CENTRE, 2.89, wall_z - 0.58), Vector3.FORWARD, 13.8)


func _clerestory(room: Node3D) -> void:
	const HALF := 1.23
	var extent := WINDOW_SPACING * 3.0
	var start := WINDOW_FIRST - WINDOW_SPACING * 0.5
	for side: float in [-1.0, 1.0]:
		var x := side * WINDOW_WALL
		var normal := Vector3.RIGHT * -side
		for column in 4:
			_pier(room, 1, Vector2(x, start + column * WINDOW_SPACING), 0.89, room.h)
		room._solid_box(1, Vector3(x, WINDOW_FOOT * 0.50, start + extent * 0.5), Vector3(0.40, WINDOW_FOOT, extent), "hall_stone")
		for index in 3:
			var z := WINDOW_FIRST + index * WINDOW_SPACING
			var p := Vector3(x, room.h + WINDOW_FOOT, z)
			_opening(room, p, Vector3.BACK, Vector3.RIGHT, HALF, 2.49, 1.25, room.h - WINDOW_FOOT, 0.36, 0.18)
			var window_at := Vector3(x + normal.x * 0.08, WINDOW_FOOT, z)
			_windows.add_opening(window_at + Vector3.UP * room.h, Vector2(2.47, WINDOW_HEIGHT), -side * PI * 0.5, 0.95)
			room._block(1, Vector2(x, z), Vector2(0.40, WINDOW_SPACING - 0.76))
			room._bound(1, window_at + Vector3.UP * (WINDOW_HEIGHT * 0.5), Vector3(0.40, WINDOW_HEIGHT, WINDOW_SPACING - 0.78))
		room._lantern(1, Vector3(x + normal.x * 0.51, 2.41, start + WINDOW_SPACING), -side * PI * 0.5, 1.54)
		room._window_light(1, Vector3(side * (AXIS + 0.43), 1.42, WINDOW_FIRST + WINDOW_SPACING), normal, 22.0)


func _gallery_edges(room: Node3D) -> void:
	var hole: Rect2 = room.atrium
	var stair: Rect2 = room.stair_rect(0)
	for side: float in [-1.0, 1.0]:
		var x := AXIS * side
		_rail(room, 1, Vector3(x, 0, hole.get_center().y), Vector3.BACK, hole.size.y)
		var rear_edge := (AXIS + stair.size.x * 0.5) * 0.5
		_rail(room, 1, Vector3(side * rear_edge, 0, hole.position.y + 0.09), Vector3.RIGHT, AXIS - stair.size.x * 0.5)
		_rail(room, 1, Vector3(side * stair.size.x * 0.5, 0, stair.get_center().y), Vector3.BACK, stair.size.y - 0.25)
		room._box(1, Vector3(x + side * 0.22, -0.31, hole.get_center().y), Vector3(0.56, 0.30, hole.size.y), "hall_stone")
	_rail(room, 1, Vector3(0, 0, hole.end.y + 0.08), Vector3.RIGHT, AXIS * 2.0)
	room._block(1, hole.get_center(), hole.size - Vector2(0, 0.035))


func _rail(room: Node3D, i: int, at: Vector3, axis: Vector3, width: float, on_floor := false) -> void:
	var across := Vector3(absf(axis.z), 0, absf(axis.x))
	var foot := axis * width + across * 0.23
	room._box(i, at + Vector3.UP * 0.063, foot + Vector3.UP * 0.125, "hall_stone")
	room._box(i, at + Vector3.UP * 0.82, axis * (width + 0.14) + across * 0.27 + Vector3.UP * 0.112, "hall_wood")
	room._box(i, at + Vector3.UP * 0.761, axis * width + across * 0.23 + Vector3.UP * 0.060, "hall_wood")
	var count := maxi(2, ceili(width / 0.48))
	for j in count:
		var p := at + axis * (width * ((j + 0.5) / count - 0.5))
		_balusters.append(Transform3D(Basis.IDENTITY, p + Vector3.UP * (i * room.h + 0.10)))
	if on_floor:
		room._block(i, Vector2(at.x, at.z), Vector2(foot.x, foot.z))
	room._bound(i, at + Vector3.UP * 0.45, foot + Vector3.UP * 0.90)


func _coffered_roof(room: Node3D) -> void:
	var ceiling: float = room.h
	room._box(1, Vector3(0, ceiling - 0.285, -7.25), Vector3(21.5, 0.16, 19.5), "hall_wood")
	for x: float in [-6.57, -3.34, 0.0, 3.34, 6.57]:
		room._box(1, Vector3(x, ceiling - 0.47, -6.51), Vector3(0.22, 0.32, 14.5), "hall_wood")
		room._box(1, Vector3(x + 0.09, ceiling - 0.59, -6.51), Vector3(0.12, 0.11, 14.5), "hall_wood")
	for index in 5:
		var z := -14.53 + index * 3.58
		room._box(1, Vector3(0, ceiling - 0.44, z), Vector3(19.8, 0.27, 0.20), "hall_wood")
		room._box(1, Vector3(0, ceiling - 0.57, z), Vector3(19.8, 0.11, 0.29), "hall_wood")
		if index in [1, 3, 4]:
			for side: float in [-1.0, 1.0]:
				room._box(1, Vector3(side * 10.09, 3.97, z), Vector3(1.18, 0.24, 0.66), "hall_stone")
				room._box(1, Vector3(side * 10.16, 3.80, z), Vector3(0.82, 0.21, 0.56), "hall_stone")
			_opening(room, Vector3(0, ceiling, z), Vector3.RIGHT, Vector3.BACK, 9.52, 3.98, 0.54, 4.74, 0.26, 0.13, false)
	for x: float in [-5.0, -1.66, 1.66, 5.0]:
		for i in 4:
			var z := -11.89 + i * 3.58
			room._box(1, Vector3(x, ceiling - 0.42, z), Vector3(2.96, 0.135, 3.21), "hall_wood")
			room._box(1, Vector3(x, ceiling - 0.51, z), Vector3(2.38, 0.085, 2.60), "hall_wood")
	var anchor := ceiling * 2.0 - 0.68
	room._box(1, Vector3(0, anchor - ceiling + 0.13, -3.04), Vector3(1.42, 0.24, 1.42), "hall_wood")
	var lamp := RoyalProps.chandelier(room.levels[1], Vector3(0, 6.50, -3.04), anchor, 1.84, 1.30)
	lamp.omni_range = 20.0
	room._lit(lamp)


func _furnish(room: Node3D) -> void:
	for x: float in [-3.77, 3.77]:
		_vase(room, Vector3(x, 0, -2.72), 0.91, 0)
	for x: float in [-4.67, 4.67]:
		_vase(room, Vector3(x, room.h, -19.08), 0.72, 1)
	for side: float in [-1.0, 1.0]:
		for z: float in [-11.90, -4.75]:
			room._wall_dressing.banner(room.levels[0], Vector3(side * AXIS, 4.57, z + 0.39), 1.10, 2.14, HALL_BLUE)
		room._wall_dressing.banner(room.levels[1], Vector3(side * 3.2, 9.14, -19.73), 1.08, 2.25, HALL_BLUE)
		room._lantern(1, Vector3(side * 2.25, 2.82, -19.79), 0.0, 1.9)
	room._wall_dressing.banner(room.levels[1], Vector3(0, 9.33, -19.73), 1.52, 2.58, HALL_BLUE)
	room._hearth(0, Vector3(-12.86, 0, WEST_END - 0.19), PI, 0.95)
	room._lantern(0, Vector3(-15.10, 2.5, WEST_END - 0.19), PI, 1.52)
	room._lantern(0, Vector3(-10.69, 2.5, WEST_END - 0.19), PI, 1.27)
	var rug := SurfaceTool.new()
	rug.begin(Mesh.PRIMITIVE_TRIANGLES)
	rug.set_material(runner_paint)
	var stair: Rect2 = room.stair_rect(0)
	var front := Vector3(-RUNNER_WIDTH * 0.5, 0.019, FRONT_RUNNER)
	var lower := Vector3(front.x, front.y, stair.end.y + 0.013)
	room._runner_strip(rug, front, lower, RUNNER_WIDTH, 0.0, front.z - lower.z, Vector3.UP, true)
	_add_mesh(room.levels[0], "EmbroideredEntranceRunner", rug.commit(), false)


func _vase(room: Node3D, at: Vector3, size: float, floor: int) -> void:
	RoyalProps.place(room.levels[floor], "GrandiaFlowerVase", at, Vector3.ONE * size)
	for j in 5:
		var angle := j * TAU / 5.0
		var radial := Vector3(cos(angle), 0, sin(angle))
		var blossom := MeshInstance3D.new()
		blossom.mesh = Flowers.get_mesh(j % 2)
		blossom.position = at + Vector3.UP * (size * 0.86) + radial * size * 0.114
		blossom.scale = Vector3.ONE * (0.80 + 0.066 * j) * size
		blossom.rotation.y = angle
		blossom.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		room.levels[floor].add_child(blossom)
	var column := Vector3(0.875, 0.92, 0.875) * size
	room._block(floor, Vector2(at.x, at.z), Vector2(column.x, column.z))
	room._bound(floor, Vector3(at.x, column.y * 0.5, at.z), column)


# Recessed stone arch ring and the surrounding spandrel, with a clear opening below.
func _opening(room: Node3D, origin: Vector3, axis: Vector3, normal: Vector3, radius: float,
		spring: float, rise: float, top: float, depth: float, rim: float, close_top := true) -> void:
	for index in 17:
		var a := PI * index / 17.0
		var b := PI * (index + 1) / 17.0
		var in_a := _arch_point(origin, axis, a + 0.0035, radius, spring, rise)
		var in_b := _arch_point(origin, axis, b - 0.0035, radius, spring, rise)
		var out_a := _arch_point(origin, axis, a + 0.0035, radius + rim, spring, rise + rim)
		var out_b := _arch_point(origin, axis, b - 0.0035, radius + rim, spring, rise + rim)
		var relief := 0.062 if index == 8 else 0.029 + (index % 3) * 0.007
		var ledge := normal * (depth + relief)
		_face_quad(room, _arches, in_a + ledge, out_a + ledge, out_b + ledge, in_b + ledge, normal)
		_face_quad(room, _arches, in_a - ledge, out_a - ledge, out_b - ledge, in_b - ledge, -normal)
		var inward := -(axis * cos((a + b) * 0.5) + Vector3.UP * sin((a + b) * 0.5)).normalized()
		_face_quad(room, _arches, in_a + ledge, in_a - ledge, in_b - ledge, in_b + ledge, inward)
		var cut := (in_b - in_a).normalized()
		_face_quad(room, _arches, in_a - ledge, in_a + ledge, out_a + ledge, out_a - ledge, -cut)
		_face_quad(room, _arches, in_b - ledge, in_b + ledge, out_b + ledge, out_b - ledge, cut)
		if close_top:
			var wall_a := _arch_point(origin, axis, a, radius + rim, spring, rise + rim - 0.045)
			var wall_b := _arch_point(origin, axis, b, radius + rim, spring, rise + rim - 0.045)
			for side: float in [-1.0, 1.0]:
				var start := wall_a + side * normal * depth
				var end := wall_b + side * normal * depth
				var upper_a := Vector3(start.x, origin.y + top, start.z)
				var upper_b := Vector3(end.x, origin.y + top, end.z)
				_face_quad(room, _stonework, start, upper_a, upper_b, end, normal * side)


func _arch_point(origin: Vector3, axis: Vector3, angle: float, radius: float, spring: float, rise: float) -> Vector3:
	return origin + axis * (cos(angle) * radius) + Vector3.UP * (spring + sin(angle) * rise)


func _face_quad(room: Node3D, mesh: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3) -> void:
	room._stone_face(mesh, a, b, c, normal)
	room._stone_face(mesh, a, c, d, normal)


func _add_mesh(parent: Node3D, model_name: String, mesh: Mesh, shadow: bool) -> void:
	var node := MeshInstance3D.new()
	node.name = model_name
	node.mesh = mesh
	if not shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node, true)
