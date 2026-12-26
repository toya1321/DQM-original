extends RefCounted

const Town := preload("res://scripts/trail/town_layout.gd")
const FONT := preload("res://assets/ui/fonts/MPLUS1p-Bold.ttf")


static func draw(canvas: Control, envelope: Rect2, area: String, location: Vector2, heading: Vector2, label_buildings: bool) -> void:
	var region := Town.City.WALL.grow(1.7) if area == Town.City.ID else Town.bounds(area)
	var unit := minf(envelope.size.x / region.size.x, envelope.size.y / region.size.y)
	var origin := envelope.get_center() - region.get_center() * unit
	var rect := Rect2(origin + region.position * unit, region.size * unit)
	if area == "royal_keep" or (Town.is_room(area) and Town.City.is_room(area)):
		# Plan of the ground floor; the party is the white dot.
		var unit_k := minf(envelope.size.x / 46.0, envelope.size.y / 26.0)
		var mid := envelope.get_center() + Vector2(0, 8.0) * unit_k
		var plan := Rect2(mid + Vector2(-22, -20) * unit_k, Vector2(44, 23.8) * unit_k)
		canvas.draw_rect(plan, Color("#c9b893"))
		canvas.draw_rect(plan, Color("#5a4636"), false, 2.0)
		canvas.draw_circle(mid + location * unit_k, maxf(3.0, unit_k * 0.8), Color.WHITE)
		return
	var indoors := Town.is_room(area)
	canvas.draw_rect(rect, Color("#564735") if indoors else Color("#53624b"))
	canvas.draw_rect(rect, Color("#b99f79"), false, 1.0)
	if indoors:
		var threshold := origin + Town.ROOM_GATE * unit
		canvas.draw_line(threshold - Vector2(0.55 * unit, 0), threshold + Vector2(0.55 * unit, 0), Color("#e4b977"), 2.2)
		var pupil := Town.service_location(area)
		canvas.draw_circle(origin + pupil * unit, 3.2 if label_buildings else 2.0, Color("#e4b977"))
	elif area == Town.City.ID:
		_capital(canvas,origin,unit,label_buildings)
	else:
		var brook := PackedVector2Array()
		for i in 26:
			var z := -10.0 + i * 0.96
			brook.append(origin + Vector2(Town.brook_x(z), z) * unit)
		canvas.draw_polyline(brook, Color("#5fa9a7"), maxf(2.0, unit * 1.35), true)
		var road := PackedVector2Array()
		for point: Vector2 in Town.STREET:
			road.append(origin + point * unit)
		canvas.draw_polyline(road, Color("#bda580"), maxf(2.2, unit * 1.70), true)
		canvas.draw_line(origin + Vector2(2.5, Town.BROOK_CROSSING) * unit,
			origin + Vector2(14.5, Town.BROOK_CROSSING) * unit, Color("#ba9d70"), maxf(1.2, unit * 0.9), true)
		for id: String in Town.BUILDINGS:
			var entry: Dictionary = Town.BUILDINGS[id]
			var center: Vector2 = origin + entry["at"] * unit
			var width: Vector2 = entry["size"] * unit
			var door := Town.door(id)
			var elbow := door + Vector2.DOWN * (1.7 if id in ["elder", "church"] else 0.85)
			var path := PackedVector2Array([origin + Vector2(Town.street_x(elbow.y), elbow.y) * unit, origin + elbow * unit, origin + door * unit])
			canvas.draw_polyline(path, Color("#bda580"), maxf(1.15, unit * 0.74), true)
			canvas.draw_rect(Rect2(center - width * 0.5, width), entry["roof"].lightened(0.18))
			canvas.draw_rect(Rect2(center - width * 0.5, width), Color("#d3ab83"), false, 1.0)
		for id: String in Town.SERVICE_SIGNS:
			var center: Vector2 = origin + Town.BUILDINGS[id]["at"] * unit
			var marker := Vector2.ONE * (26.0 if label_buildings else 12.0)
			canvas.draw_texture_rect(Town.SERVICE_SIGNS[id], Rect2(center - marker * 0.5, marker), false)
			if label_buildings:
				var label := Town.title(id)
				var font_size := clampi(floori(unit * 1.26), 11, 16)
				var label_width := FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
				var x := clampf(center.x - label_width * 0.5, rect.position.x + 2.0, rect.end.x - label_width - 2.0)
				var label_at := Vector2(x, center.y - marker.y * 0.5 - 3.0)
				canvas.draw_string_outline(FONT, label_at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 3, Color("#39312b"))
				canvas.draw_string(FONT, label_at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("#f8e7c5"))
	var pointer := origin + location * unit
	var side := heading.orthogonal()
	canvas.draw_circle(pointer, 6.0, Color("#693d35"))
	canvas.draw_colored_polygon(PackedVector2Array([pointer + heading * 6, pointer - heading * 4 + side * 4, pointer - heading * 4 - side * 4]), Color("#fff1c9"))


static func _capital(canvas: Control, origin: Vector2, unit: float, labels: bool) -> void:
	var city := Town.City
	var walls := city.WALL
	canvas.draw_rect(Rect2(origin+walls.position*unit,walls.size*unit),Color("#746c57"),true)
	var path_color := Color("#c3ae86")
	for route: Array in city.STREETS:
		var points := PackedVector2Array()
		for point: Vector2 in route:
			points.append(origin+point*unit)
		canvas.draw_polyline(points,path_color,maxf(1.6,unit*1.4),true)
	canvas.draw_circle(origin+city.SQUARE*unit,unit*2.6,path_color)
	var corners := [walls.position,Vector2(walls.end.x,walls.position.y),walls.end,Vector2(walls.position.x,walls.end.y),walls.position]
	for i in 4:
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[i+1]
		if is_equal_approx(a.x,b.x):
			var g: Vector2 = city.WEST_GATE if is_equal_approx(a.x,city.WEST_GATE.x) else city.EAST_GATE
			canvas.draw_line(origin+Vector2(a.x,minf(a.y,b.y))*unit,origin+(g-Vector2.DOWN*2.2)*unit,Color("#cfb385"),maxf(1.5,unit*0.65),true)
			canvas.draw_line(origin+(g+Vector2.DOWN*2.2)*unit,origin+Vector2(a.x,maxf(a.y,b.y))*unit,Color("#cfb385"),maxf(1.5,unit*0.65),true)
		else:
			canvas.draw_line(origin+a*unit,origin+b*unit,Color("#cfb385"),maxf(1.5,unit*0.65),true)
	for id: String in city.LOTS:
		var house: Dictionary = city.LOTS[id]
		var center: Vector2 = origin+house["at"]*unit
		var size: Vector2 = house["size"]*unit
		canvas.draw_rect(Rect2(center-size*0.5,size),house["roof"].lightened(0.18))
		canvas.draw_rect(Rect2(center-size*0.5,size),Color("#e2cc9c"),false,1.0)
		if city.ICONS.has(id):
			var marker := Vector2.ONE*(22.0 if labels else 11.0)
			canvas.draw_texture_rect(city.ICONS[id],Rect2(center-marker*0.5,marker),false)
		if labels and (city.ICONS.has(id) or id in ["royal_keep","royal_arena"]):
			var label: String = house["name"]
			var width := FONT.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x
			var at := center+Vector2(-width*0.5,-maxf(size.y*0.5,10.0)-3.0)
			canvas.draw_string_outline(FONT,at,label,HORIZONTAL_ALIGNMENT_LEFT,-1,12,3,Color("#372f28"))
			canvas.draw_string(FONT,at,label,HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("#f8ebcd"))
