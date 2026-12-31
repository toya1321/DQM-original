extends RefCounted
## v1.61: dialogue selection only. Never accepts quests or mutates world/save state.
const DIRECTORY := "res://data/dialogue/v161/"
var topics: Dictionary = {}
var existing: Dictionary = {}
var residents: Dictionary = {}
var last_by_hub: Dictionary = {}


func _init() -> void:
	var key_data: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIRECTORY + "existing_and_key_topics.json"))
	for topic: Dictionary in key_data["topics"]:
		topics[topic["topicId"]] = topic
		if topic.has("talkId"):
			var id: String = topic["talkId"]
			if not existing.has(id):
				existing[id] = []
			existing[id].append(topic)
	var hubs: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIRECTORY + "settlement_topics.json"))
	for hub: Dictionary in hubs["settlements"]:
		for topic: Dictionary in hub["topics"]:
			topics[topic["topicId"]] = topic
	for line: String in FileAccess.get_file_as_string(DIRECTORY + "resident_conversation.jsonl").split("\n", false):
		var row: Dictionary = JSON.parse_string(line)
		residents[row["npcPlanRef"]] = row


func conversation(id: String, hub: String, fallback: Array, context: Dictionary) -> Dictionary:
	var choices: Array = []
	var hints: Array = []
	if residents.has(id):
		var row: Dictionary = residents[id]
		var finale: Dictionary = row.get("afterFinale", {})
		if context.get("worldRestored") == true:
			choices.append(finale.get("pages", []))
		var local: Dictionary = row.get("afterLocalResolution", {})
		if context.get("worldFlags", {}).get(local.get("resolvedFlag", "")) == true:
			choices.append(local.get("pages", []))
		var timed: Dictionary = topics.get(row.get("timedTopicRef", ""), {})
		if eligible(timed, context):
			choices.append(timed.get("pages", []))
		choices.append(row["ordinaryPages"])
		choices.append(row["repeatPages"])
		for ref: String in row.get("adventureTopicRefs", []):
			var topic: Dictionary = topics.get(ref, {})
			if eligible(topic, context):
				hints.append(topic)
	else:
		# Conditional reactions precede ordinary text; gated routes never bypass facts.
		for priority: String in ["AFTER_FINALE", "AFTER_LOCAL", "EVENING", "MORNING", "NIGHT", "DAILY", "FACILITY", "CASTLE_ROUTE"]:
			for topic: Dictionary in existing.get(id, []):
				if topic["kind"] == priority and eligible(topic, context):
					choices.append(topic["pages"])
		for topic: Dictionary in existing.get(id, []):
			if topic["kind"] in ["HINT", "OPTIONAL_HINT", "TACTIC_HINT"] and eligible(topic, context):
				hints.append(topic)
	choices.append(fallback)
	var selected: Array = []
	var last: Array = last_by_hub.get(hub, [])
	for pages: Array in choices:
		if pages.is_empty():
			continue
		if selected.is_empty():
			selected = pages
		if not pages.any(func(page: String) -> bool: return page in last):
			selected = pages
			break
	if not selected.is_empty():
		last_by_hub[hub] = selected.duplicate()
	var rendered: Array = []
	for page: String in selected:
		rendered.append(page.replace("\\u3000", "　"))
	return {"pages": rendered, "hints": hints.duplicate(true)}


static func eligible(topic: Dictionary, context: Dictionary) -> bool:
	if topic.is_empty():
		return false
	var flags: Dictionary = context.get("worldFlags", {})
	if topic.has("whenWorldFlag") and flags.get(topic["whenWorldFlag"]) != true:
		return false
	var when: String = topic.get("when", "")
	if not when.is_empty():
		var minutes: Variant = context.get("minutes")
		var has_clock: bool = (minutes is int or minutes is float) and is_finite(float(minutes)) and minutes >= 0 and minutes < 1440
		match when:
			"EVENING_PHASE_FROM_GAME_CLOCK":
				if not has_clock or minutes < 17 * 60 or minutes >= 20 * 60:
					return false
			"MORNING_PHASE_FROM_GAME_CLOCK":
				if not has_clock or minutes < 5 * 60 or minutes >= 9 * 60:
					return false
			"NIGHT_OR_LATE_NIGHT_PHASE_FROM_GAME_CLOCK":
				if not has_clock or (minutes >= 5 * 60 and minutes < 20 * 60):
					return false
			"WORLD_RESTORED":
				if context.get("worldRestored") != true:
					return false
			_:
				if context.get("conditions", {}).get(when) != true:
					return false
	if topic.has("condition"):
		if topic["condition"] != "FACILITY_ACCESSIBLE" or context.get("facilities", {}).get(topic.get("areaId", "")) != true:
			return false
	if topic.has("venueRoute") and context.get("walkableRoutes", {}).get(topic["venueRoute"]["key"]) != true:
		return false
	if topic.has("route"):
		var route: Dictionary = topic["route"]
		if flags.get(route.get("resolvedFlag", "")) == true:
			return false
		var target: Dictionary = context.get("targets", {}).get(route.get("planRef", ""), {})
		# Only an explicitly integrated, reachable target may be described.
		if target.get("connected") != true:
			return false
		for key: String in route.get("conditions", []) + route.get("inheritsQuestAcceptCondition", []):
			if target.get(key) != true:
				return false
		for clue: String in route.get("requiredClues", []):
			if target.get("clues", {}).get(clue) != true:
				return false
	return true
