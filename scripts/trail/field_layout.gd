extends RefCounted

const City := preload("res://scripts/trail/capital_layout.gd")
const Town := preload("res://scripts/trail/town_layout.gd")

# Locations and save data remain in map coordinates. World units determine
# how large the field is next to actors, and how long it takes to cross.
const PLANAR_SCALE := 2.05
const WORLD_SCALE := Vector3(PLANAR_SCALE, 1.7, PLANAR_SCALE)
const BOUNDS := Rect2(-108, -236, 298, 290)
const VILLAGE := Town.VILLAGE_NAME
const FOREST := "静寂の森"
const VALLEY := "古びた石碑の谷"
const BROOK := "小川のほとり"
const ABBEY := "森の古聖堂"
const KINGDOM := "中央王領・街道"
const COAST := "潮風の湾岸・断崖の街道"
const WINDMILL := "風車の丘"
const VILLAGE_BOUNDS := Town.FIELD_BOUNDS
const ABBEY_BOUNDS := Rect2(-52, -54, 9, 9)
const KINGDOM_GATE := City.WEST_GATE
const COAST_LOOKOUT := Vector2(150, -45)
const COAST_WATER_LEVEL := 0.55
const EAST_ROAD := [Vector2(56,-86),Vector2(63,-91),Vector2(69,-92),Vector2(83,-97)] + City.CONNECTION
const TERRACE := Rect2(35, -53, 23, 22)
const WATCH := Rect2(-56, -103, 20, 16)
const QUARRY := Rect2(88, -38, 14, 18)
const SHELVES := [
	[TERRACE, 9.5], [WATCH, 11.0], [QUARRY, 12.6],
]
const LAKE_CENTER := Vector2(-13, -140)
const LAKE_RADII := Vector2(17, 10)
const LAKE_LEVEL := 2.55
const MOSS := "苔むす旧街道"
const LAKE := "月映りの湖"
const CUT := "琥珀の採石場"
const MEADOW := "花風の草原"
const MEADOW_COVE := Vector2(18, 36.5)
const MEADOW_STEP := MEADOW_COVE + Vector2(0, 1.77)
const RIVER_LEVEL := 1.0
const FALL_X := 60.4
const FALL_TOP := 10.4
const HEADWALL_RISE := 3.6
const SPRING_RADII := Vector2(4.4, 2.3)
const BRIDGES := [-88.0, -32.0, 31.0]
const BRIDGE_HALF_SPAN := 6.75
const BRIDGE_HALF_DECK := 1.57
const BRIDGE_RAIL_X := 1.52
const BRIDGE_COURSES := 54
const RIM_TOE := -0.96
const RIM_TOP := 1.06
const ROUTES := [
	EAST_ROAD,
	[Vector2(-53, -46), Vector2(-49, -46), Vector2(-47.7, -49.0)],
	[Vector2(-1, 13), Vector2(1, 2), Vector2(-2, -9), Vector2(0, -24), Vector2(3, -36), Vector2(-5, -50), Vector2(-14, -57), Vector2(-32, -64)],
	[Vector2(-1, 4), Vector2(-13, 4), Vector2(-26, -3), Vector2(-38, -13), Vector2(-45, -29), Vector2(-40, -44), Vector2(-32, -56), Vector2(-32, -66), Vector2(-32, -88), Vector2(-37, -90)],
	[Vector2(-38, -13), Vector2(-34, -27), Vector2(-19, -31), Vector2(-8, -26), Vector2(0, -24)],
	[Vector2(-45, -29), Vector2(-53, -39), Vector2(-53, -53), Vector2(-45, -60), Vector2(-32, -64)],
	[Vector2(2, 8), Vector2(18, 4), Vector2(24, -6), Vector2(28, -17), Vector2(36, -24), Vector2(43, -29.3)],
	[Vector2(28, -17), Vector2(28, -30), Vector2(28, -53), Vector2(31, -64), Vector2(31, -86), Vector2(19, -95), Vector2(4, -92), Vector2(-14, -84), Vector2(-32, -86)],
	[Vector2(-5, -50), Vector2(9, -54), Vector2(20, -51), Vector2(28, -53)],
	[Vector2(43, -29.3), Vector2(60, -28), Vector2(64, -38), Vector2(60, -43), Vector2(64, -56), Vector2(52, -63), Vector2(42, -63), Vector2(31, -64)],
	[Vector2(-32, -86), Vector2(-48, -85.3), Vector2(-61, -90), Vector2(-63, -104), Vector2(-48, -110), Vector2(-25, -107), Vector2(-10, -97), Vector2(4, -92)],
	[Vector2(19, -95), Vector2(30, -101), Vector2(48, -97), Vector2(56, -86), Vector2(51, -81)],
	[Vector2(43, -33), Vector2(44, -44), Vector2(51, -46), Vector2(56, -43)],
	[Vector2(-48, -89), Vector2(-47, -97), Vector2(-42, -98)],
	[Vector2(-53, -39), Vector2(-63, -34), Vector2(-75, -33), Vector2(-85, -38), Vector2(-96, -48), Vector2(-96, -57), Vector2(-88, -63), Vector2(-88, -87), Vector2(-76, -96), Vector2(-61, -90)],
	[Vector2(-75, -33), Vector2(-81, -23), Vector2(-94, -22), Vector2(-100, -32), Vector2(-96, -48)],
	[Vector2(-88, -87), Vector2(-88, -105), Vector2(-71, -119), Vector2(-58, -130), Vector2(-39, -138), Vector2(-30, -151), Vector2(-12, -155), Vector2(7, -150), Vector2(12, -137), Vector2(9, -127), Vector2(-12, -123), Vector2(-31, -126), Vector2(-39, -138)],
	[Vector2(-48, -110), Vector2(-37, -115), Vector2(-31, -126)],
	[Vector2(12, -137), Vector2(26, -128), Vector2(32, -114), Vector2(30, -101)],
	[Vector2(64, -38), Vector2(73, -33), Vector2(80, -24), Vector2(87, -15), Vector2(95, -16), Vector2(95, -18.45)],
	[Vector2(80, -24), Vector2(79, -42), Vector2(86, -49), Vector2(97, -48), Vector2(103, -40), Vector2(103, -19), Vector2(95, -16)],
	[Vector2(95, -22), Vector2(95, -29), Vector2(93, -34), Vector2(98, -34)],
	[Vector2(18, 4), Vector2(31, 11), Vector2(56, 17), Vector2(72, 12), Vector2(83, 1), Vector2(87, -15)],
	[Vector2(-1, 13), Town.FIELD_GATE, Vector2(3, 21), Vector2(17, 26), Vector2(18, 35), Vector2(29, 44), Vector2(43, 42), Vector2(54, 30), Vector2(56, 17)],
	[Vector2(4, 30), Vector2(-9, 36), Vector2(-26, 39), Vector2(-39, 34), Vector2(-45, 25), Vector2(-37, 15), Vector2(-26, -3)],
	[Vector2(13, 39), Vector2(4, 46), Vector2(-12, 46), Vector2(-26, 39)],
	[Vector2(16.9, 40.2), Vector2(18.0, 39.45), MEADOW_STEP, MEADOW_COVE],
]
const LADDER_SITES := [
	{"name": "風見の段丘", "foot": Vector2(43, -29.35), "top": Vector2(43, -32.9)},
	{"name": "風見の段丘", "foot": Vector2(59.65, -43), "top": Vector2(56.0, -43)},
	{"name": "星読みの廃塔", "foot": Vector2(-48, -85.35), "top": Vector2(-48, -88.9)},
	{"name": CUT, "foot": Vector2(95, -18.45), "top": Vector2(95, -22.0)},
]
# Ground pickups give one item. Their recorded counts are also kept for legacy save migration.
const LOOT := {
	"capital_wall_cache": {"at":Vector2(147.4,-130.7),"item":"magic_water","count":2,"chest":true},
	"capital_ridge_herb": {"at":Vector2(95.1,-110.5),"item":"herb","count":1},
	"coast_beacon_dew": {"at":Vector2(149.1,-49.0),"item":"dew","count":1},

	"hill_herb":     {"at": Vector2(-3, 5.5), "item": "herb", "count": 1},
	"hill_dew":      {"at": Vector2(4.2, -18), "item": "dew", "count": 1},
	"grove_fruit":   {"at": Vector2(-22, -6), "item": "fruit", "count": 2},
	"grove_herb":    {"at": Vector2(-35, -21), "item": "herb", "count": 2},
	"grove_cache":   {"at": Vector2(-48, -35), "item": "revive", "count": 1, "chest": true},
	"grove_dew":     {"at": Vector2(-54, -51), "item": "dew", "count": 1},
	"arch_herb":     {"at": Vector2(5, -38), "item": "antidote", "count": 2},
	"cairn_dew":     {"at": Vector2(-8, -55), "item": "needle", "count": 2},
	"slope_fruit":   {"at": Vector2(30, -16), "item": "fruit", "count": 2},
	"slope_herb":    {"at": Vector2(62, -32), "item": "moonwort", "count": 1},
	"terrace_dew":   {"at": Vector2(44, -43), "item": "dew", "count": 1},
	"terrace_cache": {"at": Vector2(49, -48), "item": "magic_water", "count": 3, "chest": true},
	"east_cache":    {"at": Vector2(62, -55), "item": "strong_herb", "count": 3, "chest": true},
	"west_bridge":   {"at": Vector2(-36.5, -78.5), "item": "fruit", "count": 2},
	"river_dew":     {"at": Vector2(48, -66), "item": "dew", "count": 2},
	"falls_cache":   {"at": Vector2(50, -83.1), "item": "cure", "count": 2, "chest": true},
	"north_herb":    {"at": Vector2(29, -99), "item": "herb", "count": 2},
	"north_fruit":   {"at": Vector2(-22, -91), "item": "fruit", "count": 3},
	"tower_cache":   {"at": Vector2(-43, -99), "item": "spell_powder", "count": 3, "chest": true},
	"tower_herb":    {"at": Vector2(-50, -94), "item": "herb", "count": 2},
	"ring_cache":    {"at": Vector2(-4, -101), "item": "revive", "count": 2, "chest": true},
	"moss_arch":     {"at": Vector2(-82, -29), "item": "herb", "count": 2},
	"moss_court":    {"at": Vector2(-94, -25), "item": "attack_boost", "count": 3, "chest": true},
	"moss_bridge":   {"at": Vector2(-92, -82), "item": "fruit", "count": 2},
	"lake_west":     {"at": Vector2(-35, -140), "item": "dew", "count": 1},
	"lake_outlook":  {"at": Vector2(-14, -153), "item": "magic_water", "count": 4, "chest": true},
	"lake_east":     {"at": Vector2(9, -137), "item": "herb", "count": 3},
	"cut_ramp":      {"at": Vector2(84, -22), "item": "herb", "count": 2},
	"cut_shelf":     {"at": Vector2(98, -33), "item": "attack_boost", "count": 4, "chest": true},
	"cut_wagons":    {"at": Vector2(93, -47), "item": "fruit", "count": 3},
	"meadow_turn":   {"at": Vector2(-9, 35), "item": "herb", "count": 2},
	"meadow_mill":   {"at": Vector2(31, 38), "item": "fruit", "count": 4, "chest": true},
	"meadow_grove":  {"at": Vector2(-33, 35), "item": "dew", "count": 2},
	"meadow_cove":   {"at": MEADOW_COVE - Vector2(0, 0.32), "item": "cure", "count": 2, "chest": true},
	"camp_rotten":   {"at": Vector2(5, 13), "item": "rotten_meat", "count": 2},
	"hill_mystery":  {"at": Vector2(1, -28), "item": "mystery_meat", "count": 2},
	"terrace_bone":  {"at": Vector2(47, -45), "item": "bone_meat", "count": 2},
	"lake_marbled":  {"at": Vector2(-11, -151), "item": "marbled_meat", "count": 2, "chest": true},
	"cut_premium":   {"at": Vector2(100, -35), "item": "premium_meat", "count": 1, "chest": true},
	"moss_mystery":  {"at": Vector2(-92, -28), "item": "choice_mystery", "count": 2, "chest": true},
	"north_choice":  {"at": Vector2(27, -98), "item": "choice_herb", "count": 2},
	"north_premium": {"at": Vector2(25, -96), "item": "premium_herb", "count": 1, "chest": true},
}
const DISTRICT_LABELS := {
	VILLAGE: Vector2(0, 21), "若葉の丘": Vector2(-4, -5), BROOK: Vector2(18, -13),
	FOREST: Vector2(-34, -27), ABBEY: Vector2(-47.7, -50), "風見の段丘": Vector2(46, -42),
	VALLEY: Vector2(10, -70), "星読みの廃塔": Vector2(-28, -97),
	MOSS: Vector2(-90, -36), LAKE: Vector2(-13, -138),
	CUT: Vector2(88, -32), WINDMILL: Vector2(29, 40), MEADOW: Vector2(-12, 41),
	City.NAME: Vector2(134, -150), "潮風の湾岸": Vector2(149, -43),
}

const LADDER_RUNOUT := 2.35
const PATH_BUCKET_SIZE := 12.0
const PATH_SEARCH_RADIUS := 16.0

static var _path_buckets: Dictionary[Vector2i, PackedVector2Array] = {}


static func map_point(world: Vector3) -> Vector2:
	return Vector2(world.x, world.z) / PLANAR_SCALE


static func zone(at: Vector2) -> String:
	if City.inside(at):
		return City.NAME
	if VILLAGE_BOUNDS.has_point(at):
		return VILLAGE
	if ABBEY_BOUNDS.has_point(at):
		return ABBEY
	if at.x >= 132.0 and at.y > -89.0:
		return COAST
	if at.x >= 106.0 or (at.x>=81.0 and at.y < -92.0 and at.y > -128.0):
		return KINGDOM
	if at.distance_squared_to(Vector2(31, 41)) < 130.0:
		return WINDMILL
	if at.y < -116:
		return LAKE
	if at.x < -68:
		return MOSS
	if at.x > 72 and at.y < 8.0:
		return CUT
	if at.y > 32:
		return MEADOW
	if at.y < -84:
		return "星読みの廃塔"
	if at.y < -57:
		return VALLEY
	if at.x > 24 and at.y < -9:
		return "風見の段丘"
	if at.x < -18:
		return FOREST
	if at.x > 8.75 and at.y < 3.0 and at.y > -29:
		return BROOK
	return "若葉の丘"


static func river_axis(x: float) -> float:
	return -72.5 + sin(x * 0.105) * 3.25 + cos(x * 0.043) * 1.2


static func river_width(x: float) -> float:
	return 3.0 + sin(x * 0.19) * 0.40 + 1.15 * exp(-pow((x - 53.0) * 0.115, 2))


static func river_bank_top(x: float) -> float:
	return minf(6.12, river_width(x) + 2.22)


static func headwall_front(z: float) -> float:
	var gap := z - river_axis(FALL_X)
	return FALL_X + absf(gap) * 0.16 + sin(gap * 0.43) * 0.62


static func headwall_weight(at: Vector2) -> float:
	return (1.0 - smoothstep(10.7, 20.4, absf(at.y - river_axis(FALL_X)))) * (1.0 - smoothstep(76, 95, at.x))


static func spring_center() -> Vector2:
	return Vector2(FALL_X + 6.2, river_axis(FALL_X))


static func coast_edge(z: float) -> float:
	return 155.0 + 1.5 * sin((z + 46.0) * 0.12)


static func coast_weight(at: Vector2) -> float:
	return smoothstep(-94.0, -78.0, at.y)


static func bridge_distance(x: float) -> float:
	var distance := INF
	for bridge: float in BRIDGES:
		distance = minf(distance, absf(x - bridge))
	return distance


static func lake_radius(at: Vector2) -> float:
	return ((at - LAKE_CENTER) / LAKE_RADII).length()


static func bridge_rect(x: float) -> Rect2:
	return Rect2(
		Vector2(x - BRIDGE_HALF_DECK, river_axis(x) - BRIDGE_HALF_SPAN),
		Vector2(BRIDGE_HALF_DECK, BRIDGE_HALF_SPAN) * 2.0
	)


static func bridge_course_z(x: float, course: int) -> float:
	return river_axis(x) - BRIDGE_HALF_SPAN + course * (2.0 * BRIDGE_HALF_SPAN / BRIDGE_COURSES)


static func rim_distance(at: Vector2, shelf: Rect2) -> float:
	var inside: Vector2 = shelf.size * 0.5 - (at - shelf.get_center()).abs()
	return minf(inside.x, inside.y)


static func barrier(at: Vector2, margin: float) -> bool:
	if coast_weight(at) > 0.92 and at.x > coast_edge(at.y) - 0.65 - margin:
		return true
	if at.y < -126 and lake_radius(at) < 1.045 + margin / LAKE_RADII.y:
		return true
	var river_gap := absf(at.y - river_axis(at.x))
	if at.x <= FALL_X + 1.0 and river_gap < river_bank_top(at.x) + margin:
		var deck := false
		for x: float in BRIDGES:
			var route := bridge_rect(x)
			route = route.grow_individual(-margin, margin, -margin, margin)
			if route.has_point(at):
				deck = true
				break
		if not deck:
			return true
	var headwall := at.x - headwall_front(at.y)
	if headwall_weight(at) > 0.67 and headwall > 0.10 - margin and headwall < HEADWALL_RISE - 0.42 + margin:
		return true
	for shelf: Array in SHELVES:
		var distance := rim_distance(at, shelf[0])
		if distance > RIM_TOE - margin and distance < RIM_TOP + margin:
			return true
	return false


static func natural_height(at: Vector2, original: float) -> float:
	var outer := smoothstep(12.0, 33.0, absf(at.x)) + smoothstep(28.0, 53.0, -at.y)
	var rolls := sin(at.x * 0.083 + at.y * 0.037) * 1.12 + cos(at.x * 0.091 - at.y * 0.095) * 0.63
	var ground := original + clampf(outer, 0, 1) * (1.58 + rolls)
	var river_gap := absf(at.y - river_axis(at.x))
	var river_strength := 1.0 - smoothstep(FALL_X, FALL_X + HEADWALL_RISE, at.x)
	var lip := river_bank_top(at.x)
	if river_gap < lip + 1.0 and river_strength > 0.0:
		var channel := smoothstep(river_width(at.x) * 0.76, lip, river_gap)
		var bank := lerpf(RIVER_LEVEL - 1.48, maxf(ground, 2.95), channel)
		ground = lerpf(ground, bank, river_strength * (1.0 - smoothstep(lip, lip + 1.0, river_gap)))
	if at.x > FALL_X - 1.0:
		var face := at.x - headwall_front(at.y)
		var ridge := smoothstep(0.0, HEADWALL_RISE, face) * headwall_weight(at)
		var gap := at.y - river_axis(FALL_X)
		var strata := sin(gap * 0.52) * 0.56 + sin((at.x - FALL_X) * 0.37) * 0.39
		var summit := FALL_TOP + lerpf(0.0, strata, smoothstep(2.4, 6.2, absf(gap)))
		ground = lerpf(ground, summit, ridge)
		var shoulders := smoothstep(2.8, 5.0, absf(gap)) * smoothstep(0.15, 0.75, face)
		shoulders *= 1.0 - smoothstep(2.5, 3.02, face)
		ground += _rock_relief(at) * shoulders * headwall_weight(at)
		var spring := ((at - spring_center()) / SPRING_RADII).length()
		ground -= 0.44 * (1.0 - smoothstep(0.66, 1.04, spring)) * ridge
	if at.y < -124:
		var radius := lake_radius(at)
		var lake_bank := lerpf(LAKE_LEVEL - 1.94, maxf(ground, LAKE_LEVEL + 0.65), smoothstep(0.77, 1.07, radius))
		ground = lerpf(ground, lake_bank, 1.0 - smoothstep(1.12, 1.30, radius))
	if at.x > 70:
		var cut_edge := smoothstep(70, 86, at.x) * (1.0 - smoothstep(19.0, 48.0, absf(at.y + 34.0)))
		ground += (1.10 + sin(at.y * 0.13) * 0.64) * cut_edge
	if at.y > 26:
		var rise := smoothstep(26, 46, at.y) * (1.0 - smoothstep(9.0, 34.0, absf(at.x - 30.0)))
		ground += rise * 2.45
	for definition in SHELVES:
		var rim := rim_distance(at, definition[0])
		if rim > -2.3:
			ground = lerpf(ground, definition[1], smoothstep(RIM_TOE, RIM_TOP, rim))
			var scarp := smoothstep(RIM_TOE, -0.50, rim) * (1.0 - smoothstep(0.53, RIM_TOP, rim))
			ground += _rock_relief(at) * scarp
	if at.x > 144.0 and at.y > -94.0:
		var shore := smoothstep(-4.1, 3.0, at.x - coast_edge(at.y)) * coast_weight(at)
		ground = lerpf(ground, COAST_WATER_LEVEL - 1.7, shore)
	return City.approach_height(at,ground)


static func _rock_relief(at: Vector2) -> float:
	return sin(at.x * 1.96 + at.y * 1.49) * 0.74 + cos(at.x * 0.71 - at.y * 2.18) * 0.55


static func ladder_lip(foot: Vector3, top: Vector3) -> Vector3:
	var toward := Vector3(top.x - foot.x, 0, top.z - foot.z).normalized()
	return top - toward * LADDER_RUNOUT


static func village_grade(at: Vector2, ground: float) -> float:
	var width := 1.0 - smoothstep(15.5, 19.0, absf(at.x))
	var length := smoothstep(14.8, 17.4, at.y) * (1.0 - smoothstep(50.0, 54.0, at.y))
	if width * length <= 0.0:
		return ground
	return lerpf(ground, Town.village_height(Town.from_field(at)), width * length)


static func path_distance(at: Vector2) -> float:
	if _path_buckets.is_empty():
		_index_routes()
	var cell := Vector2i((at / PATH_BUCKET_SIZE).floor())
	var segments: PackedVector2Array = _path_buckets.get(cell, PackedVector2Array())
	var nearest := PATH_SEARCH_RADIUS
	for index in range(0, segments.size(), 2):
		var along := Geometry2D.get_closest_point_to_segment(at, segments[index], segments[index + 1])
		nearest = minf(nearest, along.distance_to(at))
	return nearest


static func _index_routes() -> void:
	for line: Array in ROUTES:
		for index in range(line.size() - 1):
			var begin: Vector2 = line[index]
			var end: Vector2 = line[index + 1]
			var start := Vector2i(((begin.min(end) - Vector2.ONE * PATH_SEARCH_RADIUS) / PATH_BUCKET_SIZE).floor())
			var finish := Vector2i(((begin.max(end) + Vector2.ONE * PATH_SEARCH_RADIUS) / PATH_BUCKET_SIZE).floor())
			for z in range(start.y, finish.y + 1):
				for x in range(start.x, finish.x + 1):
					var cell := Vector2i(x, z)
					var segments: PackedVector2Array = _path_buckets.get(cell, PackedVector2Array())
					segments.append(begin)
					segments.append(end)
					_path_buckets[cell] = segments
