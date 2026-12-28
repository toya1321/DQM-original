extends RefCounted

const PAINTING := preload("res://assets/town/grandia_river_painting.webp")
const HARBOR := preload("res://assets/town/grandia_harbor_painting.webp")
const WOOD := preload("res://assets/town/wood.webp")
const FABRIC := preload("res://scripts/trail/castle_fabric.gdshader")

var _bronze: StandardMaterial3D
var _wood: StandardMaterial3D
var _canvas: StandardMaterial3D
var _harbor_canvas: StandardMaterial3D
var _cloth: Dictionary = {}


func _init() -> void:
	_bronze = StandardMaterial3D.new()
	_bronze.albedo_color = Color("#967046")
	_bronze.roughness = 0.46
	_bronze.metallic = 0.52
	_wood = StandardMaterial3D.new()
	_wood.albedo_texture = WOOD
	_wood.albedo_color = Color("#805837")
	_wood.roughness = 0.67
	_wood.uv1_triplanar = true
	_canvas = StandardMaterial3D.new()
	_canvas.albedo_texture = PAINTING
	_canvas.albedo_color = Color("#e3d8c3")
	_canvas.roughness = 0.81
	_canvas.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


func painting(parent: Node3D, at: Vector3, harbor: bool) -> void:
	if harbor and _harbor_canvas == null:
		_harbor_canvas = _canvas.duplicate()
		_harbor_canvas.albedo_texture = HARBOR
	var frame := _mounted(parent, "MountedOilPainting", at)
	_box(frame, Vector3(0, 0, 0.043), Vector3(1.48, 2.12, 0.086), _wood)
	var picture := QuadMesh.new()
	picture.size = Vector2(1.27, 1.90)
	_mesh(frame, picture, Vector3(0, 0, 0.103), _harbor_canvas if harbor else _canvas)
	_moulding(frame, Vector2(1.50, 2.13), 0.13, 0.079, _wood)
	_moulding(frame, Vector2(1.45, 2.08), 0.045, 0.123, _bronze)
	_moulding(frame, Vector2(1.285, 1.925), 0.027, 0.126, _bronze)
	_box(frame, Vector3(0, -1.12, 0.074), Vector3(0.31, 0.075, 0.105), _bronze)


func banner(parent: Node3D, hanger: Vector3, wide: float, tall: float, color: Color) -> void:
	var frame := _mounted(parent, "MountedCrestBanner", hanger)
	_rod(frame, wide, 0.0, 0.085)
	_drape(frame, Vector3(0, -0.025, 0.084), Vector2(wide, tall), color, true)


func curtains(parent: Node3D, sill: Vector3) -> void:
	var frame := _mounted(parent, "WindowCurtains", sill)
	var hue := Color("#632535")
	_rod(frame, 2.48, 3.84, 0.145)
	for side in [-1.0, 1.0]:
		_drape(frame, Vector3(side * 1.03, 3.81, 0.143), Vector2(0.47, 3.44), hue, false)
		var knot := Vector3(side * 1.10, 1.26, 0.188)
		_box(frame, knot, Vector3(0.32, 0.055, 0.052), _bronze)
		_box(frame, knot - Vector3.UP * 0.109, Vector3(0.037, 0.19, 0.047), _bronze)


func _mounted(parent: Node3D, label: String, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = label
	node.position = at
	parent.add_child(node, true)
	return node


func _moulding(parent: Node3D, size: Vector2, width: float, depth: float, material: Material) -> void:
	for side in [-1.0, 1.0]:
		_box(parent, Vector3(0, side * (size.y - width) * 0.5, depth), Vector3(size.x, width, 0.055), material)
		_box(parent, Vector3(side * (size.x - width) * 0.5, 0, depth), Vector3(width, size.y - width * 2.0, 0.055), material)


func _rod(parent: Node3D, width: float, y: float, z: float) -> void:
	var metal := CylinderMesh.new()
	metal.top_radius = 0.026
	metal.bottom_radius = 0.026
	metal.height = width + 0.14
	metal.radial_segments = 10
	var rod := _mesh(parent, metal, Vector3(0, y, z), _bronze)
	rod.rotation.z = PI * 0.5
	for side in [-1.0, 1.0]:
		var x: float = side * width * 0.47
		_box(parent, Vector3(x, y, z * 0.5), Vector3(0.082, 0.089, z + 0.032), _bronze)


func _drape(parent: Node3D, at: Vector3, size: Vector2, hue: Color, emblem: bool) -> void:
	var geometry := SurfaceTool.new()
	geometry.begin(Mesh.PRIMITIVE_TRIANGLES)
	const STRIPS := 28
	const ROWS := 14
	for row in ROWS:
		for column in STRIPS:
			for corner: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
				var uv := Vector2((column + corner.x) / STRIPS, (row + corner.y) / ROWS)
				var fold := sin(uv.x * TAU * (2.0 if emblem else 3.0))
				var taper := 1.0 if emblem else 1.0 - 0.30 * exp(-pow((uv.y - 0.74) * 6.4, 2.0))
				var hem := 0.17 * (1.0 - absf(uv.x * 2.0 - 1.0)) if emblem else -0.019 * fold
				var point := Vector3((uv.x - 0.5) * size.x * taper, -uv.y * size.y - hem * pow(uv.y, 10.0), fold * 0.025 * (0.35 + uv.y * 0.65) + 0.015 * uv.y)
				geometry.set_uv(uv)
				geometry.add_vertex(point)
	geometry.generate_normals()
	var key := [hue, emblem]
	if not _cloth.has(key):
		var material := ShaderMaterial.new()
		material.shader = FABRIC
		material.set_shader_parameter("dye", hue)
		material.set_shader_parameter("insignia", emblem)
		_cloth[key] = material
	_mesh(parent, geometry.commit(), at, _cloth[key])


func _box(parent: Node3D, at: Vector3, size: Vector3, material: Material) -> void:
	var box := BoxMesh.new()
	box.size = size
	_mesh(parent, box, at, material)


func _mesh(parent: Node3D, model: Mesh, at: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = model
	node.material_override = material
	node.position = at
	parent.add_child(node)
	return node
