extends SceneTree
## Real game controller with display-only stubs. No save file is opened/written.
class TestGame extends "res://scripts/game.gd":
	var spoken: Array = []
	var facility := ""
	func _talk(speaker: String, pages: Array) -> void:
		spoken = [speaker, pages]
	func _show_inn() -> void:
		facility = "inn"
	func _show_exchange(_message := "") -> void:
		facility = "shop"
	func _show_royal_archive() -> void:
		facility = "archive"
	func _show_fusion() -> void:
		facility = "fusion"

var failures := 0
var checks := 0


func check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr(label)


func _init() -> void:
	var game := TestGame.new()
	game.trail = game.Overworld.new()
	var before := var_to_bytes([game.team, game.hp, game.mp, game.inventory, game.cleared, game.field_collected, game.training])
	game.trail.field_minutes = 18 * 60
	game._talk_resident("talk:serica/1", {"name": "男の子", "pages": ["synthetic fallback"]})
	check(game.spoken[1] == game.resident_dialogue.topics["key-npc-speech:03"].pages, "controller uses real world clock")
	game._talk_resident("talk:serica/1", {"name": "男の子", "pages": ["synthetic fallback"]})
	check(game.spoken[1] != game.resident_dialogue.topics["key-npc-speech:03"].pages, "controller suppresses repeated text")
	for area in ["inn", "royal_inn", "royal_shop", "royal_archive", "royal_fusion"]:
		game.facility = ""
		game._use_site(area)
		check(not game.facility.is_empty(), "facility still opens through normal interaction")
	game._talk_resident("talk:serica/0", {"name": "見張りの兵士", "pages": ["synthetic existing guard"]})
	check(game.spoken[1] == ["synthetic existing guard"], "unconnected trial does not override guard")
	check(before == var_to_bytes([game.team, game.hp, game.mp, game.inventory, game.cleared, game.field_collected, game.training]), "conversation and facility routing preserve saved game state")
	game.trail.free()
	game.free()
	print("SYNTHETIC dialogue integration: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
