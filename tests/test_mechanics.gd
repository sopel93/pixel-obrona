extends SceneTree

## Mechaniki prototypu: stawianie wież, fale, przeciek, wygrana/przegrana.
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var game: Node2D = packed.instantiate()
	game.save_path_override = "user://test_mechanics.cfg"
	root.add_child(game)
	await process_frame

	_check(game.gold == 170 and game.lives == 15, "start: 170 złota, 15 żyć")
	# Stawianie: dobre miejsce działa i kosztuje, droga i staw odrzucają.
	_check(game.place_tower("archer", Vector2(590, 405)), "Łucznik powinien stanąć przy drodze")
	_check(game.gold == 125, "postawienie Łucznika kosztuje 45")
	_check(not game.place_tower("frost", Vector2(590, 405)), "zajęte miejsce ma być odrzucone")
	_check(game.placement_error(Vector2(360, 405)) != "", "droga ma być zablokowana")
	_check(game.placement_error(Vector2(398, 140)) != "", "staw ma być zablokowany")
	_check(game.place_tower("cannon", Vector2(780, 330)), "Armata powinna stanąć w środku łąki")
	_check(game.gold == 35, "po Armacie (90) zostaje 35 złota")
	_check(not game.place_tower("bolt", Vector2(920, 470)), "za mało złota na Pioruna")

	# Fala startuje i spawnuje wrogów; symulacja kilku sekund bez błędów.
	game.start_wave()
	_check(game.wave == 1 and game.wave_running, "fala 1 powinna ruszyć")
	for i in 600:
		game._update_game(0.05)
	_check(game.lives > 0, "po fali 1 gracz powinien żyć")

	# Przeciek Bossa zabiera 5 żyć.
	var lives_before: int = game.lives
	game.wave = 8
	var boss: Dictionary = game.spawn_enemy("boss", game._path_total - 1.0)
	game._update_game(0.2)
	_check(game.lives == lives_before - 5, "przeciek Bossa ma zabierać 5 żyć")
	_check(game.game_over and not game.won, "Boss w zamku = porażka mimo żyć")

	# Ulepszenie zwiększa obrażenia.
	var tower: Dictionary = game.towers[0]
	var dmg_before := float(game.tower_stats(tower).damage)
	game.gold = 500
	game.inspected_tower = tower
	game._on_upgrade_pressed()
	_check(int(tower.level) == 2, "ulepszenie ma podnieść poziom")
	_check(float(game.tower_stats(tower).damage) > dmg_before, "ulepszenie ma zwiększyć obrażenia")

	game.free()
	if failures > 0:
		push_error("Mechanics tests failed: %d" % failures)
		quit(1)
		return
	print("PASS: placement rules, wave flow, boss leak, upgrade")
	quit(0)

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("FAIL: " + message)
