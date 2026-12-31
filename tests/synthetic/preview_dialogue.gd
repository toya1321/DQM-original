extends SceneTree
## Isolated visual fixture: real game scene, no player save writes.
func _initialize() -> void:
	if OS.get_environment("DQM_DIALOGUE_PREVIEW") != "1":
		printerr("Set DQM_DIALOGUE_PREVIEW=1 with isolated XDG directories for visual testing")
		quit(2)
		return
	call_deferred("start")


func start() -> void:
	var game: Variant = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.trail.set_field_minutes(18 * 60)
	game.trail.load_location("serica", Vector2(3.6, 4.2))
	game._talk_resident("talk:serica/1", {"name": "男の子", "pages": ["ねえねえ　知ってる？　壺や樽を　しらべると　いいものが　あるんだよ。"]})
