extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var game: Node = packed.instantiate()
	root.add_child(game)
	await process_frame

	assert(game.has_method("_process_enemy_deaths"), "Enemy death processing must be independently testable")
	assert(game.has_method("_update_healer_support"), "Healer support must be independently testable")

	game.queue_free()
	print("PASS: enemy behavior test hooks are available")
	quit(0)
