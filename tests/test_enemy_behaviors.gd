extends SceneTree

func _initialize() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var game: Node = packed.instantiate()
	root.add_child(game)

	if not game.has_method("_process_enemy_deaths"):
		push_error("RED: Enemy death processing is not independently testable yet")
		quit(1)
		return
	if not game.has_method("_update_healer_support"):
		push_error("RED: Healer support is not independently testable yet")
		quit(1)
		return

	game.queue_free()
	print("PASS: enemy behavior test hooks are available")
	quit(0)
