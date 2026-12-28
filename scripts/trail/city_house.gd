extends "res://scripts/trail/domestic_room.gd"
## The footprint and number of floors follow the lot. Public buildings have their own plans.

const City := preload("res://scripts/trail/capital_layout.gd")

var _half := 0.0
var _back := 0.0
var _front := 3.8
var _gallery_edge := -1.45
var _stair_side := -1.0


func build_room(id: String) -> void:
	var lot: Dictionary = City.data(id)
	var kind: String = lot["style"]
	var dimensions: Vector2 = lot["size"]
	var variant := absi(hash(id))
	var quarter := id.trim_prefix("quarter_").to_int() if id.begins_with("quarter_") else -1
	if quarter >= 0:
		variant = quarter
	var civic := kind in ["shrine", "archive", "yard"]
	_half = maxf(3.42, dimensions.x * 0.81 + 0.46)
	_back = -maxf(4.85, dimensions.y * 1.10 + 1.28)
	h = 3.15 + clampf((float(lot["h"]) - 4.3) * 0.13, 0.0, 0.43)
	var upper: bool = kind in ["inn", "tavern", "archive", "shrine", "rowhouse"] or (kind == "house" and lot["h"] >= 4.8)
	_stair_side = -1.0 if civic or kind in ["inn", "tavern"] or variant % 2 == 0 else 1.0
	_gallery_edge = City.HOUSE_GALLERY_EDGE if civic else -1.1 - float(variant % 3) * 0.31
	if quarter >= 0:
		# Street-front homes have shallower lofts. The rear blocks grow into deeper rooms.
		var block := floori(float(quarter) / 6.0)
		_gallery_edge -= float(block) * 0.25
		_back -= float(block) * 0.27
		_half += 0.18 if City.door_facing(id).y != 0.0 else 0.0
	atrium = Rect2()
	floors = [[_half, _back, _front]]
	stairs.clear()
	outside_yaw = City.door_yaw(id)
	if upper:
		stair_half = 0.76
		floors.append([_half, _back, _gallery_edge])
		stairs.append([_stair_side * (_half - 0.93), 2.12, _gallery_edge - 1.08])
	var wall := "trim" if civic else "plaster"
	var paving := "floor" if kind in ["archive", "shrine"] else "flagstone" if kind in ["shop", "yard"] else "wood"
	for i in floors.size():
		var level := Node3D.new()
		add_child(level)
		levels.append(level)
		_walls(i, wall, paving)
		_fit_windows(i, kind)
	_house_front(h * floors.size(), wall, 1.92)
	_flat_roof(h * floors.size(), "trim" if kind == "shrine" else "oak", 5)
	var beam := lerpf(_back - 0.02, _front + 0.02, 0.25)
	_pendant(0, Vector2(0, beam), h - 0.22, 1.46, 0.56)
	if upper:
		_stairway(0)
		_gallery_rail()
		_upper(kind, variant)
	_lower(kind, variant)
	_finish_fittings()
	windows.finish(self)
	_flush()


func _fit_windows(i: int, kind: String) -> void:
	var stained := kind in ["archive", "shrine"]
	for side: float in [-1.0, 1.0]:
		_open_window(i, Vector3(side * _half * 0.48, h * 0.61, _back + 0.014),
			Vector2(1.18, 1.90 if stained else 1.27), 0.0, stained, side > 0.0)
		if i == 0:
			_open_window(i, Vector3(side * (_half - 0.022), 1.66, 0.53), Vector2(0.98, 1.10), -side * PI * 0.5, false, side < 0.0)
	_wall_lantern(i, Vector3(0, h * 0.75, _back + 0.025), 0.0, 2.50)
	if i == 0:
		_wall_lantern(i, Vector3(_half - 0.03, h * 0.72, 1.96), -PI * 0.5, 2.45)


func _gallery_rail() -> void:
	var opening := stair_rect(0)
	var edge := _gallery_edge - 0.079
	for span: Vector2 in [Vector2(-_half + 0.10, opening.position.x - 0.035), Vector2(opening.end.x + 0.035, _half - 0.10)]:
		var width := span.y - span.x
		if width < 0.075:
			continue
		var x := (span.x + span.y) * 0.5
		_box(1, Vector3(x, -0.18, edge), Vector3(width, 0.27, 0.19), "oak")
		_box(1, Vector3(x, 0.76, edge), Vector3(width, 0.13, 0.16), "wood")
		_block(1, Vector2(x, edge), Vector2(width, 0.16))
		_bound(1, Vector3(x, 0.39, edge), Vector3(width, 0.79, 0.16))
		var posts := maxi(1, ceili(width / 0.42))
		for k in posts + 1:
			_round(1, Vector3(lerpf(span.x, span.y, float(k) / posts), 0.37, edge), Vector3(0.093, 0.75, 0.093), "oak")


func _lower(kind: String, variant: int) -> void:
	var opposite := -_stair_side
	var outer := Vector3(opposite * (_half - 0.12), 0, -3.96)
	var warmth := "red" if variant % 2 == 0 else "blue"
	_carpet(0, Vector2(0, 0.95), Vector2(1.73, 3.74), warmth)
	match kind:
		"inn":
			_counter(0, Vector2(1.22, -1.33), 2.77)
			_dining(0, Vector2(3.07, 0.62), 1.30, 0.84, PI * 0.5)
			_partition(0, Vector2.RIGHT, -2.83, Vector2(-_half + 1.83, _half), [Vector2(-0.90, 0.67), Vector2(2.39, 3.87)], "plaster")
			_shelf(0, 1.1, _back + 0.37, 1.65)
			_vessel(0, Vector2(-0.98, _back + 0.65), "Barrel")
		"tavern":
			_counter(0, Vector2(0.76, -1.63), 2.76)
			_dining(0, Vector2(2.91, 0.63), 1.41, 0.86, PI * 0.5, false)
			_dining(0, Vector2(-0.25, -3.93), 1.55, 0.88, 0.0, false)
			for x: float in [0.82, 1.85, 2.64]:
				_vessel(0, Vector2(x, _back + 0.50), "Barrel")
		"shop":
			_counter(0, Vector2(0.80, -1.68), 2.66)
			_partition(0, Vector2.RIGHT, -3.16, Vector2(-_half, _half), [Vector2(-2.30, -0.82)], "oak")
			_shelf(0, 1.48, _back + 0.45, 2.40)
			_vessel(0, Vector2(-2.65, -0.03), "Barrel")
			_vessel(0, Vector2(2.81, 0.47), "Jar")
		"archive":
			_counter(0, Vector2(-0.68, -1.64), 2.34)
			for x: float in [-1.40, 1.49, 4.22]:
				_shelf(0, x, _back + 0.49, 1.92)
			_shelf(0, 2.18, -3.62, 2.2)
			_dining(0, Vector2(3.85, 0.44), 1.31, 0.89, PI * 0.5)
		"shrine":
			_box(0, Vector3(0, 0.10, _back + 2.02), Vector3(4.60, 0.20, 3.10), "trim")
			_solid_box(0, Vector3(0, 0.48, _back + 1.64), Vector3(2.36, 0.65, 1.28), "dark")
			RoyalProps.place(levels[0], "RoyalHeirloom", Vector3(0, 0.805, _back + 1.64), Vector3.ONE * 0.63)
			_bound(0, Vector3(0, 1.23, _back + 1.64), Vector3(0.92, 0.85, 0.92))
			for side: float in [-1.0, 1.0]:
				_statue(0, side * 2.19, _back + 1.82)
			_pew(0, Vector2(2.58, 0.57), 1.35)
		"yard":
			_training_hall()
		_:
			_private_home(variant)
	if kind not in ["shrine", "yard"]:
		_hearth(0, outer, -opposite * PI * 0.5, 0.64 if kind in ["shop", "house", "rowhouse"] else 0.72)


func _private_home(variant: int) -> void:
	var side := -_stair_side
	var use := variant % 6
	match use:
		0:
			_dining(0, Vector2(side * (_half - 1.29), -0.25), 1.38, 0.85, PI * 0.5)
			_partition(0, Vector2.RIGHT, _back + 2.50, Vector2(-_half + 0.23, _half - 0.23), [Vector2(-0.72, 0.72)], "plaster")
			_shelf(0, 0.6, _back + 0.40, 1.57)
		1:
			_dining(0, Vector2(0, -2.0), 1.40, 0.81, 0.0, false)
			_counter(0, Vector2(side * (_half - 1.53), _back + 1.01), 2.2)
			_vessel(0, Vector2(side * (_half - 0.46), 2.48), "Barrel")
		2:
			_dining(0, Vector2(side * (_half - 1.12), 0.48), 1.30, 0.89, PI * 0.5)
			_pew(0, Vector2(0.0, _back + 1.20), 1.64)
			_shelf(0, side * (_half - 1.04), _back + 0.48, 1.33)
		3:
			_partition(0, Vector2.DOWN, side * (_half - 1.90), Vector2(_back, -1.32), [Vector2(-3.63, -2.27)], "oak")
			_dining(0, Vector2(0.0, 0.01), 1.56, 0.93)
			_shelf(0, 0.16, _back + 0.38, 1.7)
		4:
			_partition(0, Vector2.RIGHT, -1.51, Vector2(-_half + 1.85, _half - 1.85),
				[Vector2(-0.65, 0.87)], "plaster")
			_pew(0, Vector2(side * (_half - 1.39), 1.15), 1.43)
			_counter(0, Vector2(0.91, _back + 1.14), 1.81)
			_dining(0, Vector2(0.0, -3.07), 1.32, 0.82, 0.0, false)
		_:
			_partition(0, Vector2.RIGHT, _back + 1.89, Vector2(-_half + 0.14, _half - 0.14),
				[Vector2(-1.65, -0.24), Vector2(1.52, 2.73)], "oak")
			_shelf(0, -side * (_half - 1.18), _back + 0.44, 1.58)
			_dining(0, Vector2(side * 1.20, 0.52), 1.29, 0.80, PI * 0.5)
	if floors.size() == 1:
		_bed(0, -side * (_half - 1.04), _back + 1.40, "red", true)
	else:
		_vessel(0, Vector2(0, _back + 0.51), "Jar", 0.78)


func _upper(kind: String, variant: int) -> void:
	var colour := "blue" if variant % 2 == 0 else "red"
	var quiet_side := -_stair_side
	var far_corner := quiet_side * (_half - 1.08)
	var rear := _back + 1.24
	var aisle := _gallery_edge - 0.63
	_carpet(1, Vector2(0, aisle), Vector2(2.74, 0.95), colour)
	match kind:
		"archive":
			for factor: float in [-0.65, 0.0, 0.61]:
				_shelf(1, _half * factor, _back + 0.42, 1.64)
			_dining(1, Vector2(2.39, _back + 2.21), 1.46, 0.86)
		"shrine":
			_table(1, far_corner, rear, 1.52, 0.91, "linen")
			_shelf(1, -0.22, _back + 0.40, 1.68)
			_plant(1, far_corner, aisle)
		_:
			_bed(1, far_corner, rear, colour, true)
			if kind == "inn" or _half > 3.84 and variant % 3 == 0:
				_bed(1, quiet_side * (_half - 3.21), rear, colour, true)
			else:
				_shelf(1, -quiet_side * 0.70, _back + 0.38, 1.35)
			if _half > 4.25:
				_partition(1, Vector2.DOWN, quiet_side * 0.99, Vector2(_back, aisle - 0.17), [], "plaster")


func _training_hall() -> void:
	for side: float in [-1.0, 1.0]:
		for row in 3:
			var x := side * (2.9 + row * 1.48)
			var z := _back + 1.23 + 0.24 * (row % 2)
			RoyalProps.place(levels[0], "TrainingPell", Vector3(x, 0, z), Vector3.ONE, side * 0.15)
			_block(0, Vector2(x, z), Vector2(0.91, 0.91))
			_bound(0, Vector3(x, 0.82, z), Vector3(0.91, 1.64, 0.91))
		_pew(0, Vector2(side * (_half - 1.82), 0.78), 2.4)
