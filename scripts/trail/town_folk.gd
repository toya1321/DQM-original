extends Node3D

const RoyalProps := preload("res://scripts/trail/royal_props.gd")
# Residents, breakable pots and barrels for every town area.

const Town := preload("res://scripts/trail/town_layout.gd")
const City := preload("res://scripts/trail/capital_layout.gd")
const Actor := preload("res://scripts/trail/actor.gd")
const MODEL_DIRECTORY := "res://assets/npc/dq11/"
const MODELS := {
	"029": "cha05502a_h", # Princess
	"002": "cha14504a_h", # King
	"003": "cha05509a_h", # Queen
	"011": "cha14503a_h", # Minister
	"012": "cha01401a_h", # Village guard
	"013": "cha05461a_h", # Warrior
	"015": "cha14101a_h", # Host
	"016": "cha15101a_h", # Resident
	"017": "cha01101a_h", # Young man
	"018": "cha05101a_h", # Young woman
	"019": "cha18100a_h", # Masked strongman
	"020": "cha14201a_h", # Merchant
	"025": "cha08101a_h", # Boy
}
const ROLE_MODELS := {
	"城の衛兵": "cha01403a_h",
	"門番": "cha01403a_h",
	"近衛兵": "cha01403a_h",
	"兵士長": "cha01404a_h",
	"訓練係": "cha01404a_h",
	"月桂亭の女将": "cha15103b_h",
	"料理長": "cha15103b_h",
	"シスター": "cha13401a_h",
	"村長": "cha12102c_h",
	"侍女": "cha07101a_h",
	"給仕の娘": "cha07101a_h",
	"農夫": "cha02101a_h",
	"司書": "cha12101a_h",
	"学者": "cha12101a_h",
	"預かり所の人": "cha05102b_h",
	"織り手": "cha05102b_h",
	"異国の客人": "cha14202a_h",
	"祠の番人": "cha01510a_h",
}
# Head joint to ankle in each idle pose, relative to the traveler's standing rig.
# Calibrate the body separately from tall helmets, hats and held weapons.
const BODY_PROPORTIONS := {
	"029": 0.99, "002": 1.08, "003": 1.02, "011": 1.00,
	"012": 1.10, "013": 1.05, "015": 1.05, "016": 0.99,
	"017": 1.03, "018": 0.97, "019": 1.22, "020": 0.97, "025": 0.59,
}
# area: [model, position, name, pages]. Village positions use the village plan.
const PEOPLE := {
	"serica": [
		["012", Vector2(1.9, 12.6), "見張りの兵士", ["ようこそ　セリカ村へ！", "村の外には　まものが出る。出かける前に　やくそうを　たしかめておけよ。"]],
		["025", Vector2(3.6, 3.2), "男の子", ["ねえねえ　知ってる？　壺や樽を　しらべると　いいものが　あるんだよ。"]],
		["016", Vector2(-2.6, -2.2), "おばさん", ["あらまあ　旅の人かい。", "宿屋は　村の入口の　近くだよ。ゆっくり　していきな。"]],
		["017", Vector2(-3.4, 8.2), "青年", ["西の森の　古い聖堂には　不思議な力が　あるらしいんだ。"]],
	],
	"grandia": [
		["012", Vector2(129.0, -177.0), "城の衛兵", ["この大階段の上が　王城だ。"]],
		["012", Vector2(139.0, -177.0), "城の衛兵", ["大広間は　だれでも　入れるぞ。"]],
		["016", Vector2(128.0, -139.0), "噴水の婦人", ["この噴水は　王都の　じまんなのよ。"]],
		["017", Vector2(140.0, -152.0), "青年", ["城の塔は　海からも　見えるんだってさ。"]],
		["012", Vector2(100.2, -101.3), "門番", ["ここは　王都グランディア。どうぞ　お通りください。"]],
		["012", Vector2(167.0, -100.6), "門番", ["東の街道は　海ぞいだ。灯台まで　足をのばすと　いい。"]],
		["020", Vector2(135.0, -106.8), "旅の商人", ["王都は　にぎやかで　いいねえ。", "道具屋なら　広場の東だよ。"]],
		["018", Vector2(130.6, -105.0), "町の娘", ["広場から　坂を上ると　王宮が　見えますよ。"]],
		["025", Vector2(132.0, -110.2), "元気な男の子", ["ぼく　大きくなったら　騎士になるんだ！"]],
		["019", Vector2(119.8, -122.6), "覆面の大男", ["ふんっ！　ふんっ！　……なんだ、おまえも　きたえに　きたのか？"]],
		["013", Vector2(127.8, -130.2), "女戦士", ["王宮の守りは　かたいよ。でも　中の見学なら　できるはずさ。"]],
	],
	"inn": [["015", Vector2(0.72, -2.03), "宿屋の主人", []]],
	"royal_inn": [["016", Vector2(0.72, -2.03), "月桂亭の女将", []]],
	"royal_shop": [["020", Vector2(0.70, -2.27), "道具屋", []]],
	"royal_tavern": [["015", Vector2(0.68, -2.27), "酒場の主人", []], ["013", Vector2(-2.2, 0.2), "女戦士", ["ここの　くんせいにくは　まものにも　人気なんだってさ。"]]],
	"royal_archive": [["017", Vector2(-0.68, -2.15), "司書", []]],
	"royal_arena": [["012", Vector2(2.3, -2.55), "訓練係", ["ここでは　王都の衛兵が　毎日　剣のけいこをする。奥に　練習用のかかしがあるぞ。"]]],
	"royal_fusion": [["016", Vector2(1.9, -1.2), "祠の番人", ["配合は　いのちを　つなぐ　儀式です。"]]],
	"church": [["016", Vector2(1.0, -1.7), "シスター", []]],
	"elder": [["020", Vector2(0, -2.59), "村長", []]],
	"keeper": [["013", Vector2(0.68, -2.48), "預かり所の人", []]],
	"weaver": [["018", Vector2(-0.60, -2.17), "織り手", []]],
	"farmer": [["017", Vector2(1.86, -0.97), "農夫", []]],
	"royal_keep": [
		["012", Vector2(-3.18, -7.6), "近衛兵", ["大階段を上れば　2階の回廊。玉座の間は　3階だ。"], 0],
		["012", Vector2(3.18, -7.6), "近衛兵", ["西は食堂、東は　われら兵士の詰所だ。"], 0],
		["018", Vector2(2.0, -1.0), "侍女", ["グランディア城へ　ようこそ。"], 0],
		["016", Vector2(-18.0, -10.0), "料理長", ["今夜は　ごちそうだよ。つまみ食いは　だめだからね。"], 0],
		["018", Vector2(-9.0, -4.0), "給仕の娘", ["王さまは　くんせいにくが　大好物なんです。"], 0],
		["012", Vector2(12.0, -13.0), "兵士長", ["まものが　ふえていると　聞く。そなたも　気をつけよ。"], 0],
		["019", Vector2(16.0, -9.0), "大男", ["非番の日も　きたえる。それが　おれの　流儀よ。"], 0],
		["017", Vector2(-2.8, -12.0), "絵師", ["この回廊には　歴代の王の絵が　ならんでいます。3階へは　西の階段ですよ。"], 1],
		["017", Vector2(10.0, -4.5), "学者", ["古い記録によれば　この城は　一本の塔から　始まったそうです。"], 1],
		["020", Vector2(-12.0, -14.0), "異国の客人", ["りっぱな城ですな。塔の数は　数えきれませんわい。"], 1],
		["002", Vector2(-0.8, -14.8), "国王", ["よくぞ　まいった　旅の者よ。", "この城で　ゆるりと　過ごすがよい。"], 2],
		["003", Vector2(0.9, -14.8), "女王", ["4階には　娘の部屋が　あります。東の階段を　お使いなさい。"], 2],
		["012", Vector2(-3.0, -14.4), "近衛兵", ["王の御前であるぞ。"], 2],
		["012", Vector2(3.0, -14.4), "近衛兵", ["……。"], 2],
		["011", Vector2(-3.0, -11.0), "大臣", ["最上階へは　この奥の　西寄りの階段ですぞ。"], 3],
		["029", Vector2(5.5, -11.0), "王女", ["塔の上から　見る海は　とても　きれいなのよ。"], 3],
		["025", Vector2(2.5, -10.8), "見習いの子", ["ここが　お城の　いちばん上だよ！"], 4],
	],
}
const HOME_PEOPLE := [
	["016", "この家の母", ["いらっしゃい。なにも　ないけど　ゆっくり　していって。"]],
	["015", "この家の父", ["王都の　ぜいきんは　高いが　暮らしは　悪くないぞ。"]],
	["018", "この家の娘", ["王宮の　旗が　ここからも　見えるのよ。"]],
	["017", "この家の息子", ["いつか　海の向こうを　旅してみたいなあ。"]],
	["025", "子供", ["かくれんぼ　してるの。しーっ！"]],
]
const FINDS := ["herb", "", "dew", "antidote", "", "fruit", "herb", "moonwort", ""]

# Guards and the man in training stay at their posts.
const STAYS := ["012", "019"]
const STROLL_SPEED := 1.15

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
	if level.get("castle") != null and area != "royal_keep":
		# Two-storey houses: everyone here lives downstairs.
		people = people.map(func(entry: Array) -> Array: return entry.slice(0, 4) + [0])
	for index in people.size():
		var entry: Array = people[index]
		var at := _place(area, entry[1])
		_person("talk:%s/%d" % [area, index], entry, at)
		var spot: Dictionary = spots.back()
		if entry.size() > 4:
			_raise(spot, entry[4])
		var outdoors: bool = area in [Town.VILLAGE, City.ID]
		# Sentries face the way visitors arrive; indoors people face into the room.
		var look := at + Vector2(0, 1)
		if area == Town.VILLAGE:
			look = Town.to_field(Vector2(0, 30) if entry[0] == "012" else Vector2(0, 5))
		elif area == City.ID:
			look = at + (Vector2(-1, 0) if at.x < 128.0 else Vector2(1, 0)) if entry[0] == "012" else City.door("royal_shop")
		elif entry[1].y > -1.4 and area != "royal_keep":
			look = Vector2(0, 1.0)
		_turn(spot, look)
		spot["rest_yaw"] = spot["node"].rotation.y
		spot["roams"] = outdoors and entry[0] not in STAYS
		spot["home"] = at
		spot["goal"] = at
		spot["wait"] = randf_range(0.5, 3.0)
	var places: Array = []
	if area == Town.VILLAGE:
		for id: String in Town.BUILDINGS:
			var lot: Dictionary = Town.BUILDINGS[id]
			places.append(lot["at"] + Vector2(-lot["size"].x * 0.5 - 0.42, lot["size"].y * 0.5 - 0.45))
	elif area == City.ID:
		places = [Vector2(127.4, -110.2), Vector2(140.4, -108.8), Vector2(131.8, -99.2), Vector2(122.3, -96.9), Vector2(147.6, -108.5)]
	elif area == "royal_keep":
		places = [Vector2(-8.3, 2.6), Vector2(21.0, 2.6), Vector2(-20.8, -18.8), Vector2(16.8, 0.4), Vector2(-9.0, -0.8), Vector2(12.8, -17.0), Vector2(-10.0, -0.3), Vector2(10.0, -15.0), Vector2(-6.0, -13.0)]
	else:
		places = [Vector2(-3.15, 2.55), Vector2(3.15, 2.65), Vector2(2.55, 2.9)]
	for index in places.size():
		var key := "%s/%d" % [area, index]
		if key not in searched:
			_vessel("search:" + key, _place(area, places[index]), index % 2 == 0)
			if area == "royal_keep":
				_raise(spots.back(), [0, 0, 0, 1, 1, 2, 3, 3, 4][index])


func clear() -> void:
	for child in get_children():
		child.queue_free()
	spots.clear()


func update(delta: float, player: Vector2) -> void:
	for spot: Dictionary in spots:
		if not spot.has("roams"):
			continue
		var at: Vector2 = spot["at"]
		var close := at.distance_to(player) < 1.7
		if not spot["roams"]:
			if not close:
				spot["node"].rotation.y = spot["rest_yaw"]
			continue
		if close:
			_animate(spot, false)
			continue
		if spot["wait"] > 0.0:
			spot["wait"] -= delta
			_animate(spot, false)
			if spot["wait"] <= 0.0:
				var goal: Vector2 = spot["home"] + Vector2.from_angle(randf() * TAU) * randf_range(1.0, 2.6)
				if _clear_path(at, goal):
					spot["goal"] = goal
			continue
		var next := at.move_toward(spot["goal"], STROLL_SPEED * delta)
		if next.is_equal_approx(at) or not _level.can_walk(next, 0.25) or next.distance_to(player) < 0.8:
			spot["goal"] = next
			spot["wait"] = randf_range(2.0, 5.0)
			continue
		_turn(spot, next + (next - at))
		spot["at"] = next
		spot["node"].position = _level.field_position(next)
		_animate(spot, true)


func _clear_path(from: Vector2, to: Vector2) -> bool:
	for step in range(1, 9):
		if not _level.can_walk(from.lerp(to, step / 8.0), 0.3):
			return false
	return true


func _turn(spot: Dictionary, toward: Vector2) -> void:
	var node: Node3D = spot["node"]
	var target: Vector3 = _level.field_position(toward)
	if Vector2(target.x - node.position.x, target.z - node.position.z).length_squared() > 0.0000001:
		node.rotation.y = atan2(target.x - node.position.x, target.z - node.position.z)


func _animate(spot: Dictionary, walking: bool) -> void:
	var player: AnimationPlayer = spot.get("player")
	if player == null:
		return
	var clip: String = spot["walk"] if walking else spot["idle"]
	if player.current_animation != clip:
		player.play(clip, 0.2)


func _raise(spot: Dictionary, storey: int) -> void:
	spot["floor"] = storey
	var at: Vector2 = spot["at"]
	spot["node"].position = _level.to_global(Vector3(at.x, storey * _level.castle.h, at.y))


func show_floor(level: Node3D) -> void:
	if level.get("castle") == null:
		return
	var top := floori(level.natural_height(level._at) / level.castle.h + 0.5)
	for spot: Dictionary in spots:
		spot["node"].visible = spot.get("floor", 0) <= top


func same_floor(spot: Dictionary) -> bool:
	return not spot.has("floor") or spot["floor"] == _level.storey


func nearest(at: Vector2) -> String:
	var best := ""
	var reach := 1.35
	for spot: Dictionary in spots:
		# Counter staff have no lines of their own; the counter handles them.
		if spot.has("pages") and spot["pages"].is_empty():
			continue
		if not same_floor(spot):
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
	if area == "royal_keep":
		return at
	var point := Town.to_field(at) if area == Town.VILLAGE else at
	if not _level.can_walk(point, 0.2):
		point = _level.nearby_walkable(point, point, 0.2)
	return point


func _person(site: String, entry: Array, at: Vector2) -> void:
	var node := Node3D.new()
	node.position = _level.field_position(at)
	add_child(node)
	var model_id: String = ROLE_MODELS.get(entry[2], MODELS[entry[0]])
	var model_path := MODEL_DIRECTORY + model_id + ".glb"
	var appearance: PackedScene
	if ResourceLoader.exists(model_path):
		appearance = load(model_path) as PackedScene
	var uses_dq11_rig := appearance != null
	if not appearance:
		appearance = load("res://assets/npc/n%s.glb" % entry[0]) as PackedScene
	var model := appearance.instantiate() as Node3D
	node.add_child(model)
	var spot := {"site": site, "at": at, "node": node, "name": entry[2], "pages": entry[3]}
	var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if player:
		var clips := player.get_animation_list()
		if not clips.is_empty():
			var idle := "idle" if player.has_animation("idle") else clips[0]
			var walk := "walk" if player.has_animation("walk") else (clips[3] if clips.size() > 3 else idle)
			player.get_animation(idle).loop_mode = Animation.LOOP_LINEAR
			player.get_animation(walk).loop_mode = Animation.LOOP_LINEAR
			player.play(idle)
			player.advance(0.0)
			spot.merge({"player": player, "idle": idle, "walk": walk})
	_fit_resident(model, BODY_PROPORTIONS[entry[0]], uses_dq11_rig)
	spots.append(spot)


func _fit_resident(model: Node3D, proportion: float, uses_dq11_rig: bool) -> void:
	const TRAVELER_HEAD_TO_ANKLE := Actor.TRAVELER_HEIGHT * 0.74
	var rig := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	rig.force_update_all_bone_transforms()
	var head := rig.to_global(rig.get_bone_global_pose(rig.find_bone("Head")).origin)
	var left := rig.to_global(rig.get_bone_global_pose(rig.find_bone("L_Foot" if uses_dq11_rig else "LFoot")).origin)
	var right := rig.to_global(rig.get_bone_global_pose(rig.find_bone("R_Foot" if uses_dq11_rig else "RFoot")).origin)
	var span := head.y - (left.y + right.y) * 0.5
	model.scale *= TRAVELER_HEAD_TO_ANKLE * proportion / span


func _vessel(site: String, at: Vector2, barrel: bool) -> void:
	var node := Node3D.new()
	node.position = _level.field_position(at)
	add_child(node)
	RoyalProps.place(node, "Barrel" if barrel else "Jar", Vector3.ZERO, Vector3.ONE, float(absi(hash(site)) % 12) * TAU / 12.0)
	spots.append({"site": site, "at": at, "node": node})
