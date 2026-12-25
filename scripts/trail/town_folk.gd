extends Node3D
# Residents, breakable pots and barrels for every town area.

const Town := preload("res://scripts/trail/town_layout.gd")
const City := preload("res://scripts/trail/capital_layout.gd")
const MODELS := {
	"012": preload("res://assets/npc/n012.glb"), "013": preload("res://assets/npc/n013.glb"),
	"015": preload("res://assets/npc/n015.glb"), "016": preload("res://assets/npc/n016.glb"),
	"017": preload("res://assets/npc/n017.glb"), "018": preload("res://assets/npc/n018.glb"),
	"019": preload("res://assets/npc/n019.glb"), "020": preload("res://assets/npc/n020.glb"),
	"025": preload("res://assets/npc/n025.glb"),
}
# model: [rest height in the file, height in game]
const HEIGHTS := {"012": [18.56, 1.65], "013": [22.05, 1.75], "015": [17.73, 1.62], "016": [17.27, 1.52], "017": [18.0, 1.62], "018": [16.26, 1.5], "019": [25.37, 1.95], "020": [16.17, 1.55], "025": [12.43, 1.1]}
# area: [model, position, name, pages]. Village positions use the village plan.
const PEOPLE := {
	"serica": [
		["012", Vector2(1.9, 12.6), "見張りの兵士", ["ようこそ　セリカ村へ！", "村の外には　まものが出る。出かける前に　やくそうを　たしかめておけよ。"]],
		["025", Vector2(3.6, 3.2), "男の子", ["ねえねえ　知ってる？　壺や樽を　しらべると　いいものが　あるんだよ。"]],
		["016", Vector2(-2.6, -2.2), "おばさん", ["あらまあ　旅の人かい。", "宿屋は　村の入口の　近くだよ。ゆっくり　していきな。"]],
		["017", Vector2(-3.4, 8.2), "青年", ["西の森の　古い聖堂には　不思議な力が　あるらしいんだ。"]],
	],
	"grandia": [
		["012", Vector2(108.2, -101.3), "門番", ["ここは　王都グランディア。どうぞ　お通りください。"]],
		["012", Vector2(149.3, -100.6), "門番", ["東の街道は　海ぞいだ。灯台まで　足をのばすと　いい。"]],
		["020", Vector2(135.0, -106.8), "旅の商人", ["王都は　にぎやかで　いいねえ。", "道具屋なら　広場の東だよ。"]],
		["018", Vector2(130.6, -105.0), "町の娘", ["広場から　坂を上ると　王宮が　見えますよ。"]],
		["025", Vector2(132.0, -110.2), "元気な男の子", ["ぼく　大きくなったら　騎士になるんだ！"]],
		["019", Vector2(119.8, -122.6), "覆面の大男", ["ふんっ！　ふんっ！　……なんだ、おまえも　きたえに　きたのか？"]],
		["013", Vector2(127.8, -130.2), "女戦士", ["王宮の守りは　かたいよ。でも　中の見学なら　できるはずさ。"]],
	],
	"inn": [["015", Vector2(0.72, -2.16), "宿屋の主人", []]],
	"royal_inn": [["016", Vector2(0.72, -2.16), "月桂亭の女将", []]],
	"royal_shop": [["020", Vector2(0.70, -2.46), "道具屋", []]],
	"royal_tavern": [["015", Vector2(0.68, -2.48), "酒場の主人", []], ["013", Vector2(-2.2, 0.2), "女戦士", ["ここの　くんせいにくは　まものにも　人気なんだってさ。"]]],
	"royal_archive": [["017", Vector2(-0.68, -2.15), "司書", []]],
	"royal_fusion": [["016", Vector2(1.9, -1.2), "祠の番人", ["配合は　いのちを　つなぐ　儀式です。"]]],
	"church": [["016", Vector2(1.0, -1.7), "シスター", []]],
	"elder": [["020", Vector2(0, -2.59), "村長", []]],
	"keeper": [["013", Vector2(0.68, -2.63), "預かり所の人", []]],
	"weaver": [["018", Vector2(-0.60, -2.17), "織り手", []]],
	"farmer": [["017", Vector2(1.86, -0.97), "農夫", []]],
	"royal_keep": [["012", Vector2(-1.3, -1.9), "近衛兵", ["玉座の間である。失礼のないようにな。"]], ["012", Vector2(1.3, -1.9), "近衛兵", ["王は　ただいま　おでましに　ならぬ。"]]],
	"royal_hall_w": [["013", Vector2(1.0, -0.8), "騎士", ["西翼は　騎士団の　詰所だ。"]]],
	"royal_hall_e": [["018", Vector2(-1.0, -0.8), "侍女", ["お掃除の　とちゅうですの。壺は　割らないで　くださいましね。"]]],
	"upper_keep": [["012", Vector2(0, -0.9), "衛兵", ["北館には　古い記録が　しまわれている。"]]],
}
const HOME_PEOPLE := [
	["016", "この家の母", ["いらっしゃい。なにも　ないけど　ゆっくり　していって。"]],
	["015", "この家の父", ["王都の　ぜいきんは　高いが　暮らしは　悪くないぞ。"]],
	["018", "この家の娘", ["王宮の　旗が　ここからも　見えるのよ。"]],
	["017", "この家の息子", ["いつか　海の向こうを　旅してみたいなあ。"]],
	["025", "子供", ["かくれんぼ　してるの。しーっ！"]],
]
const FINDS := ["herb", "", "dew", "antidote", "", "fruit", "herb", "moonwort", ""]

var spots: Array = []
var _level: Node3D
var _built: Dictionary = {}


func populate(area: String, level: Node3D, searched: Array) -> void:
	clear()
	_level = level
	var people: Array = PEOPLE.get(area, [])
	if people.is_empty() and City.LOTS.has(area):
		var home: Array = HOME_PEOPLE[absi(hash(area)) % HOME_PEOPLE.size()]
		people = [[home[0], Vector2(0.9, -1.5), home[1], home[2]]]
	for index in people.size():
		var entry: Array = people[index]
		_person("talk:%s/%d" % [area, index], entry, _place(area, entry[1]))
	var places: Array = []
	if area == Town.VILLAGE:
		for id: String in Town.BUILDINGS:
			var lot: Dictionary = Town.BUILDINGS[id]
			places.append(lot["at"] + Vector2(-lot["size"].x * 0.5 - 0.42, lot["size"].y * 0.5 - 0.45))
	elif area == City.ID:
		places = [Vector2(127.4, -110.2), Vector2(140.4, -108.8), Vector2(131.8, -99.2), Vector2(122.3, -96.9), Vector2(147.6, -108.5)]
	else:
		places = [Vector2(-3.15, 2.55), Vector2(3.15, 2.65), Vector2(2.55, 2.9)]
	for index in places.size():
		var key := "%s/%d" % [area, index]
		if key not in searched:
			_vessel("search:" + key, _place(area, places[index]), index % 2 == 0)


func clear() -> void:
	for child in get_children():
		child.queue_free()
	spots.clear()


func nearest(at: Vector2) -> String:
	var best := ""
	var reach := 1.35
	for spot: Dictionary in spots:
		# Counter staff have no lines of their own; the counter handles them.
		if spot.has("pages") and spot["pages"].is_empty():
			continue
		var gap: float = at.distance_to(spot["at"])
		if gap < reach:
			reach = gap
			best = spot["site"]
	return best


func spot(site: String) -> Dictionary:
	for entry: Dictionary in spots:
		if entry["site"] == site:
			return entry
	return {}


func face(site: String, toward: Vector3) -> void:
	var entry := spot(site)
	if entry.is_empty():
		return
	var node: Node3D = entry["node"]
	node.rotation.y = atan2(toward.x - node.position.x, toward.z - node.position.z)


func shatter(site: String) -> void:
	var entry := spot(site)
	if entry.is_empty():
		return
	var node: Node3D = entry["node"]
	spots.erase(entry)
	var tween := node.create_tween()
	tween.tween_property(node, "scale", Vector3(1.35, 0.12, 1.35), 0.16)
	tween.tween_callback(node.queue_free)


func _place(area: String, at: Vector2) -> Vector2:
	var point := Town.to_field(at) if area == Town.VILLAGE else at
	if not _level.can_walk(point, 0.2):
		point = _level.nearby_walkable(point, point, 0.2)
	return point


func _person(site: String, entry: Array, at: Vector2) -> void:
	var node := Node3D.new()
	node.position = _level.field_position(at)
	add_child(node)
	var model: Node3D = MODELS[entry[0]].instantiate()
	model.scale = Vector3.ONE * HEIGHTS[entry[0]][1] / HEIGHTS[entry[0]][0]
	node.add_child(model)
	var players := model.find_children("*", "AnimationPlayer", true, false)
	if not players.is_empty():
		var player: AnimationPlayer = players[0]
		var idle := player.get_animation_list()[0]
		player.get_animation(idle).loop_mode = Animation.LOOP_LINEAR
		player.play(idle)
	spots.append({"site": site, "at": at, "node": node, "name": entry[2], "pages": entry[3]})


func _vessel(site: String, at: Vector2, barrel: bool) -> void:
	var node := Node3D.new()
	node.position = _level.field_position(at)
	add_child(node)
	var clay := Color("#b9653c")
	var timber := Color("#a8703f")
	if barrel:
		_part(node, 0.27, 0.32, 0.38, 0.19, timber)
		_part(node, 0.32, 0.27, 0.38, 0.57, timber)
		for y in [0.08, 0.38, 0.70]:
			_part(node, 0.33 if y == 0.38 else 0.30, 0.33 if y == 0.38 else 0.30, 0.06, y, Color("#463b33"))
	else:
		_part(node, 0.27, 0.16, 0.30, 0.15, clay)
		_part(node, 0.13, 0.27, 0.25, 0.42, clay)
		_part(node, 0.18, 0.13, 0.10, 0.59, clay.darkened(0.25))
	spots.append({"site": site, "at": at, "node": node})


func _part(node: Node3D, top: float, bottom: float, high: float, y: float, tint: Color) -> void:
	var shape := CylinderMesh.new()
	shape.top_radius = top
	shape.bottom_radius = bottom
	shape.height = high
	var paint := StandardMaterial3D.new()
	paint.albedo_color = tint
	paint.roughness = 0.9
	var piece := MeshInstance3D.new()
	piece.mesh = shape
	piece.material_override = paint
	piece.position.y = y
	node.add_child(piece)
