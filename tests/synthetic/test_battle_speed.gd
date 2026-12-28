extends SceneTree
## SYNTHETIC integration fixtures. Uses existing game data, never a user's save.

class TestWorld extends "res://scripts/trail/overworld.gd":
	func set_field_minutes(minutes: float) -> void:
		field_minutes = minutes
	func load_location(area: String, at: Vector2, _facing := Vector2.ZERO) -> void:
		area_id = area
		flat_position = at
	func map_location() -> Vector2:
		return flat_position

class TestGame extends "res://scripts/game.gd":
	func _show_battle_menu(next_menu: BattleMenu) -> void:
		battle_menu = next_menu
	func _show_battle() -> void:
		pass

class TestHUD extends "res://scripts/trail/battle_hud.gd":
	func show_action() -> void:
		pass

class TestArena extends "res://scripts/trail/arena.gd":
	var observed_scale := 0.0
	var captured: Array[Dictionary] = []
	func present_turn(events: Array[Dictionary]) -> void:
		observed_scale = Engine.time_scale
		captured = events.duplicate(true)

var checks := 0
var failures := 0


func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr(label)


func make_game() -> TestGame:
	var game := TestGame.new()
	game.catalog = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	game.monsters = game.catalog.monsters
	game.available_species = game.catalog.available
	game.trail = TestWorld.new()
	game.trail.field_minutes = 721.25
	game.trail.flat_position = Vector2(2.0, 3.0)
	game._add_monster("slime")
	return game


func release_game(game: TestGame) -> void:
	game.trail.free()
	game.free()


func _init() -> void:
	# The caller must select a disposable user-data directory.
	var isolated_root := OS.get_environment("DQM_SYNTHETIC_TEST_ROOT").trim_suffix("/")
	if not isolated_root.is_absolute_path() or isolated_root.is_empty() or not OS.get_user_data_dir().begins_with(isolated_root + "/"):
		printerr("Refusing to run outside isolated synthetic-speed user-data directory")
		quit(2)
		return
	var game := make_game()
	if FileAccess.file_exists(game.SAVE_PATH):
		printerr("Refusing to overwrite any existing save")
		release_game(game)
		quit(2)
		return
	game.page = game.Page.BATTLE
	for expected in [2, 3, 1, 2, 3, 1]:
		game._toggle_battle_speed()
		check(game.battle_speed == expected, "1 -> 2 -> 3 -> 1 cycle")
	game.resolving = true
	game._toggle_battle_speed()
	check(game.battle_speed == 1, "no speed mutation during resolution")
	game.resolving = false
	game.page = game.Page.FIELD
	game._toggle_battle_speed()
	check(game.battle_speed == 1, "field input cannot change speed")
	game.page = game.Page.BATTLE
	game.battle_done = true
	game._toggle_battle_speed()
	check(game.battle_speed == 1, "finished battle input cannot change speed")
	game.battle_done = false
	for value: Variant in [1, 2, 3, 1.0, 2.0, 3.0]:
		check(game._restore_battle_speed(value) and game.battle_speed == int(value), "exact legacy/new speed restoration")
	for value: Variant in [null, true, false, "3", 0, 4, -1, 1.5, INF, NAN]:
		game.battle_speed = 2
		check(not game._restore_battle_speed(value) and game.battle_speed == 2, "invalid speed never clamps/coerces")
	var original: Dictionary = {}
	for speed in [1, 2, 3]:
		game.battle_speed = speed
		check(game._save_feedback() == "保存した。", "real v6 writer succeeds")
		var written: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(game.SAVE_PATH))
		check(written.version == 6 and written.battle_speed == speed, "same save schema stores 1/2/3")
		written.erase("battle_speed")
		if original.is_empty():
			original = written
		else:
			check(written == original, "speed selection changes no other saved field")
		var loaded := make_game()
		loaded._load_save()
		check(loaded.battle_speed == speed, "real v6 reader round-trips speed")
		var expected: Variant = JSON.parse_string(JSON.stringify([game.hp, game.mp, game.xp, game.training, game.party, game.trail.field_minutes]))
		var actual: Variant = JSON.parse_string(JSON.stringify([loaded.hp, loaded.mp, loaded.xp, loaded.training, loaded.party, loaded.trail.field_minutes]))
		check(actual == expected, "legacy character/inventory/clock survive load")
		# Legacy reader materializes zero-count item keys; compare actual quantities.
		for item: String in game.ItemCatalog.ITEMS:
			check(loaded._item_count(item) == game._item_count(item), "legacy inventory quantities preserved")
		release_game(loaded)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.SAVE_PATH))
	release_game(game)
	var reference := {}
	for speed in [1, 2, 3]:
		game = make_game()
		game.page = game.Page.BATTLE
		game.battle_speed = speed
		game.battle_rng.seed = 8421
		game.arena = TestArena.new()
		game.battle_hud = TestHUD.new()
		game.guide_line = Label.new()
		game._prepare_foes(game.catalog.encounters[0])
		game.commands["slime"] = {"action": game.Command.MERA, "foe": game.ENEMY_SLOT}
		game.effects.apply("slime", "poison", 3)
		game.trail.suspend()
		var clock := game.trail.field_minutes
		game._resolve_turn()
		game.trail._physics_process(0.1)
		check(game.arena.observed_scale == speed, "actual turn presentation uses selected scale")
		check(Engine.time_scale == 1.0, "turn restores normal time scale")
		check(game.trail.field_minutes == clock, "battle cannot advance field clock")
		var state := {"hp": game.hp.duplicate(true), "mp": game.mp.duplicate(true), "foes": game.foes.duplicate(true), "rng": game.battle_rng.state, "events": game.arena.captured.duplicate(true), "poison": game.effects.has("slime", "poison"), "turn": game.battle_turn}
		if reference.is_empty():
			reference = state
		else:
			check(state == reference, "same seed: HP/MP/effects/RNG/results independent of speed")
		game.arena.free()
		game.battle_hud.free()
		game.guide_line.free()
		release_game(game)
	print("SYNTHETIC battle speed: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
