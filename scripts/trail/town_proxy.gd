extends Node3D
# Simplified towns as seen from the field.

const Town := preload("res://scripts/trail/town_layout.gd")
const City := preload("res://scripts/trail/capital_layout.gd")

const StaticBatches := preload("res://scripts/trail/town_static_batches.gd")
const PAINT := preload("res://scripts/trail/town_surface.gdshader")
const TEXTURES := {
	"stone": preload("res://assets/town/city_wall.webp"), "plaster": preload("res://assets/town/plaster.webp"),
	"wood": preload("res://assets/town/wood.webp"), "roof": preload("res://assets/town/roof.webp"),
}

var _paints: Dictionary = {}
var TownScenery := load("res://scripts/trail/town_scenery.gd")
var CapitalScenery := load("res://scripts/trail/capital_scenery.gd")


func build_village(detail: Node3D) -> void:
	for id: String in Town.BUILDINGS:
		var lot: Dictionary = Town.BUILDINGS[id]
		var at: Vector3 = detail._ground(lot["at"])
		_house(at, lot["size"], lot["height"], _paint("roof", lot["roof"]))
		if id == "church":
			_house(at + Vector3(-lot["size"].x * 0.33, 0, -1.2), Vector2(1.5, 1.5), 5.3, _paint("roof", Color("#658589")))

	var gate: Node3D = TownScenery.new()
	add_child(gate)
	gate.ground_from(detail)
	gate._village_gate()


func build_city(terrain: Node3D) -> Node3D:
	var ramparts: Node3D = CapitalScenery.new()
	var roof: Material = ramparts.roof_material()
	build_city_roofs(terrain.locate, roof)
	var batches := StaticBatches.new()
	batches.capture(self)
	batches.finish(self)
	add_child(ramparts)
	ramparts.terrain = terrain
	ramparts.proxy_only = true
	ramparts._fortifications()
	ramparts._castle()
	ramparts._flush_blocks()
	return ramparts


func build_city_roofs(locate: Callable, roof: Material) -> void:
	for id: String in City.LOTS:
		var lot: Dictionary = City.LOTS[id]
		if lot["style"] != "grandhall":
			_house(locate.call(lot["at"]), lot["size"], lot["h"], roof, City.door_yaw(id))


func _house(at: Vector3, size: Vector2, height: float, roof: Material, yaw := 0.0) -> void:
	var first_detail := get_child_count()
	_box(at + Vector3.UP * height * 0.5, Vector3(size.x, height, size.y), Color("#ecdcb4"))
	var top := PrismMesh.new()
	var rise := minf(size.x, size.y) * 0.45
	top.size = Vector3(size.x + 0.5, rise, size.y + 0.5)
	for face in [-1.0, 1.0]:
		var front: Vector3 = at + Vector3(0, 0, face * (size.y * 0.5 + 0.02))
		if face > 0.0:
			_box(front + Vector3.UP * 0.7, Vector3(0.8, 1.4, 0.06), Color("#6e4228"), "wood")
		for x in [-0.3, 0.3]:
			_box(front + Vector3(size.x * x, height * 0.62, 0), Vector3(0.55, 0.6, 0.06), Color("#5a4636"), "wood").set_meta(StaticBatches.WINDOW_PART, true)
	for x in [-1.0, 1.0]:
		_box(at + Vector3(x * size.x * 0.5, height * 0.5, 0), Vector3(0.12, height, size.y + 0.08), Color("#8a6a4c"), "wood")
		_box(at + Vector3(x * size.x * 0.5, 0.25, 0), Vector3(0.2, 0.5, size.y + 0.14), Color("#a8977a"), "stone")
	_add(top, at + Vector3.UP * (height + rise * 0.5), roof)
	var turn := Basis(Vector3.UP, yaw)
	var pose := Transform3D(turn, at - turn * at)
	for index in range(first_detail, get_child_count()):
		var detail := get_child(index) as Node3D
		detail.transform = pose * detail.transform


func _box(at: Vector3, size: Vector3, tint: Color, style := "plaster") -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _add(mesh, at, _paint(style, tint))


func _paint(style: String, tint: Color) -> Material:
	var key := [style, tint]
	if not _paints.has(key):
		var paint := ShaderMaterial.new()
		paint.shader = PAINT
		paint.set_shader_parameter("tint", tint)
		paint.set_shader_parameter("paint_type", {"stone": 3, "plaster": 4, "wood": 5, "roof": 6}[style])
		paint.set_shader_parameter("albedo", TEXTURES[style])
		_paints[key] = paint
	return _paints[key]


func _add(mesh: Mesh, at: Vector3, material: Material) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.position = at
	piece.material_override = material
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piece)
	return piece
