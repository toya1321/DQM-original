extends RefCounted
## Front shell shared by the one-storey village rooms and the Grandia mezzanines.
## The +Z face is the street side in both interior plans.

static func build_front(parent: Node3D, half: float, height: float, front: float, jamb: float, head: float, masonry: Material, timber: Material, iron: Material) -> void:
	const DEPTH := 0.32
	var shell := Node3D.new()
	shell.name = "EntranceWall"
	parent.add_child(shell)
	for side in [-1.0, 1.0]:
		var x: float = side * (half + jamb) * 0.5
		_piece(shell, Vector3(x, height * 0.5, front + DEPTH * 0.5), Vector3(half - jamb, height, DEPTH), masonry)
		_piece(shell, Vector3(side * (jamb + 0.04), head * 0.5, front + 0.003), Vector3(0.12, head, 0.19), timber)
		_piece(shell, Vector3(x, 0.11, front - 0.045), Vector3(half - jamb, 0.22, 0.09), timber)
	_piece(shell, Vector3(0, (head + height) * 0.5, front + DEPTH * 0.5), Vector3(jamb * 2.0, height - head, DEPTH), masonry)
	_piece(shell, Vector3(0, head + 0.025, front + 0.009), Vector3(jamb * 2.0 + 0.22, 0.17, 0.21), timber)
	_piece(shell, Vector3(0, 0.026, front + 0.022), Vector3(jamb * 2.0 + 0.07, 0.052, 0.35), masonry)
	var leaf := Node3D.new()
	leaf.name = "InteriorEntranceDoor"
	shell.add_child(leaf)
	var plank := jamb * 2.0 / 6.0
	for i in 6:
		var x := -jamb + plank * (i + 0.5)
		_piece(leaf, Vector3(x, head * 0.5, front + 0.065), Vector3(plank - 0.006, head - 0.055, 0.10), timber)
	for y in [head * 0.20, head * 0.74]:
		_piece(leaf, Vector3(0, y, front - 0.012), Vector3(jamb * 1.92, 0.065, 0.042), iron)
	_piece(leaf, Vector3(jamb * 0.56, head * 0.48, front - 0.010), Vector3(0.105, 0.18, 0.039), iron)
	_piece(leaf, Vector3(jamb * 0.48, head * 0.50, front - 0.054), Vector3(0.148, 0.039, 0.053), iron)


static func build_ceiling(parent: Node3D, left: float, right: float, back: float, front: float, height: float, fill: Material, beam: Material, sheltered_beams: int) -> void:
	var roof := Node3D.new()
	roof.name = "InteriorCeiling"
	parent.add_child(roof)
	var span := right - left
	var midpoint := (left + right) * 0.5
	_piece(roof, Vector3(midpoint, height + 0.095, (back + front) * 0.5), Vector3(span, 0.19, front - back), fill)
	for i in sheltered_beams:
		var z := lerpf(back + 0.13, front - 0.13, float(i) / (sheltered_beams - 1))
		_piece(roof, Vector3(midpoint, height - 0.105, z), Vector3(span, 0.23, 0.22), beam)
	for side in [-1.0, 1.0]:
		_piece(roof, Vector3(midpoint + side * (span * 0.5 - 0.20), height - 0.11, (back + front) * 0.5), Vector3(0.25, 0.23, front - back), beam)


static func _piece(parent: Node3D, center: Vector3, dimensions: Vector3, material: Material) -> void:
	var shape := BoxMesh.new()
	shape.size = dimensions
	var model := MeshInstance3D.new()
	model.position = center
	model.mesh = shape
	model.material_override = material
	parent.add_child(model)
