extends SceneTree
const Dialogue := preload("res://scripts/resident_dialogue.gd")
var checks := 0
var failures := 0


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr(message)


func _init() -> void:
	var dialogue := Dialogue.new()
	check(dialogue.residents.size() == 1469, "complete resident input")
	var child := "talk:serica/1"
	var evening: Dictionary = dialogue.topics["key-npc-speech:03"]
	for minute: Variant in [null, NAN, INF, -1, 1440, 0, 5 * 60, 17 * 60 - 1, 20 * 60]:
		check(not Dialogue.eligible(evening, {"minutes": minute}), "evening rejects invalid/outside clock")
	for minute in [17 * 60, 18 * 60, 20 * 60 - 1]:
		check(Dialogue.eligible(evening, {"minutes": minute}), "evening matches world clock")
	var before := var_to_bytes(dialogue.topics)
	var day := dialogue.conversation(child, "serica", ["synthetic fallback"], {"minutes": 8 * 60})
	check(day.pages[0] == dialogue.topics["key-npc-speech:02"].pages[0].replace("\\u3000", "　"), "daily input connected with readable spaces")
	var night := dialogue.conversation(child, "serica", ["synthetic fallback"], {"minutes": 18 * 60})
	check(night.pages == evening.pages, "evening chosen first")
	var again := dialogue.conversation(child, "serica", ["synthetic fallback"], {"minutes": 18 * 60})
	check(again.pages != night.pages, "no consecutive identical common text")
	check(before == var_to_bytes(dialogue.topics), "input dialogue never mutated")
	var hint: Dictionary = dialogue.topics["key-npc-speech:01"]
	check(not Dialogue.eligible(hint, {}), "unconnected route hidden")
	var target := {"connected": true, "INTRO_COMPLETE": true, "TARGET_REGION_REACHABLE": true, "STORY_TRIAL_UNRESOLVED": true}
	var context := {"targets": {"PLAN-TRIAL-01": target}, "worldFlags": {}}
	var snapshot := var_to_bytes(context)
	check(Dialogue.eligible(hint, context), "verified route may be explained")
	for key: String in target:
		var missing := context.duplicate(true)
		missing.targets["PLAN-TRIAL-01"].erase(key)
		check(not Dialogue.eligible(hint, missing), "all required route facts needed")
	var option1 := dialogue.conversation("talk:serica/0", "serica", ["synthetic fallback"], context)
	var option2 := dialogue.conversation("talk:serica/0", "serica", ["synthetic fallback"], context)
	check(option1.hints == option2.hints and option1.hints.size() == 1, "hints remain redisplayable")
	check(snapshot == var_to_bytes(context), "talk never accepts quest or changes progress")
	context.worldFlags[hint.route.resolvedFlag] = true
	check(not Dialogue.eligible(hint, context), "resolved trial cannot show unfinished hint")
	var route: Dictionary = dialogue.topics["key-npc-speech:11"]
	check(not Dialogue.eligible(route, {}), "unwalked castle direction hidden")
	check(Dialogue.eligible(route, {"walkableRoutes": {"THRONE_ROUTE": true}}), "explicitly verified castle route allowed")
	var after: Dictionary = dialogue.topics["key-npc-speech:19"]
	check(not Dialogue.eligible(after, {}), "no premature ending reaction")
	check(Dialogue.eligible(after, {"worldRestored": true}), "ending reaction conditional")
	var hubs := {}
	for id: String in dialogue.residents:
		var row: Dictionary = dialogue.residents[id]
		hubs[row.hubRef] = true
		var first := dialogue.conversation(id, row.hubRef, [], {"minutes": 10 * 60})
		var repeat := dialogue.conversation(id, row.hubRef, [], {"minutes": 10 * 60})
		check(not first.pages.is_empty() and not repeat.pages.is_empty(), "resident has usable conversation")
		check(first.hints.is_empty(), "no unconnected quest/trial advertisement")
		for ref: String in row.adventureTopicRefs:
			check(dialogue.topics.has(ref), "all resident references resolve")
	check(hubs.size() == 28, "28 hubs retained")
	var unknown := dialogue.conversation("synthetic:unknown", "synthetic", ["synthetic existing page"], {})
	check(unknown.pages == ["synthetic existing page"], "unmapped existing NPC retains legacy pages")
	dialogue.residents["synthetic:person:a"] = {"ordinaryPages": ["shared synthetic sentence"], "repeatPages": ["alternate synthetic sentence"]}
	dialogue.residents["synthetic:person:b"] = {"ordinaryPages": ["different introduction", "shared synthetic sentence"], "repeatPages": ["second synthetic alternative"]}
	dialogue.conversation("synthetic:person:a", "synthetic-hub", [], {})
	var other := dialogue.conversation("synthetic:person:b", "synthetic-hub", [], {})
	check(other.pages == ["second synthetic alternative"], "avoid common sentence across different residents")
	print("SYNTHETIC resident dialogue: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
