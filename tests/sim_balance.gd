extends SceneTree

## Automatyczny playtest balansu prototypu (nie część CI):
## godot --headless --path . --script res://tests/sim_balance.gd
## Strategia: sensowny skład wież, dokupywanie i ulepszanie między falami.

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var game: Node2D = packed.instantiate()
	root.add_child(game)
	await process_frame
	var wishlist := [
		["archer", Vector2(590, 405)],
		["frost", Vector2(920, 470)],
		["archer", Vector2(510, 470)],
		["cannon", Vector2(780, 330)],
		["bolt", Vector2(1120, 380)],
		["archer", Vector2(1170, 560)],
		["frost", Vector2(680, 500)],
		["cannon", Vector2(400, 480)],
		["bolt", Vector2(1180, 300)],
	]
	var next_buy := 0
	for wave_number in range(1, 9):
		# Dokupuj z listy życzeń, potem ulepszaj najtańsze wieże.
		while next_buy < wishlist.size():
			var item: Array = wishlist[next_buy]
			if game.placement_error(item[1]) != "":
				next_buy += 1
			elif game.place_tower(str(item[0]), item[1]):
				next_buy += 1
			else:
				break
		var upgraded := true
		while upgraded:
			upgraded = false
			for tower in game.towers:
				if int(tower.level) < 3:
					game.inspected_tower = tower
					var gold_before: int = game.gold
					game._on_upgrade_pressed()
					if game.gold < gold_before:
						upgraded = true
		game.tower_panel.visible = false
		game.start_wave()
		var steps := 0
		while game.wave_running and steps < 20000:
			game._update_game(0.05)
			steps += 1
		print("Fala %d: życia=%d złoto=%d wieże=%d czas=%.0fs" % [
			wave_number, game.lives, game.gold, game.towers.size(), steps * 0.05])
		if game.lives <= 0:
			print("WYNIK: PRZEGRANA na fali ", wave_number)
			quit(0)
			return
	print("WYNIK: ", "WYGRANA" if game.lives > 0 else "PRZEGRANA",
		" życia=", game.lives, " złoto=", game.gold)
	quit(0)
