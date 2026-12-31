extends SceneTree

## Automatyczny playtest balansu prototypu (nie część CI):
## godot --headless --path . --script res://tests/sim_balance.gd -- map=las specs=a
## (bez argumentów: Łąka, specjalizacje na zmianę A/B)
## Strategia: sensowny skład wież, dokupywanie i ulepszanie między falami,
## przy poziomie 3 wybór specjalizacji wg specs=mix|a|b.

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var map_id := "laka"
	var specs_mode := "mix"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("map="):
			map_id = arg.trim_prefix("map=")
		if arg.begins_with("specs="):
			specs_mode = arg.trim_prefix("specs=")
	var packed: PackedScene = load("res://scenes/main.tscn")
	var game: Node2D = packed.instantiate()
	game.save_path_override = "user://sim_balance.cfg"
	root.add_child(game)
	await process_frame
	game.start_game(map_id)
	print("Mapa: ", map_id)
	var wishlist_laka := [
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
	var wishlist_las := [
		["archer", Vector2(620, 300)],
		["frost", Vector2(1030, 385)],
		["archer", Vector2(450, 300)],
		["cannon", Vector2(760, 320)],
		["bolt", Vector2(1150, 405)],
		["archer", Vector2(300, 300)],
		["frost", Vector2(700, 430)],
		["cannon", Vector2(1080, 300)],
		["bolt", Vector2(520, 430)],
		["archer", Vector2(1250, 390)],
	]
	var wishlist: Array = wishlist_las if map_id == "las" else wishlist_laka
	var next_buy := 0
	for wave_number in range(1, game.Data.wave_count(map_id) + 1):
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
			for tower_index in game.towers.size():
				var tower: Dictionary = game.towers[tower_index]
				if int(tower.level) < 3:
					game.inspected_tower = tower
					var gold_before: int = game.gold
					game._on_upgrade_pressed()
					if game.choosing_spec:
						var branch := "A"
						if specs_mode == "b" or (specs_mode == "mix" and tower_index % 2 == 1):
							branch = "B"
						game.choose_specialization(branch)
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
