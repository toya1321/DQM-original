extends RefCounted

const PERSONALITIES := {
	"steady":      {"name": "まじめ", "cap": {}},
	"hardworking": {"name": "がんばりや", "cap": {"hp": 200, "mp": -100, "agility": -100}},
	"passionate":  {"name": "じょうねつか", "cap": {"mp": 200, "attack": -100, "defense": -100}},
	"brave":       {"name": "ゆうかん", "cap": {"hp": -100, "attack": 200, "wisdom": -100}},
	"competitive": {"name": "まけずぎらい", "cap": {"attack": -100, "defense": 200, "wisdom": -100}},
	"impulsive":   {"name": "ちょとつもうしん", "cap": {"mp": -100, "defense": -100, "agility": 200}},
	"calm":        {"name": "れいせい", "cap": {"hp": -100, "agility": -100, "wisdom": 200}},
	"optimistic":  {"name": "らくてんか", "cap": {"hp": 100, "mp": -100, "attack": 100, "agility": -100}},
	"whimsical":   {"name": "きまぐれ", "cap": {"hp": 100, "defense": 100, "agility": -100, "wisdom": -100}},
	"eager":       {"name": "せっきょくてき", "cap": {"hp": -100, "mp": 100, "attack": -100, "agility": 100}},
	"proud":       {"name": "たかびしゃ", "cap": {"hp": -100, "mp": 100, "defense": -100, "wisdom": 100}},
	"reckless":    {"name": "いのちしらず", "cap": {"attack": 100, "defense": -100, "agility": 100, "wisdom": -100}},
	"caring":      {"name": "にんじょうか", "cap": {"mp": -100, "attack": -100, "defense": 100, "wisdom": 100}},
}
const STATS := ["hp", "mp", "attack", "defense", "agility", "wisdom"]
const RESISTANCE_KEYS := [
	"火", "水", "風", "地", "爆発", "氷結", "電撃", "光", "闇", "弱体化", "幻惑",
	"封じ", "MP吸収", "眠り", "マヒ", "休み", "毒", "混乱", "即死",
]
const SPECIES := {
	"slime": {
		"caps": {"hp": 1420, "mp": 410, "attack": 460, "defense": 380, "agility": 650, "wisdom": 310},
		"rank_growth": 0.50, "tree": "slime", "mastery": "電撃",
		"resistances": [0, 25, 0, -25, 50, 0, 75, 50, -25, 0, 50, 0, -25, 0, 75, 0, 25, 25, 0],
		"traits": [
			{"key": "mastery", "name": "電撃のコツ", "level": 1},
			{"key": "critical", "name": "会心率アップ大", "level": 20},
			{"key": "large_killer", "name": "ラージキラー", "level": 40},
		],
	},
	"prisunyan": {
		"caps": {"hp": 1310, "mp": 340, "attack": 550, "defense": 540, "agility": 620, "wisdom": 540},
		"rank_growth": 0.56, "tree": "ice_heart", "mastery": "氷結",
		"resistances": [25, 0, 50, 0, 25, 25, 0, 0, 25, 0, 25, 25, 0, 0, 0, 50, 25, 25, 0],
		"traits": [
			{"key": "mastery", "name": "氷結のコツ", "level": 1},
			{"key": "berserker", "name": "きょうせんし", "level": 20},
			{"key": "dodge", "name": "みかわしアップ大", "level": 40},
		],
	},
}
const TECHNIQUES := {
	"mera": {"name": "メラ", "mp": 2, "kind": "damage", "icon": "flame", "hint": "火属性", "element": "火"},
	"hoimi": {"name": "ホイミ", "mp": 3, "kind": "heal", "icon": "heal", "hint": "味方を回復"},
	"slime_strike": {"name": "スライムたたき", "mp": 4, "kind": "damage", "icon": "attack", "hint": "スライム系に有効"},
	"dein": {"name": "デイン", "mp": 2, "kind": "damage", "icon": "skill", "hint": "電撃属性", "element": "電撃"},
	"piora": {"name": "ピオラ", "mp": 3, "kind": "speed", "icon": "skill", "hint": "味方のすばやさアップ"},
	"dazzle": {"name": "まぶしい光", "mp": 2, "kind": "dazzle", "icon": "skill", "hint": "敵の打撃命中を下げる"},
	"behoimi": {"name": "ベホイミ", "mp": 8, "kind": "heal", "icon": "heal", "hint": "味方を大きく回復"},
	"hyado": {"name": "ヒャド", "mp": 3, "kind": "damage", "icon": "skill", "hint": "氷結呪文", "element": "氷結"},
	"ice_slash": {"name": "ひょうけつ斬り", "mp": 2, "kind": "damage", "icon": "attack", "hint": "氷結斬撃", "element": "氷結"},
	"snowball": {"name": "ゆきだま", "mp": 4, "kind": "damage", "icon": "skill", "hint": "氷結の体技", "element": "氷結"},
	"cool_breath": {"name": "つめたい息", "mp": 3, "kind": "damage", "icon": "skill", "hint": "氷結ブレス", "element": "氷結"},
	"rariho": {"name": "ラリホー", "mp": 3, "kind": "sleep", "icon": "skill", "hint": "敵を眠らせる"},
	"hyadaruko": {"name": "ヒャダルコ", "mp": 12, "kind": "damage", "icon": "skill", "hint": "強い氷結呪文", "element": "氷結"},
}
const TREES := {
	"slime": {"name": "スラフォース", "nodes": [
		{"sp": 3, "tech": "mera"}, {"sp": 10, "tech": "hoimi"}, {"sp": 20, "tech": "slime_strike"},
		{"sp": 30, "tech": "dein"}, {"sp": 50, "tech": "piora"}, {"sp": 70, "tech": "dazzle"},
		{"sp": 85, "tech": "behoimi"}, {"sp": 100, "stat": "regen", "value": 10, "label": "自動HP回復"},
	]},
	"ice_heart": {"name": "氷結の心", "nodes": [
		{"sp": 3, "tech": "hyado"}, {"sp": 10, "tech": "ice_slash"}, {"sp": 20, "tech": "snowball"},
		{"sp": 30, "stat": "mp", "value": 4}, {"sp": 50, "tech": "cool_breath"},
		{"sp": 70, "tech": "rariho"}, {"sp": 85, "stat": "mp", "value": 8}, {"sp": 100, "tech": "hyadaruko"},
	]},
	"defense": {"name": "守備力アップ1", "nodes": [
		{"sp": 5, "stat": "defense", "value": 4}, {"sp": 10, "stat": "hp", "value": 4},
		{"sp": 20, "stat": "defense", "value": 8}, {"sp": 30, "stat": "hp", "value": 4},
		{"sp": 50, "stat": "defense", "value": 16}, {"sp": 70, "stat": "hp", "value": 4},
		{"sp": 85, "stat": "defense", "value": 24},
	]},
	"water": {"name": "水ガード", "nodes": [
		{"sp": 5, "stat": "wisdom", "value": 16}, {"sp": 10, "stat": "hp", "value": 8},
		{"sp": 20, "stat": "wisdom", "value": 16}, {"sp": 40, "stat": "mp", "value": 16},
		{"sp": 60, "stat": "water", "value": 25, "label": "水耐性 +25"},
		{"sp": 90, "stat": "wisdom", "value": 16}, {"sp": 120, "stat": "mp", "value": 16},
		{"sp": 150, "stat": "half_mp", "value": 1, "label": "消費MP半分"},
	]},
}
const SECONDARY := ["defense", "water"]
const SP_MILESTONES := [3, 6, 9, 11, 14, 18, 20, 24, 29, 30, 35, 36, 39, 41, 44, 48, 50]
const ORIGINAL_CURVE_LEVEL := 15
const MAX_LEVEL := 100
const INDIVIDUAL_LIMIT := 100


static func starter_profile(secondary: String) -> Dictionary:
	return {"species": "slime", "personality": "steady", "secondary": secondary,
		"points": {"slime": 10}, "starter_sp": 10, "individual": {}}


static func wild_profile(species: String, rng: RandomNumberGenerator) -> Dictionary:
	var choices := PERSONALITIES.keys()
	var personality: String = choices[rng.randi_range(0, choices.size() - 1)]
	var secondary: String = SECONDARY[rng.randi_range(0, SECONDARY.size() - 1)] if species == "slime" else ""
	return {"species": species, "personality": personality, "secondary": secondary,
		"points": {}, "starter_sp": 0, "individual": _roll_individual(rng)}


static func _roll_individual(rng: RandomNumberGenerator) -> Dictionary:
	# A random six-stat vector conditioned on a zero total.
	while true:
		var values := {}
		var total := 0
		for i in STATS.size() - 1:
			var value := rng.randi_range(-INDIVIDUAL_LIMIT, INDIVIDUAL_LIMIT)
			values[STATS[i]] = value
			total += value
		if absi(total) <= INDIVIDUAL_LIMIT:
			values[STATS[-1]] = -total
			return values
	return {}


static func _restore_individual(value: Variant) -> Dictionary:
	if not value is Dictionary or value.is_empty():
		return {}
	var values := {}
	var total := 0
	for key in STATS:
		var amount: Variant = value.get(key)
		if not (amount is int or amount is float) or float(amount) != int(amount) or absi(int(amount)) > INDIVIDUAL_LIMIT:
			return {}
		values[key] = int(amount)
		total += int(amount)
	return values if total == 0 else {}


static func allowed_trees(profile: Dictionary) -> Array[String]:
	var trees: Array[String] = []
	if profile.is_empty():
		return trees
	if profile.has("fusion_trees"):
		trees.assign(profile["fusion_trees"])
		return trees
	trees.append(SPECIES[profile["species"]]["tree"])
	var secondary: String = profile["secondary"]
	if not secondary.is_empty():
		trees.append(secondary)
	return trees


static func earned_sp(level: int) -> int:
	var awards := 0
	for milestone in SP_MILESTONES:
		if milestone <= level:
			awards += 1
	# Continue the playable prototype above the verified Lv50 milestones.
	return (awards + floori(maxi(0, level - 50) / 3.0)) * 6


static func unspent_sp(profile: Dictionary, level: int) -> int:
	var available := earned_sp(level) + int(profile.get("starter_sp", 0)) + int(profile.get("inherited_sp", 0))
	for amount in profile["points"].values():
		available -= int(amount)
	return available


static func restore_profile(value: Variant, id: String, level: int) -> Dictionary:
	var species := id.get_slice("#", 0)
	if not value is Dictionary:
		if species == "slime":
			return starter_profile(SECONDARY[posmod(id.hash(), SECONDARY.size())])
		value = {}
	var personality: Variant = value.get("personality", "steady")
	if not PERSONALITIES.has(personality):
		personality = "steady"
	var secondary: Variant = value.get("secondary")
	if species != "slime":
		secondary = ""
	elif secondary not in SECONDARY:
		secondary = "defense"
	var starting := 10 if species == "slime" and value.get("starter_sp") == 10 else 0
	var result := {"species": species, "personality": personality, "secondary": secondary,
		"starter_sp": starting, "points": {}, "individual": _restore_individual(value.get("individual"))}
	var inherited: Variant = value.get("fusion_trees")
	if inherited is Array:
		var chosen: Array[String] = []
		for tree in inherited:
			if tree is String and TREES.has(tree) and tree not in chosen and chosen.size() < 3:
				chosen.append(tree)
		if not chosen.is_empty():
			result["fusion_trees"] = chosen
			var maximum := 0
			for tree in chosen:
				maximum += int(TREES[tree]["nodes"].back()["sp"])
			var saved_bonus: Variant = value.get("inherited_sp", 0)
			if saved_bonus is int or saved_bonus is float:
				result["inherited_sp"] = clampi(int(saved_bonus), 0, maximum)
	var saved: Variant = value.get("points")
	if saved is Dictionary:
		var remaining := unspent_sp(result, level)
		for tree in allowed_trees(result):
			var raw: Variant = saved.get(tree)
			if raw is int or raw is float:
				var limit := int(TREES[tree]["nodes"].back()["sp"])
				var valid := clampi(int(raw), 0, mini(limit, remaining))
				result["points"][tree] = valid
				remaining -= valid
	return result


static func unlocked_techniques(profile: Dictionary) -> Array[String]:
	var known: Array[String] = []
	for tree in allowed_trees(profile):
		var points := int(profile["points"].get(tree, 0))
		for node in TREES[tree]["nodes"]:
			if points >= node["sp"] and node.has("tech"):
				known.append(node["tech"])
	return known


static func bonus(profile: Dictionary, key: String) -> int:
	var total := 0
	for tree in allowed_trees(profile):
		var points := int(profile["points"].get(tree, 0))
		for node in TREES[tree]["nodes"]:
			if points >= node["sp"] and node.get("stat") == key:
				total += int(node["value"])
	return total


static func cap(profile: Dictionary, key: String) -> int:
	var neutral: int = SPECIES[profile["species"]]["caps"][key]
	var personality: int = PERSONALITIES[profile["personality"]]["cap"].get(key, 0)
	return maxi(1, neutral + personality + individual_adjustment(profile, key))


static func individual_adjustment(profile: Dictionary, key: String) -> int:
	var value := int(profile.get("individual", {}).get(key, 0))
	return value * 2 if key in ["mp", "defense", "wisdom"] else value


static func radar_limit(key: String) -> int:
	var neutral := 1
	for species in SPECIES.values():
		neutral = maxi(neutral, species["caps"][key])
	var personality := 0
	for info in PERSONALITIES.values():
		personality = maxi(personality, info["cap"].get(key, 0))
	var individual := individual_adjustment({"individual": {key: INDIVIDUAL_LIMIT}}, key)
	# Fixed for each axis across all monsters, rounded to leave room above the largest natural cap.
	return ceili(float(neutral + personality + individual) / 100.0) * 100


static func resistance(species: String, attribute: String, profile := {}) -> int:
	var data: Dictionary = SPECIES.get(species, {})
	var index := RESISTANCE_KEYS.find(attribute)
	var amount := int(data["resistances"][index]) if not data.is_empty() and index >= 0 else 0
	return amount + bonus(profile, "water") if attribute == "水" else amount


static func has_trait(species: String, key: String, level: int) -> bool:
	for entry in SPECIES.get(species, {}).get("traits", []):
		if entry["key"] == key:
			return level >= int(entry["level"])
	return false


static func has_mastery(species: String, attribute: String) -> bool:
	return not attribute.is_empty() and SPECIES.get(species, {}).get("mastery", "") == attribute


static func stat(profile: Dictionary, original_base: int, original_growth: int, key: String, level: int) -> int:
	var limit := cap(profile, key)
	var data: Dictionary = SPECIES[profile["species"]]
	var neutral_cap: int = data["caps"][key]
	# Keep the prototype's early stats and interpolate toward DQM4's rank multiplier.
	var neutral_growth := float(original_growth * (level - 1))
	if level > ORIGINAL_CURVE_LEVEL:
		var progress := float(level - ORIGINAL_CURVE_LEVEL) / (MAX_LEVEL - ORIGINAL_CURVE_LEVEL)
		neutral_growth = lerpf(float(original_growth * (ORIGINAL_CURVE_LEVEL - 1)), neutral_cap * float(data["rank_growth"]), progress)
	var growth := floori(neutral_growth * limit / neutral_cap + 0.000001)
	return mini(limit, original_base + growth) + bonus(profile, key)
