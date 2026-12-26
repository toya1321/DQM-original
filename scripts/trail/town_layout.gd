extends RefCounted

const City := preload("res://scripts/trail/capital_layout.gd")

const FIELD_ORIGIN := Vector2(0, 36.0)
const FIELD_GATE := Vector2(0, 19.2)
const FIELD_FLOOR := 0.78
const FIELD_BOUNDS := Rect2(-16, 19.2, 32, 30.8)
const STREET := [Vector2(0, 19.1), Vector2(0, 15.0), Vector2(-0.36, 11.0),
	Vector2(1.10, 7.3), Vector2(2.5, 4.2), Vector2(0.65, 1.2),
	Vector2(-2.1, -2.8), Vector2(-1.0, -6.7), Vector2(1.25, -10.5), Vector2(0.70, -12.0)]
const BROOK_CROSSING := 4.3
const SERVICE_SIGNS := {
	"inn": preload("res://assets/town/services/inn.svg"),
	"keeper": preload("res://assets/town/services/keeper.svg"),
	"church": preload("res://assets/town/services/church.svg"),
}
const VILLAGE := "serica"
const VILLAGE_NAME := "辺境の村セリカ"
const VILLAGE_BOUNDS := Rect2(-16, -14, 32, 33)
const VILLAGE_ARRIVAL := Vector2(0, 14.2)
const ROOM_BOUNDS := Rect2(-3.7, -3.8, 7.4, 7.6)
const ROOM_GATE := Vector2(0, 3.36)
const ROOM_ARRIVAL := Vector2(0, 2.48)
const BUILDINGS := {
	"inn": {"name": "宿屋", "at": Vector2(7.6, 9.4), "size": Vector2(5.6, 4.35), "height": 2.8, "roof": Color("#97473a"), "service": Vector2(0.65, -0.74)},
	"church": {"name": "小さな教会", "at": Vector2(-8.0, -7.4), "size": Vector2(5.10, 5.15), "height": 3.4, "roof": Color("#658589"), "service": Vector2(0, -1.52)},
	"keeper": {"name": "モンスター預かり所", "at": Vector2(8.3, 0.6), "size": Vector2(5.3, 4.6), "height": 2.5, "roof": Color("#b67952"), "service": Vector2(0.6, -1.18)},
	"elder": {"name": "村長の家", "at": Vector2(7.2, -10.1), "size": Vector2(6.1, 4.95), "height": 3.8, "roof": Color("#876e59"), "service": Vector2(0, -0.97)},
	"weaver": {"name": "織り手の家", "at": Vector2(-8.4, 0.3), "size": Vector2(4.35, 4.05), "height": 2.35, "roof": Color("#ad735a"), "service": Vector2(-1.2, -0.83)},
	"farmer": {"name": "農家の家", "at": Vector2(-8.0, 9.1), "size": Vector2(4.65, 4.00), "height": 2.4, "roof": Color("#b78b5b"), "service": Vector2(0.7, 0.08)},
}


# The approach faces south in the field and north in the village plan.
static func to_field(at: Vector2) -> Vector2:
	return FIELD_ORIGIN - at


static func from_field(at: Vector2) -> Vector2:
	return FIELD_ORIGIN - at


static func street_x(z: float) -> float:
	for i in range(1, STREET.size()):
		var finish: Vector2 = STREET[i]
		if z >= finish.y:
			var start: Vector2 = STREET[i - 1]
			return lerpf(start.x, finish.x, clampf(inverse_lerp(start.y, finish.y, z), 0.0, 1.0))
	return STREET.back().x


static func paving(at: Vector2) -> float:
	var edge := 20.0
	for i in range(1, STREET.size()):
		edge = minf(edge, at.distance_to(Geometry2D.get_closest_point_to_segment(at, STREET[i - 1], STREET[i])) - 1.22)
	var square := ((at - Vector2(2.65, 4.2)) / Vector2(3.68, 2.55)).length()
	edge = minf(edge, (square - 1.0) * 2.03)
	for id: String in BUILDINGS:
		var entrance := door(id)
		var elbow := entrance + Vector2.DOWN * (1.7 if id in ["elder", "church"] else 0.85)
		var lane := Vector2(street_x(elbow.y), elbow.y)
		edge = minf(edge, at.distance_to(Geometry2D.get_closest_point_to_segment(at, lane, elbow)) - 0.70)
		edge = minf(edge, at.distance_to(Geometry2D.get_closest_point_to_segment(at, elbow, entrance)) - 0.70)
	var to_bank := Geometry2D.get_closest_point_to_segment(at, Vector2(3.0, BROOK_CROSSING), Vector2(14.48, BROOK_CROSSING))
	edge = minf(edge, at.distance_to(to_bank) - 0.82)
	return 1.0 - smoothstep(-0.34, 0.54, edge)


static func brook_x(z: float) -> float:
	return 12.6 + sin(z * 0.46) * 0.56


static func brook_water(z: float) -> float:
	return 0.46 + 0.28 * smoothstep(1.0, 10.0, -z)


static func brook_bank(at: Vector2) -> float:
	return absf(at.x - brook_x(at.y))


static func brook_blocked(at: Vector2, margin: float) -> bool:
	return at.y > -9.75 and at.y < 13.5 and absf(at.y - BROOK_CROSSING) > 0.92 - margin and brook_bank(at) < 0.98 + margin


static func street_height(at: Vector2) -> float:
	return FIELD_FLOOR + 1.70 * smoothstep(1.0, 10.5, -at.y) + 0.36 * smoothstep(3.5, 11.0, -at.x)


static func village_height(at: Vector2) -> float:
	var height := street_height(at)
	for id: String in BUILDINGS:
		var lot: Dictionary = BUILDINGS[id]
		var center: Vector2 = lot["at"]
		var extent: Vector2 = lot["size"] * 0.5 + Vector2(0.30, 0.80)
		var distance := (at - center).abs() - extent
		var terrace := 1.0 - smoothstep(0.12, 1.75, maxf(distance.x, distance.y))
		if terrace > 0.0:
			height = lerpf(height, street_height(center), terrace)
	var span := smoothstep(-11.0, -8.9, at.y) * (1.0 - smoothstep(12.4, 15.0, at.y))
	var channel := (1.0 - smoothstep(0.20, 1.82, brook_bank(at))) * span
	if absf(at.y - BROOK_CROSSING) < 1.15:
		channel *= smoothstep(0.64, 1.15, absf(at.y - BROOK_CROSSING))
	return lerpf(height, brook_water(at.y) - 0.29, channel)


static func is_room(area: String) -> bool:
	return BUILDINGS.has(area) or City.is_room(area)


static func bounds(area: String) -> Rect2:
	return ROOM_BOUNDS if is_room(area) else VILLAGE_BOUNDS


static func title(area: String) -> String:
	if area == City.ID:
		return City.NAME
	if City.is_room(area):
		return City.data(area)["name"]
	return BUILDINGS[area]["name"] if is_room(area) else VILLAGE_NAME


static func door(id: String) -> Vector2:
	var building: Dictionary = BUILDINGS[id]
	return building["at"] + Vector2(0, building["size"].y * 0.5 + 0.60)


static func outside_door(id: String) -> Vector2:
	return door(id) + Vector2.DOWN * 1.18


static func service_location(area: String) -> Vector2:
	return City.data(area).get("service", Vector2(0, -1.2)) if City.is_room(area) else BUILDINGS[area]["service"]


static func site_at(area: String, at: Vector2) -> String:
	if area == VILLAGE:
		for id: String in BUILDINGS:
			if door(id).distance_to(at) < 1.16:
				return "door:" + id
	elif not City.link_at(area, at).is_empty():
		return City.link_at(area, at)
	elif is_room(area) and (BUILDINGS.has(area) or City.data(area).has("service")):
		if at.distance_to(service_location(area)) < 1.16:
			return area
	return ""
