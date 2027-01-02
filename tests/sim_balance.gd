extends SceneTree

## Automatyczny playtest balansu prototypu (nie część CI):
## godot --headless --path . --script res://tests/sim_balance.gd -- map=las specs=a
## (bez argumentów: Łąka, specjalizacje na zmianę A/B)
## Strategia: sensowny skład wież, dokupywanie i ulepszanie między falami,
## przy poziomie 3 wybór specjalizacji wg specs=mix|a|b, a co 2 fale
## wybór perku wg listy priorytetów (obrażenia > tempo > typ wieży >
## krytyki > zasięg > pancerz > spowolnienie > skarb).

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var map_id := "laka"
	var specs_mode := "mix"
	var strategy := "good"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("map="):
			map_id = arg.trim_prefix("map=")
		if arg.begins_with("specs="):
			specs_mode = arg.trim_prefix("specs=")
		if arg.begins_with("strategy="):
			strategy = arg.trim_prefix("strategy=")
	var packed: PackedScene = load("res://scenes/main.tscn")
	var game: Node2D = packed.instantiate()
	game.save_path_override = "user://sim_balance.cfg"
	root.add_child(game)
	await process_frame
	seed(20270102)
	game.perk_rng.seed = 20270102
	game.start_game(map_id)
	print("Mapa: ", map_id, " strategia: ", strategy)
	var wishlist_laka := [
		["archer", Vector2(590, 405)],
		["archer", Vector2(510, 470)],
		["frost", Vector2(920, 470)],
		["archer", Vector2(780, 330)],
		["cannon", Vector2(1120, 380)],
		["bolt", Vector2(1170, 560)],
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
	var wishlist_pustynia := [
		["archer", Vector2(700, 420)],
		["archer", Vector2(520, 520)],
		["frost", Vector2(880, 360)],
		["bolt", Vector2(760, 130)],
		["cannon", Vector2(1050, 470)],
		["archer", Vector2(420, 300)],
		["bolt", Vector2(1120, 200)],
		["frost", Vector2(250, 560)],
		["archer", Vector2(1250, 520)],
		["cannon", Vector2(650, 340)],
	]
	var wishlist_lodowa := [
		["archer", Vector2(600, 300)],
		["frost", Vector2(760, 440)],
		["cannon", Vector2(1050, 330)],
		["archer", Vector2(380, 320)],
		["bolt", Vector2(1120, 280)],
		["archer", Vector2(1000, 420)],
		["frost", Vector2(740, 300)],
		["cannon", Vector2(1200, 420)],
		["bolt", Vector2(500, 290)],
		["archer", Vector2(880, 300)],
	]
	var wishlists := {
		"laka": wishlist_laka, "las": wishlist_las,
		"pustynia": wishlist_pustynia, "lodowa": wishlist_lodowa,
	}
	var wishlist: Array = wishlists.get(map_id, wishlist_laka)
	if strategy == "archers":
		var only_archers: Array = []
		for item in wishlist:
			only_archers.append(["archer", item[1]])
		wishlist = only_archers
	elif strategy == "weak":
		# Słaby/chaotyczny gracz: dobre miejsca, ale skład prawie samych
		# Łuczników, maksymalnie 4 wieże, ulepszenia tylko do poziomu 2
		# (bez specjalizacji) i perki ekonomiczne zamiast bojowych.
		var weak_list: Array = []
		var weak_kinds := ["archer", "archer", "frost", "archer"]
		for i in weak_kinds.size():
			weak_list.append([weak_kinds[i], wishlist[i][1]])
		wishlist = weak_list
	var next_buy := 0
	var max_progress := 0.0
	var death_progress_sum := 0.0
	var death_count := 0
	var crossed_half := 0
	var seen_enemies := {}
	var start_lives: int = game.lives
	for wave_number in range(1, game.Data.wave_count(map_id) + 1):
		# Dokupuj z listy życzeń, potem ulepszaj najtańsze wieże.
		while next_buy < wishlist.size() and not (strategy == "good" and game.towers.size() >= 7):
			var item: Array = wishlist[next_buy]
			if game.placement_error(item[1]) != "":
				print("POMINIĘTO ", item[0], " ", item[1], ": ",
					game.placement_error(item[1]))
				next_buy += 1
			elif game.place_tower(str(item[0]), item[1]):
				next_buy += 1
			else:
				break
		# Ulepszaj najtańsze wieże; poziom 3 tylko z nadwyżki ponad
		# koszt kolejnej wieży z listy życzeń (nowa wieża > poziom 3,
		# ale poziom 2 opłaca się zawsze).
		var reserve := 0
		if strategy == "weak":
			reserve = 100000
		# Dobra strategia: ulepszenia wg DPS/złoto mają pierwszeństwo
		# przed kolejną wieżą z listy (reserve = 0).
		var upgraded := true
		while upgraded:
			upgraded = false
			var best_index := -1
			var best_value := -1.0
			for tower_index in game.towers.size():
				var tower: Dictionary = game.towers[tower_index]
				if int(tower.level) >= 3:
					continue
				var cost: int = game._upgrade_cost(tower)
				if game.gold < cost:
					continue
				if int(tower.level) == 2 and game.gold - cost < reserve:
					continue
				# Wybieraj ulepszenie o najlepszym przyroście DPS na złoto
				# (specjalizację przybliżamy gałęzią A).
				var before: Dictionary = game.tower_stats(tower)
				var upgraded_tower := tower.duplicate()
				upgraded_tower.level = int(tower.level) + 1
				if int(upgraded_tower.level) == 3:
					upgraded_tower.specialization = "A"
				var after: Dictionary = game.tower_stats(upgraded_tower)
				var dps_gain := float(after.damage) / float(after.cooldown) \
					- float(before.damage) / float(before.cooldown)
				var value := dps_gain / float(cost)
				if value > best_value:
					best_value = value
					best_index = tower_index
			if best_index >= 0:
				var tower: Dictionary = game.towers[best_index]
				game.inspected_tower = tower
				var gold_before: int = game.gold
				game._on_upgrade_pressed()
				if game.choosing_spec:
					var branch := "A"
					if specs_mode == "b" or (specs_mode == "mix" and best_index % 2 == 1):
						branch = "B"
					game.choose_specialization(branch)
					if game.choosing_spec:
						# Nie stać na specjalizację: anuluj jak gracz.
						game._close_spec_panel()
				if game.gold < gold_before:
					upgraded = true
		game.tower_panel.visible = false
		game.start_wave()
		var steps := 0
		while game.wave_running and not game.game_over and steps < 20000:
			game._update_game(0.05)
			var alive_ids := {}
			for enemy in game.enemies:
				var progress := float(enemy.distance) / float(game._path_total)
				max_progress = maxf(max_progress, progress)
				alive_ids[(enemy.node as Node).get_instance_id()] = progress
			for enemy_id in seen_enemies.keys():
				if not alive_ids.has(enemy_id):
					var last_progress := float(seen_enemies[enemy_id])
					if last_progress < 0.99:
						death_progress_sum += last_progress
						death_count += 1
						if last_progress >= 0.5:
							crossed_half += 1
					seen_enemies.erase(enemy_id)
			for enemy_id in alive_ids.keys():
				seen_enemies[enemy_id] = alive_ids[enemy_id]
			steps += 1
		var perk_note := ""
		if game.choosing_perk:
			var priority := ["damage", "rate", "bolt", "cannon", "archer",
				"frost", "crit", "range", "armored", "slow_enemies", "treasure"]
			if strategy == "weak":
				priority = ["treasure", "slow_enemies", "range", "crit",
					"armored", "frost", "archer", "cannon", "bolt", "rate", "damage"]
			var chosen := str(game.perk_offers[0])
			for candidate in priority:
				if candidate in game.perk_offers:
					chosen = candidate
					break
			game.choose_perk(chosen)
			perk_note = " perk=" + chosen
		print("Fala %d: życia=%d złoto=%d wieże=%d czas=%.0fs%s" % [
			wave_number, game.lives, game.gold, game.towers.size(),
			steps * 0.05, perk_note])
		if game.game_over and not game.won:
			print("WYNIK: PRZEGRANA na fali ", wave_number,
				" życia=", game.lives, " złoto=", game.gold,
				" max_postep=%.0f%%" % (max_progress * 100.0),
				" przecieki_zyc=", start_lives - game.lives,
				" srednia_smierc=%.0f%%" % (100.0 * death_progress_sum / maxi(death_count, 1)),
				" za_polowa=%d/%d" % [crossed_half, death_count])
			quit(0)
			return
	if game.won:
		max_progress = maxf(max_progress, 0.0)
	print("WYNIK: ", "WYGRANA" if game.won else "PRZEGRANA",
		" życia=", game.lives, " złoto=", game.gold,
		" max_postep=%.0f%%" % (max_progress * 100.0),
		" przecieki_zyc=", start_lives - game.lives,
		" srednia_smierc=%.0f%%" % (100.0 * death_progress_sum / maxi(death_count, 1)),
		" za_polowa=%d/%d" % [crossed_half, death_count])
	quit(0)
