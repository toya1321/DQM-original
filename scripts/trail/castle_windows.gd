extends RefCounted
## One stone arch and glass mesh, instanced for each opening.

const GLASS := preload("res://scripts/trail/castle_glass.gdshader")
const LIMESTONE := preload("res://assets/town/castle_wall.webp")
const OVERALL := Vector2(0.59, 1.05)
const OPENING := Vector2(0.465, 0.96)
const ARCH_SPRING := 0.66

static var _stone: ArrayMesh
static var _glass: ArrayMesh
var _leaded := ShaderMaterial.new()
var _frames: Array[Transform3D] = []
var _panes: Array[Transform3D] = []


func _init(exterior: bool, sunburst := false) -> void:
	_leaded.shader = GLASS
	_leaded.set_shader_parameter("exterior", exterior)
	_leaded.set_shader_parameter("sunburst", sunburst)
	if _glass == null:
		_create_geometry()


func set_daylight(daylight: float) -> void:
	_leaded.set_shader_parameter("daylight", daylight)


func add_opening(origin: Vector3, size: Vector2, yaw: float, depth := 1.0) -> void:
	var pose := Transform3D(Basis(Vector3.UP, yaw).scaled_local(Vector3(size.x, size.y, depth)), origin)
	_frames.append(pose)
	_panes.append(pose)


func finish(parent: Node3D) -> void:
	if _frames.is_empty():
		return
	var surround := _batch("CarvedWindowFrames", _stone, _frames)
	parent.add_child(surround)
	var panes := _batch("LeadedStainedGlass", _glass, _panes)
	panes.material_override = _leaded
	panes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(panes)
	_frames.clear()
	_panes.clear()


func _batch(label: String, mesh: Mesh, poses: Array[Transform3D]) -> MultiMeshInstance3D:
	var repeated := MultiMesh.new()
	repeated.transform_format = MultiMesh.TRANSFORM_3D
	repeated.mesh = mesh
	repeated.instance_count = poses.size()
	for index in poses.size():
		repeated.set_instance_transform(index, poses[index])
	var node := MultiMeshInstance3D.new()
	node.name = label
	node.multimesh = repeated
	return node


static func _outline(width_top: Vector2, bottom: float, z: float) -> PackedVector3Array:
	var rim := PackedVector3Array([Vector3(width_top.x, bottom, z)])
	for index in 25:
		var turn := PI * index / 24.0
		rim.append(Vector3(cos(turn) * width_top.x, ARCH_SPRING + sin(turn) * (width_top.y - ARCH_SPRING), z))
	rim.append(Vector3(-width_top.x, bottom, z))
	return rim


static func _create_geometry() -> void:
	var trim := StandardMaterial3D.new()
	trim.albedo_texture = LIMESTONE
	trim.albedo_color = Color("#c5b9a7")
	trim.roughness = 0.86
	trim.cull_mode = BaseMaterial3D.CULL_DISABLED
	trim.uv1_triplanar = true
	trim.uv1_world_triplanar = true
	trim.uv1_scale = Vector3.ONE * 0.54
	var throat := SurfaceTool.new()
	throat.begin(Mesh.PRIMITIVE_TRIANGLES)
	throat.set_material(trim)
	var outer := _outline(OVERALL, -0.052, 0.022)
	var rim := _outline(Vector2(0.557, 1.024), -0.036, 0.125)
	var bevel := _outline(Vector2(0.533, 1.0), -0.015, 0.163)
	var inset := _outline(OPENING, 0.026, 0.116)
	var back := _outline(OPENING, 0.026, 0.034)
	for pair: Array in [[outer, rim], [rim, bevel], [bevel, inset], [inset, back]]:
		for index in outer.size():
			var next := (index + 1) % outer.size()
			_triangle(throat, pair[0][index], pair[1][index], pair[0][next])
			_triangle(throat, pair[1][index], pair[1][next], pair[0][next])
	_stone = throat.commit()
	var window := SurfaceTool.new()
	window.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in range(1, back.size() - 1):
		_triangle(window, back[0], back[index + 1], back[index], true)
	_glass = window.commit()


static func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, pane := false) -> void:
	var normal := (c - a).cross(b - a).normalized()
	if pane:
		normal = Vector3.BACK
	for point in [a, b, c]:
		surface.set_normal(normal)
		surface.set_uv(Vector2(point.x / (2.0 * OPENING.x) + 0.5, point.y))
		surface.add_vertex(point)
