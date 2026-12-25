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


func build_village(detail: Node3D) -> void:
	for id: String in Town.BUILDINGS:
		var lot: Dictionary = Town.BUILDINGS[id]
		var at: Vector3 = detail._ground(lot["at"])
		_house(at, lot["size"], lot["height"], lot["roof"])
		if id == "church":
			_house(at + Vector3(-lot["size"].x * 0.33, 0, -1.2), Vector2(1.5, 1.5), 5.3, Color("#658589"))

	var gate: Vector3 = detail._ground(Vector2(0, 18.6))
	for side in [-1.9, 1.9]:
		_box(gate + Vector3(side, 1.5, 0), Vector3(0.38, 3.0, 0.38), Color("#7a4a2c"), "wood")
	_box(gate + Vector3(0, 2.8, 0), Vector3(4.3, 0.34, 0.3), Color("#7a4a2c"), "wood")
	var cap := PrismMesh.new()
	cap.size = Vector3(4.8, 0.7, 0.9)
	_add(cap, gate + Vector3(0, 3.32, 0), Color("#c4573a"), "roof")


func build_city(terrain: Node3D) -> void:
	for id: String in City.LOTS:
		var lot: Dictionary = City.LOTS[id]
		if lot["style"] != "yard":
			_house(terrain.locate(lot["at"]), lot["size"], lot["h"], lot["roof"])
	var wall := City.WALL
	var corners := [wall.position, Vector2(wall.end.x, wall.position.y), wall.end, Vector2(wall.position.x, wall.end.y)]
	for index in 4:
		var a: Vector2 = corners[index]
		var b: Vector2 = corners[(index + 1) % 4]
		var steps := ceili(a.distance_to(b) / 2.0)
		for step in steps:
			var at := a.lerp(b, (step + 0.5) / steps)
			if at.distance_to(City.WEST_GATE) < 2.4 or at.distance_to(City.EAST_GATE) < 2.4:
				continue
			var run := (b - a).abs().normalized()
			_box(terrain.locate(at) + Vector3.UP * 1.6, Vector3(maxf(1.0, run.x * 2.05), 4.0, maxf(1.0, run.y * 2.05)), Color("#c4b08a"), "stone")
		_tower(terrain.locate(a), 2.6, 5.6, Color("#526d87"))
	for gate: Vector2 in [City.WEST_GATE, City.EAST_GATE]:
		for side in [-2.6, 2.6]:
			_tower(terrain.locate(gate + Vector2(0, side)), 1.8, 5.0, Color("#a46445"))


func _house(at: Vector3, size: Vector2, height: float, roof: Color) -> void:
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
	_add(top, at + Vector3.UP * (height + rise * 0.5), roof, "roof")


func _tower(at: Vector3, wide: float, height: float, roof: Color) -> void:
	_box(at + Vector3.UP * height * 0.5, Vector3(wide, height, wide), Color("#d8c49c"), "stone")
	_box(at + Vector3.UP * height, Vector3(wide + 0.35, 0.3, wide + 0.35), Color("#c4b08a"), "stone")
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = wide * 0.82
	cone.height = wide * 0.9
	cone.radial_segments = 12
	_add(cone, at + Vector3.UP * (height + 0.15 + wide * 0.45), roof, "roof")


func _box(at: Vector3, size: Vector3, tint: Color, style := "plaster") -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_add(mesh, at, tint, style)


func _add(mesh: Mesh, at: Vector3, tint: Color, style := "plaster") -> void:
	var key := [style, tint]
	if not _paints.has(key):
		var paint := ShaderMaterial.new()
		paint.shader = PAINT
		paint.set_shader_parameter("tint", tint)
		paint.set_shader_parameter("paint_type", {"stone": 3, "plaster": 4, "wood": 5, "roof": 6}[style])
		paint.set_shader_parameter("albedo", TEXTURES[style])
		_paints[key] = paint
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.position = at
	piece.material_override = _paints[key]
	add_child(piece)
