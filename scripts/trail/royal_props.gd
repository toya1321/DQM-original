extends RefCounted
## Shared models and finishes used by Grandia furnishings and field loot.

const MODELS := [
	preload("res://assets/town/royal_props.glb"),
	preload("res://assets/town/grandia_furniture.glb"),
	preload("res://assets/town/settlement_props.glb"),
	preload("res://assets/town/grandia_hall.glb"),
]
const FINISH = preload("res://scripts/trail/royal_finish.gdshader")
const WOOD = preload("res://assets/town/wood.webp")
const MARBLE = preload("res://assets/town/marble.webp")
const RADIUS := 2.8
const SPRING := 4.7
const RISE := 2.45
const PAINT := {
	"oak": ["#bb8057", 1, 0.72, 0.0], "endgrain": ["#77553c", 1, 0.86, 0.0],
	"iron": ["#4c555d", 4, 0.51, 0.58], "steel": ["#93a5b2", 4, 0.39, 0.62],
	"brass": ["#bc8b48", 4, 0.41, 0.49], "velvet": ["#8c273e", 5, 0.89, 0.0],
	"leather": ["#38291f", 5, 0.84, 0.0], "clay": ["#bd7650", 2, 0.73, 0.0],
	"glaze": ["#408981", 2, 0.37, 0.0], "wax": ["#e7d2a5", 0, 0.78, 0.0],
	"fire": ["#ffb351", 6, 0.74, 0.0], "stone": ["#c1b5aa", 3, 0.69, 0.0],
	"walnut": ["#916548", 1, 0.63, 0.0], "linen": ["#ddc8a9", 5, 0.84, 0.0],
	"indigo": ["#435c88", 5, 0.78, 0.0], "cloth_red": ["#8f354d", 5, 0.83, 0.0],
	"book_green": ["#626a45", 5, 0.83, 0.0], "book_umber": ["#7e573e", 5, 0.87, 0.0],
	"paper": ["#bdaa86", 5, 0.93, 0.0],
	"limestone": ["#b4a58d", 3, 0.79, 0.0], "wet_stone": ["#6e786d", 3, 0.49, 0.0],
	"quilt_blue": ["#414e76", 8, 0.84, 0.0], "quilt_red": ["#7d2e43", 8, 0.84, 0.0],
	"mortar": ["#8e7c64", 3, 0.93, 0.0], "sandstone": ["#b59e78", 3, 0.76, 0.0],
	"soil": ["#675039", 0, 0.96, 0.0], "well_water": ["#507b71", 11, 0.29, 0.0],
	"wicker": ["#c19352", 9, 0.84, 0.0], "straw": ["#c6a365", 10, 0.91, 0.0],
	"fruit_red": ["#ad4933", 2, 0.52, 0.0], "fruit_gold": ["#d2a651", 2, 0.50, 0.0],
	"fruit_green": ["#718149", 2, 0.56, 0.0], "inlay": ["#e0b368", 4, 0.46, 0.41],
	"jewel": ["#337aab", 12, 0.29, 0.27],
	"royal_ceramic": ["#397e88", 13, 0.34, 0.0],
}

static var _meshes: Dictionary = {}
static var _materials: Dictionary = {}


static func _material(key: String) -> Material:
	if not _materials.has(key):
		var entry: Array = PAINT[key]
		var material := ShaderMaterial.new()
		material.shader = FINISH
		material.set_shader_parameter("base", Color(entry[0]))
		material.set_shader_parameter("finish", entry[1])
		material.set_shader_parameter("gloss", entry[2])
		material.set_shader_parameter("metal", entry[3])
		material.set_shader_parameter("wood", WOOD)
		material.set_shader_parameter("marble", MARBLE)
		_materials[key] = material
	return _materials[key]


static func _mesh_for(label: String) -> Mesh:
	if _meshes.is_empty():
		for library: PackedScene in MODELS:
			var models := library.instantiate()
			for node in models.find_children("*", "MeshInstance3D", true, false):
				_meshes[String(node.name)] = node.mesh
				for index in node.mesh.get_surface_count():
					var original: Material = node.mesh.surface_get_material(index)
					node.mesh.surface_set_material(index, _material(original.resource_name))
			models.free()
	return _meshes[label]


static func place(parent: Node3D, label: String, at: Vector3, size := Vector3.ONE, turn := 0.0, stone := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = _mesh_for(label)
	node.position = at
	node.scale = size
	node.rotation.y = turn
	if stone:
		node.material_override = _material("stone")
	parent.add_child(node, true)
	return node


static func batch(parent: Node3D, label: String, poses: Array[Transform3D]) -> void:
	if poses.is_empty():
		return
	var group := MultiMesh.new()
	group.transform_format = MultiMesh.TRANSFORM_3D
	group.mesh = _mesh_for(label)
	group.instance_count = poses.size()
	for index in poses.size():
		group.set_instance_transform(index, poses[index])
	var node := MultiMeshInstance3D.new()
	node.name = label + "Batch"
	node.multimesh = group
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node, true)


static func chandelier(parent: Node3D, at: Vector3, ceiling: float, size := 1.0, power := 0.31) -> OmniLight3D:
	place(parent, "Chandelier", at, Vector3.ONE * size)
	place(parent, "CeilingRose", Vector3(at.x, ceiling, at.z), Vector3.ONE * size)
	var bottom := at.y + 0.38 * size
	var top := ceiling - 0.075 * size
	var count := maxi(1, roundi((top - bottom) / (0.094 * size)))
	var step := (top - bottom) / count
	var links := MultiMesh.new()
	links.transform_format = MultiMesh.TRANSFORM_3D
	links.mesh = _mesh_for("ChainLink")
	links.instance_count = count
	for index in count:
		var axes := Basis(Vector3.UP, float(index % 2) * PI * 0.5).scaled(Vector3(size, step / 0.094, size))
		var centre := Vector3(at.x, bottom + step * (index + 0.5), at.z)
		links.set_instance_transform(index, Transform3D(axes, centre))
	var chain := MultiMeshInstance3D.new()
	chain.name = "SuspensionChain"
	chain.multimesh = links
	parent.add_child(chain, true)
	var lamp := OmniLight3D.new()
	lamp.position = at + Vector3.UP * (0.28 * size)
	lamp.light_color = Color("#ffce90")
	lamp.light_energy = power
	lamp.omni_range = 6.0 * size
	parent.add_child(lamp)
	return lamp


static func lantern(parent: Node3D, at: Vector3, size := 1.37, power := 1.3) -> OmniLight3D:
	place(parent, "GateLantern", at, Vector3.ONE * size)
	var lamp := OmniLight3D.new()
	lamp.position = at + Vector3(0, -0.30, 0.57) * size
	lamp.light_color = Color("#ffc787")
	lamp.light_energy = power
	lamp.omni_range = 7.8 if size < 1.0 else 6.5
	parent.add_child(lamp)
	return lamp


static func gate(parent: Node3D, at: Vector3, stone: Material, trim: Material, indoor := false, size := 1.0) -> void:
	var portal := Node3D.new()
	portal.name = "RoyalGate"
	portal.position = at
	portal.scale = Vector3.ONE * size
	parent.add_child(portal, true)
	var reach := RADIUS + 0.61
	for side in [-1.0, 1.0]:
		for row in 7:
			var tall := SPRING / 7.0
			var centre := Vector3(side * (RADIUS + 0.305), (row + 0.5) * tall, 0)
			_block(portal, centre, Vector3(0.61, tall - 0.018, 0.97), trim if row % 3 == 0 else stone)
		var door := place(portal, "GateLeaf", Vector3(side * RADIUS, 0, 0), Vector3(-side, 1.0, 1.0), gate_turn(side, indoor))
		door.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for index in 17:
		var start := PI * index / 17.0 + 0.004
		var end := PI * (index + 1) / 17.0 - 0.004
		var outline := PackedVector2Array()
		for k in 4:
			var angle := lerpf(start, end, float(k) / 3.0)
			outline.append(Vector2(RADIUS * cos(angle), SPRING + RISE * sin(angle)))
		for k in range(3, -1, -1):
			var angle := lerpf(start, end, float(k) / 3.0)
			outline.append(Vector2(reach * cos(angle), SPRING + (RISE + 0.58) * sin(angle)))
		_arch_stone(portal, outline, -0.48, 0.57 if index == 8 else 0.48, trim)
	_block(portal, Vector3(0, 0.032, 0), Vector3(reach * 2.0, 0.064, 1.27), stone)


static func gate_turn(side: float, indoor: bool) -> float:
	return side * (-1.13 if indoor else 1.13)


static func gate_leaf_centre(at: Vector3, side: float, indoor: bool, size: float) -> Vector3:
	var hinge := Vector3(side * RADIUS * size, 3.3 * size, 0)
	var middle := Vector3(-side * RADIUS * 0.5 * size, 0, 0).rotated(Vector3.UP, gate_turn(side, indoor))
	return at + hinge + middle


static func wall_over_arch(parent: Node3D, at: Vector3, top: float, depth: float, material: Material, size := 1.0) -> void:
	var span := RADIUS + 0.58
	for index in 24:
		var x0 := -span + span * 2.0 * index / 24.0
		var x1 := -span + span * 2.0 * (index + 1) / 24.0
		var y0 := SPRING + (RISE + 0.50) * sqrt(maxf(0.0, 1 - pow(x0 / span, 2)))
		var y1 := SPRING + (RISE + 0.50) * sqrt(maxf(0.0, 1 - pow(x1 / span, 2)))
		var outline := PackedVector2Array([Vector2(x0, y0), Vector2(x1, y1), Vector2(x1, top / size), Vector2(x0, top / size)])
		for i in outline.size():
			outline[i] = outline[i] * size + Vector2(at.x, at.y)
		_arch_stone(parent, outline, at.z - depth * 0.5, at.z + depth * 0.5, material)


static func _block(parent: Node3D, at: Vector3, size: Vector3, material: Material) -> void:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = material
	node.position = at
	parent.add_child(node)


static func _arch_stone(parent: Node3D, polygon: PackedVector2Array, z0: float, z1: float, material: Material) -> void:
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	if Geometry2D.is_polygon_clockwise(polygon):
		polygon.reverse()
	var face := Geometry2D.triangulate_polygon(polygon)
	for index in range(0, face.size(), 3):
		var a := polygon[face[index]]
		var b := polygon[face[index + 1]]
		var c := polygon[face[index + 2]]
		_triangle(builder, Vector3(a.x, a.y, z1), Vector3(c.x, c.y, z1), Vector3(b.x, b.y, z1), Vector3.BACK)
		_triangle(builder, Vector3(a.x, a.y, z0), Vector3(b.x, b.y, z0), Vector3(c.x, c.y, z0), Vector3.FORWARD)
	for index in polygon.size():
		var a := polygon[index]
		var b := polygon[(index + 1) % polygon.size()]
		var flat := (b - a).normalized()
		var n := Vector3(flat.y, -flat.x, 0)
		_triangle(builder, Vector3(a.x, a.y, z1), Vector3(b.x, b.y, z1), Vector3(b.x, b.y, z0), n)
		_triangle(builder, Vector3(a.x, a.y, z1), Vector3(b.x, b.y, z0), Vector3(a.x, a.y, z0), n)
	var node := MeshInstance3D.new()
	node.mesh = builder.commit()
	node.material_override = material
	parent.add_child(node)


static func _triangle(builder: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	for v in [a, b, c]:
		builder.set_normal(n)
		builder.set_uv(Vector2(v.x + v.z, v.y) * 0.5)
		builder.add_vertex(v)
