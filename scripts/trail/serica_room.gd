extends "res://scripts/trail/domestic_room.gd"
## The village interiors follow the use and roofline of each building.

const PLANS := {
	"church": [4.10, -6.68, 3.92, 4.35, 1.38],
	"inn": [4.70, -6.15, 4.04, 3.08, 1.06],
	"keeper": [4.25, -6.46, 3.81, 3.01, 0.91],
	"elder": [4.81, -5.67, 4.07, 3.25, 1.14],
	"weaver": [3.98, -4.76, 3.79, 2.87, 1.01],
	"farmer": [3.78, -5.13, 3.82, 2.84, 0.91],
}


func build_room(id: String) -> void:
	var plan: Array = PLANS[id]
	floors = [plan.slice(0, 3)]
	h = plan[3]
	atrium = Rect2()
	stairs.clear()
	outside_yaw = PI
	var level := Node3D.new()
	add_child(level)
	levels.append(level)
	var chapel := id == "church"
	var walls := "trim" if chapel else "plaster"
	var base := "flagstone" if id in ["church", "farmer", "keeper"] else "wood"
	_walls(0, walls, base)
	_house_front(h, walls, 1.89 if chapel else 1.73)
	_rafters(plan[4], "trim" if chapel else "oak", walls)
	if chapel:
		_chapel()
	else:
		var rear: float = plan[1]
		var edge: float = plan[0]
		_open_window(0, Vector3(-edge + 0.015, 1.85, 0.9), Vector2(1.12, 1.16), PI * 0.5)
		_open_window(0, Vector3(edge - 0.015, 1.81, -2.65), Vector2(1.02, 1.13), -PI * 0.5)
		var back_window := 0.22 if id == "elder" else -edge * 0.40
		_open_window(0, Vector3(back_window, 1.92, rear + 0.01), Vector2(1.16, 1.12), 0.0)
		_wall_lantern(0, Vector3(edge - 0.03, 2.28, 1.68), -PI * 0.5, 2.28)
		_wall_lantern(0, Vector3(0.94 if back_window < 0.0 else 1.42, 2.33, rear + 0.02), 0.0, 2.55)
		store_furnishings(id)
	var beam := floor_rect(0).get_center().y
	_pendant(0, Vector2(0, beam), h - 0.20, 1.64 if chapel else 1.38, 0.78 if chapel else 0.48)
	_finish_fittings()
	windows.finish(self)
	_flush()


func _rafters(rise: float, roof: String, gable: String) -> void:
	var plan := floor_rect(0)
	var half := plan.size.x * 0.5
	var slant := atan(rise / half)
	var length := Vector2(half, rise).length()
	var middle := plan.get_center().y
	var roofline := Node3D.new()
	roofline.name = "InteriorCeiling"
	levels[0].add_child(roofline)
	for side: float in [-1.0, 1.0]:
		var slope := Vector3(0, 0, -side * slant)
		var slab := MeshInstance3D.new()
		var surface := BoxMesh.new()
		surface.size = Vector3(length + 0.07, 0.19, plan.size.y + 0.27)
		slab.mesh = surface
		slab.material_override = _mat(roof)
		slab.position = Vector3(side * half * 0.5, h + rise * 0.5, middle)
		slab.rotation = slope
		roofline.add_child(slab)
		for k in 5:
			var z := lerpf(plan.position.y + 0.30, plan.end.y - 0.30, k / 4.0)
			_box(0, Vector3(side * half * 0.5, h + rise * 0.5 - 0.15, z), Vector3(length, 0.20, 0.19), "wood", slope)
	for k in 3:
		var z := lerpf(plan.position.y + 0.30, plan.end.y - 0.30, k / 2.0)
		_box(0, Vector3(0, h - 0.10, z), Vector3(plan.size.x, 0.20, 0.22), "oak")
		_box(0, Vector3(0, h + rise * 0.39, z), Vector3(0.19, rise * 0.95, 0.19), "oak")
	_box(0, Vector3(0, h + rise - 0.16, middle), Vector3(0.24, 0.26, plan.size.y), "oak")
	var triangles := SurfaceTool.new()
	triangles.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z: float in [plan.position.y - 0.04, plan.end.y + 0.035]:
		var left := Vector3(-half, h - 0.03, z)
		var peak := Vector3(0, h + rise + 0.025, z)
		var right := Vector3(half, h - 0.03, z)
		for normal in [Vector3.FORWARD, Vector3.BACK]:
			_stone_face(triangles, left, peak, right, normal)
	var ends := MeshInstance3D.new()
	ends.mesh = triangles.commit()
	ends.material_override = _mat(gable)
	roofline.add_child(ends)
	for k in 8:
		var x := lerpf(-half, half, (k + 0.5) / 8.0)
		var y := h + rise * (1.0 - absf(x) / half) - 0.16
		_bound(0, Vector3(x, y, middle), Vector3(plan.size.x / 8.0, 0.50, plan.size.y + 0.28))


func _chapel() -> void:
	_carpet(0, Vector2(0, 0.18), Vector2(1.70, 6.55))
	for side: float in [-1.0, 1.0]:
		for row: float in [-2.95, -1.54, -0.13, 1.28]:
			_pew(0, Vector2(side * 2.45, row), 1.87)
		_open_window(0, Vector3(side * 2.05, 2.45, -6.65), Vector2(1.42, 2.65), 0.0, true)
		_open_window(0, Vector3(side * 4.08, 2.31, -2.43), Vector2(1.32, 2.40), -side * PI * 0.5, true, false)
		_wall_lantern(0, Vector3(side * 4.08, 2.26, -3.88), -side * PI * 0.5, 2.6)
		_wall_lantern(0, Vector3(side * 0.91, 2.58, -6.66), 0.0, 2.2)
	_box(0, Vector3(0, 0.07, -5.30), Vector3(5.8, 0.14, 2.64), "flagstone")
	_solid_box(0, Vector3(0, 0.55, -5.38), Vector3(2.13, 0.83, 0.73), "trim")
	_box(0, Vector3(0, 1.00, -5.38), Vector3(2.22, 0.12, 0.92), "marblewhite")
	_quad(0, Vector3(0, 0.70, -5.00), Vector2(1.56, 0.45), "red")
	_round(0, Vector3(0, 2.58, -6.59), Vector3(1.08, 0.13, 1.08), "gold")
	_box(0, Vector3(0, 2.62, -6.54), Vector3(0.10, 1.17, 0.09), "oak")
	_box(0, Vector3(0, 2.82, -6.53), Vector3(0.75, 0.10, 0.09), "oak")


func store_furnishings(id: String) -> void:
	var plan := floor_rect(0)
	var edge := plan.size.x * 0.5
	var back := plan.position.y
	match id:
		"inn":
			_carpet(0, Vector2(0.04, 0.75), Vector2(1.89, 4.73))
			_partition(0, Vector2.RIGHT, -2.78, Vector2(-edge, edge), [Vector2(-1.23, 0.55), Vector2(2.69, 4.13)], "plaster")
			_counter(0, Vector2(1.43, -1.56), 2.8)
			_dining(0, Vector2(-2.90, 0.95), 1.32, 0.88)
			for x: float in [-3.30, -1.03, 2.50]:
				_bed(0, x, -4.97, "red", true)
			_shelf(0, 3.39, back + 0.38, 1.50)
			_hearth(0, Vector3(edge - 0.11, 0, 0.43), -PI * 0.5, 0.70)
		"keeper":
			_carpet(0, Vector2(0.05, 1.53), Vector2(1.82, 3.12), "blue")
			_counter(0, Vector2(0.60, -2.06), 2.72)
			_partition(0, Vector2.RIGHT, -3.63, Vector2(-edge, edge), [Vector2(-1.22, 0.52), Vector2(2.30, 3.87)], "oak")
			for x: float in [-2.98, 0, 2.95]:
				_vessel(0, Vector2(x, back + 0.55), "Barrel")
			_pew(0, Vector2(-2.78, 1.19), 1.66)
			_shelf(0, 1.15, back + 0.46, 2.11)
			_hearth(0, Vector3(edge - 0.12, 0, -0.55), -PI * 0.5, 0.59)
		"elder":
			_carpet(0, Vector2(0.07, -0.2), Vector2(2.60, 4.64))
			_table(0, 0.0, -1.83, 2.08, 0.86, "linen")
			_chair(0, -1.49, -1.83, 1.0)
			_chair(0, 1.49, -1.83, -1.0)
			_partition(0, Vector2.DOWN, -2.35, Vector2(back, -2.52), [], "plaster")
			_bed(0, -3.50, -3.87, "blue", true, PI * 0.5)
			_shelf(0, 1.77, back + 0.34, 1.98)
			_hearth(0, Vector3(edge - 0.12, 0, -0.24), -PI * 0.5, 0.73)
		"weaver":
			_carpet(0, Vector2(0.22, 1.02), Vector2(1.70, 3.66), "blue")
			_loom(0, Vector2(-2.51, -2.81))
			_dining(0, Vector2(-2.42, 0.42), 1.19, 0.69, PI * 0.5, false)
			_partition(0, Vector2.DOWN, 1.61, Vector2(back, -0.88), [], "plaster")
			_bed(0, 2.73, -3.56, "blue", true)
			_vessel(0, Vector2(2.64, -0.43), "Jar", 0.83)
			_hearth(0, Vector3(-edge + 0.12, 0, 2.37), PI * 0.5, 0.57)
		"farmer":
			_carpet(0, Vector2(-0.10, 0.85), Vector2(1.53, 3.06))
			_dining(0, Vector2(1.66, -1.63), 1.23, 0.81, PI * 0.5, false)
			_partition(0, Vector2.RIGHT, -2.70, Vector2(-edge, -0.72), [Vector2(-2.56, -1.06)], "oak")
			_bed(0, -2.57, -3.95, "red", true)
			for x: float in [0.20, 1.86, 2.83]:
				_vessel(0, Vector2(x, back + 0.47), "Barrel", 0.75)
			_hearth(0, Vector3(edge - 0.12, 0, 1.50), -PI * 0.5, 0.66)


func _loom(i: int, at: Vector2) -> void:
	# A treadle loom, with the warp running from the rear roller to the cloth beam.
	for side: float in [-1.0, 1.0]:
		var x := at.x + side * 0.68
		for z: float in [-0.50, 0.39]:
			var tall := 1.17 if z < 0.0 else 0.73
			_box(i, Vector3(x, tall * 0.5, at.y + z), Vector3(0.12, tall, 0.13), "oak")
		_box(i, Vector3(x, 0.15, at.y), Vector3(0.12, 0.13, 1.05), "wood")
		_box(i, Vector3(x, 0.55, at.y), Vector3(0.10, 0.12, 1.01), "wood")
		_box(i, Vector3(x, 1.02, at.y - 0.06), Vector3(0.065, 0.58, 0.075), "oak", Vector3(0.32, 0, 0))
		_box(i, Vector3(at.x + side * 0.17, 0.075, at.y + 0.26), Vector3(0.10, 0.045, 0.59), "oak", Vector3(-0.13, 0, 0))
	_box(i, Vector3(at.x, 1.28, at.y - 0.16), Vector3(1.42, 0.11, 0.10), "wood")
	for k in 32:
		var x := at.x - 0.55 + k * 0.035
		_box(i, Vector3(x, 0.838, at.y - 0.205), Vector3(0.006, 0.010, 0.69), "linen", Vector3(0.40, 0, 0))
		_box(i, Vector3(x, 0.910, at.y - 0.11), Vector3(0.007, 0.22, 0.008), "linen")
	var roller := Basis(Vector3.BACK, PI * 0.5) * Basis.from_scale(Vector3(0.14, 1.46, 0.14))
	_add(i, "drum", Transform3D(roller, Vector3(at.x, i * h + 0.69, at.y + 0.39)), "wood")
	_add(i, "drum", Transform3D(roller, Vector3(at.x, i * h + 0.98, at.y - 0.49)), "oak")
	_box(i, Vector3(at.x, 0.735, at.y + 0.258), Vector3(1.13, 0.031, 0.33), "blue", Vector3(0.30, 0, 0))
	for z: float in [0.18, 0.31]:
		_box(i, Vector3(at.x, 0.755 - (z - 0.18) * 0.29, at.y + z), Vector3(1.125, 0.012, 0.018), "gold")
	_box(i, Vector3(at.x + 0.24, 0.79, at.y + 0.20), Vector3(0.23, 0.043, 0.057), "oak", Vector3(0, -0.25, 0))
	_block(i, at, Vector2(1.52, 1.08))
	_bound(i, Vector3(at.x, 0.64, at.y - 0.015), Vector3(1.54, 1.29, 1.08))
	_pew(i, at + Vector2(0, 0.97), 1.13)
