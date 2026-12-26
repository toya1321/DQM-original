extends "res://scripts/trail/castle_room.gd"
# A tall two-storey town house: hall below, gallery and stair above.

const City := preload("res://scripts/trail/capital_layout.gd")


func _init() -> void:
	h = 3.4
	floors = [[6.5, -8.0, 3.8], [6.5, -8.0, -2.0]]
	stairs = [[-5.3, 2.0, -3.6]]
	stair_half = 0.9
	atrium = Rect2()


func build_room(id: String) -> void:
	var data: Dictionary = City.data(id)
	var kind: String = data["style"]
	var variant := absi(hash(id))
	for i in 2:
		var level := Node3D.new()
		add_child(level)
		levels.append(level)
		_shell(i, kind)
	_stairway(0)
	_front_wall(0, "trim", 0.75)
	_front_wall(1, "trim", 0.0)
	_downstairs(id, kind, variant)
	_upstairs(kind, variant)
	_flush()


func _shell(i: int, kind: String) -> void:
	var half: float = floors[i][0]
	var back: float = floors[i][1]
	var front: float = floors[i][2]
	var grand := kind in ["archive", "shrine"]
	var hole := stair_rect(0) if i == 1 else Rect2()
	var x := -half
	while x < half - 0.1:
		var z := back
		while z < front - 0.05:
			var cell := Rect2(x, z, minf(1.0, half - x), minf(1.0, front - z))
			if not hole.has_area() or not hole.has_point(cell.get_center()):
				_box(i, Vector3(cell.get_center().x, -0.1, cell.get_center().y), Vector3(cell.size.x, 0.2, cell.size.y), "floor" if grand else "wood")
				if i == 1:
					_box(i, Vector3(cell.get_center().x, -0.24, cell.get_center().y), Vector3(cell.size.x, 0.08, cell.size.y), "trim")
			z += 1.0
		x += 1.0
	_box(i, Vector3(0, h * 0.5, back - 0.2), Vector3(half * 2.0 + 0.8, h, 0.4), "wall" if grand else "trim")
	for side in [-1.0, 1.0]:
		_box(i, Vector3(side * (half + 0.2), h * 0.5, (back + 3.8) * 0.5), Vector3(0.4, h, 3.8 - back), "wall" if grand else "trim")
		for k in 4:
			_box(i, Vector3(side * (half - 0.08), h * 0.5, back + 0.2 + k * 3.8), Vector3(0.24, h, 0.3), "wood")
		_box(i, Vector3(side * (half - 0.1), h - 0.18, (back + 3.8) * 0.5), Vector3(0.28, 0.3, 3.8 - back), "wood")
	_box(i, Vector3(0, h - 0.18, back + 0.12), Vector3(half * 2.0, 0.3, 0.28), "wood")
	_box(i, Vector3(0, 0.16, back + 0.08), Vector3(half * 2.0, 0.32, 0.14), "dark")
	for k in 5:
		var px := -half + half * 2.0 * k / 4.0
		_box(i, Vector3(px, h * 0.5, back + 0.12), Vector3(0.28, h, 0.24), "wood")
		if k < 4:
			var wx := px + half / 4.0
			_add(i, "quad", Transform3D(Basis.from_scale(Vector3(1.0, 1.9, 1)), Vector3(wx, i * h + 1.7, back + 0.03)), "glass")
			_box(i, Vector3(wx, 0.68, back + 0.16), Vector3(1.25, 0.12, 0.3), "wood")
			_sconce(i, Vector3(px + 0.25, 2.0, back + 0.3))
	if i == 0:
		for side in [-1.0, 1.0]:
			_box(i, Vector3(side * (half + 0.62) * 0.5, 0.28, 3.9), Vector3(half - 0.62, 0.56, 0.22), "dark")
	else:
		# Railing along the open edge of the gallery.
		_box(i, Vector3(1.05, 0.72, front - 0.08), Vector3(10.9, 0.12, 0.14), "wood")
		_box(i, Vector3(1.05, -0.2, front - 0.02), Vector3(10.9, 0.34, 0.18), "wood")
		for k in 22:
			_box(i, Vector3(-4.3 + k * 0.51, 0.36, front - 0.08), Vector3(0.1, 0.7, 0.1), "wood")
	var light := OmniLight3D.new()
	light.position = Vector3(0, i * h + 2.5, -2.0 if i == 0 else -5.0)
	light.light_color = Color("#ffd6a2")
	light.light_energy = 0.7
	light.omni_range = 9.0
	levels[i].add_child(light)


func _counter(z: float, x: float) -> void:
	_box(0, Vector3(x, 0.21, z), Vector3(3.2, 0.42, 0.5), "wood")
	_box(0, Vector3(x, 0.45, z), Vector3(3.4, 0.08, 0.66), "dark")
	for k in 3:
		_box(0, Vector3(x - 1.05 + k * 1.05, 0.21, z + 0.27), Vector3(0.8, 0.28, 0.04), "trim")
	_block(0, Vector2(x, z), Vector2(3.3, 0.56))


func _downstairs(id: String, kind: String, variant: int) -> void:
	var colour := "red" if variant % 2 == 0 else "blue"
	_carpet(0, Vector2(0, 0.7), Vector2(2.4, 4.6), colour)
	_chandelier(0, 0.0, 0.2)
	match kind:
		"inn", "tavern", "shop", "archive":
			_counter(-1.5 if kind == "inn" else -1.75, -0.7 if kind == "archive" else 0.7)
			for k in 4:
				_shelf(0, -3.6 + k * 2.6, -7.6, 2.2)
		"shrine":
			_box(0, Vector3(0, 0.3, -5.0), Vector3(2.6, 0.6, 1.4), "dark")
			_round(0, Vector3(0, 1.1, -5.0), Vector3(0.9, 0.9, 0.9), "water", "ball")
			_block(0, Vector2(0, -5.0), Vector2(2.7, 1.5))
			for side in [-1.0, 1.0]:
				_column(0, side * 2.8, -4.0)
				_statue(0, side * 3.0, -6.8)
		_:
			# A home: dining table, kitchen hearth and cupboards.
			var flip := 1.0 if variant % 2 == 0 else -0.4
			_table(0, 3.4 * flip, -0.8, 1.8, 1.2, "linen")
			_chair(0, 3.4 * flip - 1.25, -0.8, 1.0)
			_chair(0, 3.4 * flip + 1.25, -0.8, -1.0)
			_round(0, Vector3(3.4 * flip, 0.75, -0.8), Vector3(0.3, 0.26, 0.3), "gold", "cone")
			_shelf(0, -2.0, -7.6, 2.2)
			_shelf(0, 1.0 + variant % 2, -7.6, 1.8)
			_plant(0, -3.4, -5.0)
	if kind in ["inn", "tavern"]:
		for spot: Vector2 in [Vector2(-2.9, -0.2), Vector2(3.6, 0.3), Vector2(3.6, -4.6)]:
			_table(0, spot.x, spot.y, 1.3, 1.0)
			_chair(0, spot.x - 1.0, spot.y, 1.0)
			_chair(0, spot.x + 1.0, spot.y, -1.0)
	if kind != "shrine":
		# Hearth on the east wall.
		_box(0, Vector3(6.1, 1.0, -4.0), Vector3(0.7, 2.0, 2.0), "dark")
		_box(0, Vector3(5.73, 0.55, -4.0), Vector3(0.08, 1.1, 1.2), "black")
		_box(0, Vector3(5.9, 2.75, -4.0), Vector3(0.45, 1.5, 1.3), "wall")
		for k in 4:
			_round(0, Vector3(5.65, 0.3, -4.4 + k * 0.27), Vector3(0.18, 0.45, 0.18), "flame", "cone")
		_block(0, Vector2(6.0, -4.0), Vector2(1.0, 2.1))


func _upstairs(kind: String, variant: int) -> void:
	var colour := "blue" if variant % 2 == 0 else "red"
	_carpet(1, Vector2(1.0, -4.4), Vector2(4.0, 2.6), colour)
	_bed(1, 4.6, -6.4, colour)
	if kind == "inn" or variant % 3 == 0:
		_bed(1, 1.8, -6.4, colour)
	_shelf(1, -1.4, -7.6, 2.0)
	_table(1, -2.4, -4.6, 1.4, 0.9, "linen")
	_chair(1, -3.5, -4.6, 1.0)
	_plant(1, 5.8, -2.8)
