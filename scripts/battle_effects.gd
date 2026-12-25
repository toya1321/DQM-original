extends RefCounted

const ENEMY := "<enemy>"
const STATS := {"attack": "攻撃力", "defense": "守備力", "agility": "すばやさ", "wisdom": "かしこさ"}
const AILMENTS := {
	"sleep": {"label": "眠り", "resistance": "眠り", "duration": Vector2i(2, 5)},
	"confuse": {"label": "混乱", "resistance": "混乱", "duration": Vector2i(2, 4)},
	"paralyze": {"label": "マヒ", "resistance": "マヒ", "duration": Vector2i(2, 3)},
	"rest": {"label": "休み", "resistance": "休み", "duration": Vector2i(1, 1)},
	"poison": {"label": "毒", "resistance": "毒", "duration": Vector2i(4, 5)},
	"venom": {"label": "猛毒", "resistance": "毒", "duration": Vector2i(4, 5)},
	"blind": {"label": "幻惑", "resistance": "幻惑", "duration": Vector2i(2, 5)},
	"spell_seal": {"label": "呪文封じ", "resistance": "封じ", "duration": Vector2i(2, 4)},
	"breath_seal": {"label": "息封じ", "resistance": "封じ", "duration": Vector2i(2, 4)},
}
const CONTROL_ORDER := ["sleep", "paralyze", "rest", "confuse"]
const AILMENT_MOVES := {
	"rariho": {"name": "ラリホー", "effect": "sleep", "chance": 0.30, "channel": "spell"},
	"dazzle": {"name": "まぶしい光", "effect": "blind", "chance": 0.80, "channel": "technique"},
	"medapani": {"name": "メダパニ", "effect": "confuse", "chance": 0.55, "channel": "spell"},
	"poison_breath": {"name": "どくの息", "effect": "poison", "chance": 0.75, "channel": "breath"},
	"venom_breath": {"name": "もうどくの息", "effect": "venom", "chance": 0.70, "channel": "breath"},
	"shibii": {"name": "シビー", "effect": "paralyze", "chance": 0.50, "channel": "spell"},
	"war_cry": {"name": "おたけび", "effect": "rest", "chance": 0.75, "channel": "technique"},
	"fizzle": {"name": "マホトーン", "effect": "spell_seal", "chance": 0.65, "channel": "spell"},
	"seal_breath": {"name": "息封じ", "effect": "breath_seal", "chance": 0.65, "channel": "technique"},
}
const STAGE_MOVES := {
	"piora": {"name": "ピオラ", "stat": "agility", "step": 1, "chance": 1.0},
	"buff": {"name": "スカラ", "stat": "defense", "step": 1, "chance": 1.0},
	"oomph": {"name": "バイキルト", "stat": "attack", "step": 2, "chance": 1.0, "duration": Vector2i(2, 5)},
	"focus": {"name": "インテ", "stat": "wisdom", "step": 1, "chance": 1.0},
	"decay": {"name": "ルカニ", "stat": "defense", "step": -1, "chance": 0.75},
	"slow": {"name": "ボミエ", "stat": "agility", "step": -1, "chance": 0.75},
	"blunt": {"name": "ダウン", "stat": "attack", "step": -1, "chance": 0.75},
	"dim": {"name": "フール", "stat": "wisdom", "step": -1, "chance": 0.75},
}

var _ailments: Dictionary = {}
var _stages: Dictionary = {}


func reset() -> void:
	_ailments.clear()
	_stages.clear()


func clear(id: String) -> void:
	_ailments.erase(id)
	_stages.erase(id)


func cure(id: String) -> void:
	_ailments.erase(id)
	var stages: Dictionary = _stages.get(id, {})
	for stat in stages.keys():
		if stages[stat].x < 0:
			stages.erase(stat)


func cure_ailments(id: String, conditions: Array) -> void:
	var active: Dictionary = _ailments.get(id, {})
	for condition in conditions:
		active.erase(condition)


func apply(id: String, effect: String, turns: int) -> void:
	var active: Dictionary = _ailments.get(id, {})
	if effect == "venom":
		active.erase("poison")
	if effect == "poison" and active.has("venom"):
		return
	active[effect] = maxi(turns, active.get(effect, 0))
	_ailments[id] = active


func change_stage(id: String, stat: String, delta: int, turns: int) -> void:
	var active: Dictionary = _stages.get(id, {})
	var current: Vector2i = active.get(stat, Vector2i.ZERO)
	var stage := clampi(current.x + delta, -2, 2)
	if stage == 0:
		active.erase(stat)
	else:
		active[stat] = Vector2i(stage, turns)
	_stages[id] = active


func has(id: String, effect: String) -> bool:
	return _ailments.get(id, {}).has(effect)


func needs_cure(id: String) -> bool:
	if not _ailments.get(id, {}).is_empty():
		return true
	for stage: Vector2i in _stages.get(id, {}).values():
		if stage.x < 0:
			return true
	return false


func control(id: String) -> String:
	for effect in CONTROL_ORDER:
		if has(id, effect):
			return effect
	return ""


func visuals(id: String) -> PackedStringArray:
	var result := PackedStringArray()
	var main := control(id)
	if not main.is_empty():
		result.append(main)
	for effect in ["venom", "poison", "blind", "spell_seal", "breath_seal"]:
		if has(id, effect):
			result.append(effect)
			break
	return result


func labels(id: String) -> PackedStringArray:
	var out := PackedStringArray()
	for effect in _ailments.get(id, {}):
		out.append(AILMENTS[effect]["label"])
	for stat in _stages.get(id, {}):
		var stage: Vector2i = _stages[id][stat]
		out.append(STATS[stat] + ("↑" if stage.x > 0 else "↓"))
	return out


func modified_stat(id: String, stat: String, value: int) -> int:
	var stage: Vector2i = _stages.get(id, {}).get(stat, Vector2i.ZERO)
	var factor := [0.55, 0.75, 1.0, 1.5, 2.0][stage.x + 2] as float
	return maxi(1, roundi(value * factor))


func blocked(id: String, category: String) -> bool:
	return (category == "spell" and has(id, "spell_seal")) or (category == "breath" and has(id, "breath_seal"))


func tick(id: String) -> PackedStringArray:
	var recovered := PackedStringArray()
	var active: Dictionary = _ailments.get(id, {})
	for effect in active.keys():
		active[effect] -= 1
		if active[effect] <= 0:
			recovered.append(AILMENTS[effect]["label"])
			active.erase(effect)
	var stages: Dictionary = _stages.get(id, {})
	for stat in stages.keys():
		var stage: Vector2i = stages[stat]
		stage.y -= 1
		if stage.y <= 0:
			recovered.append(STATS[stat] + "変化")
			stages.erase(stat)
		else:
			stages[stat] = stage
	return recovered
