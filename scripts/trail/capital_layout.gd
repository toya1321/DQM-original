extends RefCounted

const ID := "grandia"
const HOUSE_PLAN := Rect2(-6.5, -8.0, 13.0, 11.8)
const HOUSE_GALLERY_EDGE := -2.0
const NAME := "王都グランディア"
const WALL := Rect2(97, -218, 73, 126)
const WEST_GATE := Vector2(97, -103)
const EAST_GATE := Vector2(170, -99)
const SQUARE := Vector2(133, -106)
const FOUNTAIN := Vector2(134, -139)
const FOUNTAIN_RADIUS := 3.82
const AVENUE_TREES := [Vector2(130, -152), Vector2(138, -152), Vector2(130, -159),
	Vector2(138, -159), Vector2(130, -173), Vector2(138, -173)]
const RIDGE := Vector2(85, -113)
const CONNECTION := [
	Vector2(88, -94), Vector2(93, -100), WEST_GATE, Vector2(105,-103), Vector2(113,-103),
	Vector2(121, -103), Vector2(127, -107), SQUARE, Vector2(141, -103),
	EAST_GATE, Vector2(173.4,-99), Vector2(173,-93), Vector2(164,-86), Vector2(146, -80), Vector2(146, -74),
	Vector2(149, -57), Vector2(150, -45),
]
const STREETS := [
	[Vector2(97,-103), Vector2(113,-103)],
	[Vector2(141,-103), Vector2(170,-99)],
	[Vector2(130.5,-131.15), Vector2(134,-144), Vector2(134,-190)],
	[Vector2(103,-166), Vector2(164,-166)],
	[Vector2(103,-128), Vector2(103,-174)],
	[Vector2(164,-105), Vector2(164,-174)],
	[Vector2(103,-128), Vector2(112.3,-130)],
	[WEST_GATE, Vector2(113, -103), Vector2(121, -103), Vector2(127, -107), SQUARE, Vector2(141, -103), EAST_GATE],
	[SQUARE, Vector2(133, -112), Vector2(134, -116), Vector2(132, -121), Vector2(132,-126), Vector2(130.5,-131.15)],
	[Vector2(121, -103), Vector2(118, -109), Vector2(119, -116), Vector2(123, -122), Vector2(130, -122)],
	[Vector2(141, -103), Vector2(145, -111), Vector2(145, -119), Vector2(141, -123), Vector2(133, -123)],
	[Vector2(113,-103),Vector2(112,-114),Vector2(113,-123),Vector2(112.2,-135),Vector2(112.5,-144),Vector2(118,-148),Vector2(130,-149)],
	[Vector2(145,-119),Vector2(147,-127),Vector2(147,-138),Vector2(146,-146),Vector2(140,-149),Vector2(130,-149)],
	[Vector2(112.3,-135),Vector2(118.2,-134),Vector2(125,-130),Vector2(130.5,-131.15),Vector2(137,-130.8),Vector2(146.5,-135)],
]
const LOTS := {
	"royal_inn": {"name":"月桂亭", "at":Vector2(123.9,-111.4),"size":Vector2(5.4,4.25),"h":5.4,"style":"inn","service":Vector2(0.65,-0.74),"action":"inn","roof":Color("#a46445")},
	"royal_shop": {"name":"市場の道具屋", "at":Vector2(137.4,-111.55),"size":Vector2(3.6,3.45),"h":3.7,"style":"shop","service":Vector2(0.65,-0.74),"action":"supply","roof":Color("#787f63")},
	"royal_tavern": {"name":"旅人の酒場", "at":Vector2(135.1,-100.05),"size":Vector2(5.4,3.35),"h":4.9,"front":Vector2.UP,"style":"tavern","service":Vector2(0.65,-0.74),"action":"tavern","roof":Color("#965b49")},
	"royal_fusion": {"name":"配合の祠", "at":Vector2(139.6,-120.0),"size":Vector2(5.9,4.45),"h":6.6,"style":"shrine","service":Vector2(0,-1.52),"action":"fusion","roof":Color("#4b6866")},
	"royal_archive": {"name":"王立図書館", "at":Vector2(126.0,-118.2),"size":Vector2(7.0,4.2),"h":6.2,"style":"archive","service":Vector2(-0.60,-0.64),"action":"archive","roof":Color("#586d8a")},
	"royal_arena": {"name":"騎士団の演習場", "at":Vector2(119.65,-126.7),"size":Vector2(8.8,4.9),"h":3.0,"style":"yard","roof":Color("#99836c")},
	"town_house_e": {"name":"民家", "at":Vector2(144.75,-107.0),"size":Vector2(3.6,3.4),"h":4.3,"style":"house","roof":Color("#a2694c")},
	"town_house_s": {"name":"民家", "at":Vector2(119.0,-98.25),"size":Vector2(4.5,3.6),"h":4.2,"front":Vector2.UP,"style":"house","roof":Color("#a57454")},
	"town_house_n": {"name":"民家", "at":Vector2(142.25,-128.7),"size":Vector2(4.15,4.3),"h":4.9,"front":Vector2.RIGHT,"style":"house","roof":Color("#878151")},
	"town_house_w": {"name":"民家", "at":Vector2(115.9,-113.15),"size":Vector2(3.6,4.0),"h":4.8,"front":Vector2.LEFT,"style":"house","roof":Color("#976046")},
	"upper_west_1": {"name":"民家","at":Vector2(108.7,-118.5),"size":Vector2(3.2,4.2),"h":7.5,"front":Vector2.RIGHT,"style":"rowhouse","roof":Color("#a76148")},
	"upper_west_2": {"name":"民家","at":Vector2(108.6,-128.0),"size":Vector2(3.75,5.1),"h":6.8,"front":Vector2.RIGHT,"style":"rowhouse","roof":Color("#787950")},
	"upper_west_3": {"name":"民家","at":Vector2(108.1,-143.5),"size":Vector2(3.5,5.6),"h":7.9,"front":Vector2.RIGHT,"style":"rowhouse","roof":Color("#92664b")},
	"upper_west_4": {"name":"民家","at":Vector2(116.15,-140.8),"size":Vector2(3.9,4.75),"h":7.8,"front":Vector2.LEFT,"style":"rowhouse","roof":Color("#596e79")},
	"upper_west_5": {"name":"民家","at":Vector2(115.8,-151.65),"size":Vector2(5.6,4.0),"h":7.0,"style":"rowhouse","roof":Color("#9e6a47")},
	"upper_north_1": {"name":"民家","at":Vector2(123.1,-151.5),"size":Vector2(4.75,3.7),"h":7.8,"style":"rowhouse","roof":Color("#8c7052")},
	"upper_north_2": {"name":"民家","at":Vector2(138.2,-152.15),"size":Vector2(5.1,3.4),"h":7.0,"style":"rowhouse","roof":Color("#657c6c")},
	"upper_north_3": {"name":"民家","at":Vector2(145.65,-152.0),"size":Vector2(4.3,3.95),"h":8.2,"style":"rowhouse","roof":Color("#a3644b")},
	"upper_east_1": {"name":"民家","at":Vector2(150.0,-144.0),"size":Vector2(3.15,4.35),"h":7.8,"front":Vector2.LEFT,"style":"rowhouse","roof":Color("#9a7149")},
	"upper_east_2": {"name":"民家","at":Vector2(150.0,-132.0),"size":Vector2(3.25,4.6),"h":6.8,"front":Vector2.LEFT,"style":"rowhouse","roof":Color("#736f57")},
	"lower_south_1": {"name":"民家","at":Vector2(108.4,-96.55),"size":Vector2(4.0,4.0),"h":6.1,"front":Vector2.UP,"style":"rowhouse","roof":Color("#a07153")},
	"lower_south_2": {"name":"民家","at":Vector2(126.4,-96.4),"size":Vector2(4.5,4.0),"h":6.5,"front":Vector2.UP,"style":"rowhouse","roof":Color("#8e6647")},
	"lower_south_3": {"name":"民家","at":Vector2(143.2,-95.7),"size":Vector2(4.4,3.6),"h":6.8,"front":Vector2.UP,"style":"rowhouse","roof":Color("#876f50")},
	"quarter_0": {"name":"民家","at":Vector2(102.0,-97.65),"size":Vector2(4.4,4.0),"h":6.1,"front":Vector2.UP,"style":"rowhouse","roof":Color("#a76148")},
	"quarter_1": {"name":"民家","at":Vector2(100.8,-114.0),"size":Vector2(4.4,4.0),"h":7.5,"front":Vector2.RIGHT,"style":"rowhouse","roof":Color("#596e79")},
	"quarter_2": {"name":"民家","at":Vector2(151.5,-114),"size":Vector2(4.4,4.0),"h":8.8,"front":Vector2.LEFT,"style":"rowhouse","roof":Color("#92664b")},
	"quarter_3": {"name":"民家","at":Vector2(158.5,-114),"size":Vector2(4.4,4.0),"h":6.8,"front":Vector2.RIGHT,"style":"rowhouse","roof":Color("#787950")},
	"quarter_4": {"name":"民家","at":Vector2(100.85,-122.0),"size":Vector2(4.4,4.0),"h":6.1,"front":Vector2.RIGHT,"style":"rowhouse","roof":Color("#9e6a47")},
	"quarter_5": {"name":"民家","at":Vector2(151.5,-122),"size":Vector2(4.4,4.0),"h":7.5,"front":Vector2.LEFT,"style":"rowhouse","roof":Color("#8c7052")},
	"quarter_6": {"name":"民家","at":Vector2(158.5,-122),"size":Vector2(4.4,4.0),"h":8.8,"front":Vector2.RIGHT,"style":"rowhouse","roof":Color("#a76148")},
	"quarter_7": {"name":"民家","at":Vector2(158.5,-130),"size":Vector2(4.4,4.0),"h":6.8,"front":Vector2.RIGHT,"style":"rowhouse","roof":Color("#596e79")},
	"quarter_8": {"name":"民家","at":Vector2(158.5,-138),"size":Vector2(4.4,4.0),"h":6.1,"front":Vector2.RIGHT,"style":"rowhouse","roof":Color("#92664b")},
	"quarter_9": {"name":"民家","at":Vector2(158.5,-146),"size":Vector2(4.4,4.0),"h":7.5,"front":Vector2.RIGHT,"style":"rowhouse","roof":Color("#787950")},
	"quarter_10": {"name":"民家","at":Vector2(108.5,-154),"size":Vector2(4.4,4.0),"h":8.8,"style":"rowhouse","roof":Color("#9e6a47")},
	"quarter_11": {"name":"民家","at":Vector2(151.5,-154),"size":Vector2(4.4,4.0),"h":6.8,"style":"rowhouse","roof":Color("#8c7052")},
	"quarter_12": {"name":"民家","at":Vector2(158.5,-154),"size":Vector2(4.4,4.0),"h":6.1,"front":Vector2.RIGHT,"style":"rowhouse","roof":Color("#a76148")},
	"quarter_13": {"name":"民家","at":Vector2(108.5,-162),"size":Vector2(4.4,4.0),"h":7.5,"front":Vector2.UP,"style":"rowhouse","roof":Color("#596e79")},
	"quarter_14": {"name":"民家","at":Vector2(117,-162),"size":Vector2(4.4,4.0),"h":8.8,"front":Vector2.UP,"style":"rowhouse","roof":Color("#92664b")},
	"quarter_15": {"name":"民家","at":Vector2(125,-162),"size":Vector2(4.4,4.0),"h":6.8,"front":Vector2.UP,"style":"rowhouse","roof":Color("#787950")},
	"quarter_16": {"name":"民家","at":Vector2(143,-162),"size":Vector2(4.4,4.0),"h":6.1,"front":Vector2.UP,"style":"rowhouse","roof":Color("#9e6a47")},
	"quarter_17": {"name":"民家","at":Vector2(151.5,-162),"size":Vector2(4.4,4.0),"h":7.5,"front":Vector2.UP,"style":"rowhouse","roof":Color("#8c7052")},
	"quarter_18": {"name":"民家","at":Vector2(158.5,-162),"size":Vector2(4.4,4.0),"h":8.8,"front":Vector2.UP,"style":"rowhouse","roof":Color("#a76148")},
	"royal_keep": {"name":"グランディア城", "at":Vector2(134,-203),"size":Vector2(16,9),"h":11.0,"style":"grandhall","roof":Color("#4a6a94")},
}
# Rooms reached from inside the castle; they have no building of their own.
const INTERIORS := {}
const ICONS := {
	"royal_inn":preload("res://assets/town/services/inn.svg"),
	"royal_shop":preload("res://assets/capital/supply.svg"),
	"royal_tavern":preload("res://assets/capital/tavern.svg"),
	"royal_fusion":preload("res://assets/capital/fusion.svg"),
	"royal_archive":preload("res://assets/capital/archive.svg"),
}

static var _entrance_paths: Array[Array] = []
static var _paths_by_lot: Dictionary[String, PackedVector2Array] = {}


static func inside(at: Vector2) -> bool:
	return WALL.grow(0.45).has_point(at)

static func is_room(id: String) -> bool:
	return INTERIORS.has(id) or LOTS.has(id)

static func data(id: String) -> Dictionary:
	return INTERIORS[id] if INTERIORS.has(id) else LOTS.get(id, {})

static func link_at(_room: String, _at: Vector2) -> String:
	return ""

static func door_facing(id: String) -> Vector2:
	return LOTS[id].get("front", Vector2.DOWN)


static func door_yaw(id: String) -> float:
	var front := door_facing(id)
	return atan2(front.x, front.y)


static func lot_rect(id: String) -> Rect2:
	var lot: Dictionary = LOTS[id]
	var size: Vector2 = lot["size"]
	if absf(door_facing(id).x) > 0.5:
		size = Vector2(size.y, size.x)
	return Rect2(lot["at"] - size * 0.5, size)


static func door(id: String) -> Vector2:
	var lot: Dictionary = LOTS[id]
	return lot["at"] + door_facing(id) * (lot["size"].y * 0.5 + 0.62)


static func outside(id: String) -> Vector2:
	return door(id) + door_facing(id) * 1.27


static func entrance_path(id: String) -> PackedVector2Array:
	if _paths_by_lot.has(id):
		return _paths_by_lot[id]
	var front := door_facing(id)
	var entrance := door(id)
	var step := outside(id) + front * 0.38
	var best := step
	var distance := 8.0
	for route: Array in STREETS:
		for i in range(1, route.size()):
			var nearest := Geometry2D.get_closest_point_to_segment(step, route[i - 1], route[i])
			if (nearest - entrance).dot(front) < 0.6:
				continue
			var gap := step.distance_to(nearest)
			if gap >= distance:
				continue
			var clear := true
			for neighbor: String in LOTS:
				if neighbor != id and _cuts_lot(step, nearest, lot_rect(neighbor).grow(0.43)):
					clear = false
					break
			if clear:
				distance = gap
				best = nearest
	var path := PackedVector2Array([entrance - front * 0.45, step, best])
	_paths_by_lot[id] = path
	return path


static func _cuts_lot(start: Vector2, end: Vector2, lot: Rect2) -> bool:
	if lot.has_point(start) or lot.has_point(end):
		return true
	var corners := [lot.position, Vector2(lot.end.x, lot.position.y), lot.end, Vector2(lot.position.x, lot.end.y)]
	for i in 4:
		if Geometry2D.segment_intersects_segment(start, end, corners[i], corners[(i + 1) % 4]) != null:
			return true
	return false


static func _prepare_entrance_paths() -> void:
	for id: String in LOTS:
		if id == "royal_keep" or not is_room(id):
			continue
		var path := entrance_path(id)
		for i in range(1, path.size()):
			if not path[i - 1].is_equal_approx(path[i]):
				var bounds := Rect2(path[i - 1], Vector2.ZERO).expand(path[i]).grow(1.6)
				_entrance_paths.append([bounds, path[i - 1], path[i]])


const KEEP_ENTRY_SITE := "enter_royal_keep"
const KEEP_DOOR_PLANE := 4.55
const TERRACE_X := 134.0
const TERRACE_FOOT := -179.0
const TERRACE_TREAD := 0.37
const TERRACE_HALF := 7.70
const TERRACE_COUNT := 30


static func terrace_step(at: Vector2) -> int:
	if absf(at.x - TERRACE_X) >= TERRACE_HALF:
		return -1
	var index := floori((TERRACE_FOOT - at.y) / TERRACE_TREAD)
	return index if index >= 0 and index < TERRACE_COUNT else -1


static func crosses_keep_entrance(before: Vector2, after: Vector2) -> bool:
	var keep: Vector2 = LOTS["royal_keep"]["at"]
	var threshold := keep.y + KEEP_DOOR_PLANE
	if after.y >= before.y or after.y > threshold or after.y < threshold - 1.2:
		return false
	var crossing := clampf((threshold - before.y) / (after.y - before.y), 0.0, 1.0)
	return absf(lerpf(before.x, after.x, crossing) - keep.x) < 1.60


static func site(at: Vector2) -> String:
	for id: String in LOTS:
		if id != "royal_keep" and is_room(id) and at.distance_to(door(id)) < 1.16:
			return "door:" + id
	return ""

static func _urban_grade(z: float) -> float:
	# A level town, and one broad flight up to the castle terrace.
	return 3.0 + 4.0 * smoothstep(179.0, 190.0, -z)


static func approach_height(at: Vector2, terrain: float) -> float:
	if at.x < 68 or at.x > WALL.end.x + 14.0 or at.y > -80 or at.y < WALL.position.y - 16.0:
		return terrain
	var slope := smoothstep(WALL.position.x - 7.0, WALL.position.x, at.x) * (1.0 - smoothstep(WALL.end.x, WALL.end.x + 12.0, at.x))
	slope *= smoothstep(WALL.position.y - 14.0, WALL.position.y, at.y) * (1.0 - smoothstep(WALL.end.y, -81.0, at.y))
	var ridge := (at - RIDGE) / Vector2(15,9.5)
	var viewpoint := 4.85 * exp(-ridge.length_squared()*2.6)
	return lerpf(terrain + viewpoint, _urban_grade(at.y), slope)


static func pavement(at: Vector2) -> float:
	if not WALL.grow(2.6).has_point(at):
		return 0.0
	var edge := ((at-SQUARE)/Vector2(5.6,3.9)).length()*3.9-3.9
	edge=minf(edge,((at-Vector2(134,-139))/Vector2(13.0,10.5)).length()*10.5-10.5)
	edge=minf(edge,((at-Vector2(134,-194))/Vector2(16.0,4.0)).length()*4.0-4.0)
	edge=minf(edge,((at-Vector2(130.2,-131.4))/Vector2(5.2,1.9)).length()*1.9-1.9)
	for route: Array in STREETS:
		for i in range(1,route.size()):
			var closest := Geometry2D.get_closest_point_to_segment(at,route[i-1],route[i])
			edge=minf(edge,at.distance_to(closest)-1.7)
	if _entrance_paths.is_empty():
		_prepare_entrance_paths()
	for path: Array in _entrance_paths:
		var bounds: Rect2 = path[0]
		if bounds.has_point(at):
			var near := Geometry2D.get_closest_point_to_segment(at, path[1], path[2])
			edge = minf(edge, at.distance_to(near) - 0.90)
	return 1.0-smoothstep(-0.22,0.7,edge)
