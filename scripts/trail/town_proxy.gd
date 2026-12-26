extends Node3D
# Simplified towns as seen from the field.

const Town := preload("res://scripts/trail/town_layout.gd")
const City := preload("res://scripts/trail/capital_layout.gd")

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


func build_city(terrain: Node3D) -> void:
	var ramparts: Node3D = CapitalScenery.new()
	var roof: Material = ramparts.roof_material()
	for id: String in City.LOTS:
		var lot: Dictionary = City.LOTS[id]
		if lot["style"] not in ["yard", "grandhall"]:
			_house(terrain.locate(lot["at"]), lot["size"], lot["h"], roof)
	add_child(ramparts)
	ramparts.terrain = terrain
	ramparts._fortifications()
	ramparts._castle()
	ramparts._flush_blocks()


func _house(at: Vector3, size: Vector2, height: float, roof: Material) -> void:
	_box(at + Vector3.UP * height * 0.5, Vector3(size.x, height, size.y), Color("#ecdcb4"))
	var top := PrismMesh.new()
	var rise := minf(size.x, size.y) * 0.45
	top.size = Vector3(size.x + 0.5, rise, size.y + 0.5)
	for face in [-1.0, 1.0]:
		var front: Vector3 = at + Vector3(0, 0, face * (size.y * 0.5 + 0.02))
		_box(front + Vector3.UP * 0.7, Vector3(0.8, 1.4, 0.06), Color("#6e4228"), "wood")
		for x in [-0.3, 0.3]:
			_box(front + Vector3(size.x * x, height * 0.62, 0), Vector3(0.55, 0.6, 0.06), Color("#5a4636"), "wood")
	for x in [-1.0, 1.0]:
		_box(at + Vector3(x * size.x * 0.5, height * 0.5, 0), Vector3(0.12, height, size.y + 0.08), Color("#8a6a4c"), "wood")
		_box(at + Vector3(x * size.x * 0.5, 0.25, 0), Vector3(0.2, 0.5, size.y + 0.14), Color("#a8977a"), "stone")
	_add(top, at + Vector3.UP * (height + rise * 0.5), roof)


func _box(at: Vector3, size: Vector3, tint: Color, style := "plaster") -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_add(mesh, at, _paint(style, tint))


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


func _add(mesh: Mesh, at: Vector3, material: Material) -> void:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.position = at
	piece.material_override = material
	add_child(piece)
