extends SceneTree

## Perki co 2 fale (0.7.0): pula bez martwych opcji, wybór 1 z 3,
## kumulacja, reset, efekty w statystykach/ekonomii oraz dane balansu
## (gładki wzrost HP fal, udział Bossa w finale, skalowanie map).
const Data := preload("res://scripts/data.gd")
const TEST_PATH := "user://test_perks.cfg"
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	# Dane perków: komplet opisów, złoto Skarbu rośnie z falą.
	_check(Data.PERKS.size() >= 10, "pula perków ma co najmniej 10 opcji")
	for perk_id in Data.PERKS:
		var perk: Dictionary = Data.PERKS[perk_id]
		_check(str(perk.name) != "" and str(perk.desc) != "" and str(perk.icon) != "",
			"perk %s ma nazwę, opis i ikonę" % perk_id)
	_check(Data.treasure_gold(12) > Data.treasure_gold(2) * 2,
		"Skarb Króla skaluje się z falą (nie traci wartości)")

	# Balans fal: brak ścian HP na każdej mapie, Boss to finał.
	var previous_final_hp := 0.0
	for map_id in Data.map_ids():
		var count := Data.wave_count(map_id)
		for wave_number in range(2, count + 1):
			var ratio := Data.wave_total_hp(wave_number, map_id) \
				/ Data.wave_total_hp(wave_number - 1, map_id)
			_check(ratio < 1.9, "%s fala %d rośnie za mocno: x%.2f" % [map_id, wave_number, ratio])
			_check(ratio > 0.9, "%s fala %d słabnie: x%.2f" % [map_id, wave_number, ratio])
		var boss_share := float(Data.ENEMIES.boss.hp) \
			* Data.wave_hp_multiplier(count, map_id) / Data.wave_total_hp(count, map_id)
		_check(boss_share >= 0.25,
			"%s: Boss ma co najmniej 25%% HP finału (ma %.0f%%)" % [map_id, boss_share * 100.0])
		var final_hp := Data.wave_total_hp(count, map_id)
		_check(final_hp > previous_final_hp,
			"%s: finał trudniejszy niż poprzednia mapa" % map_id)
		previous_final_hp = final_hp

	# Regresja trudności 0.9.0: mapy mają rosnące mnożniki HP,
	# wrogowie są szybcy, a Łucznik nie dominuje zasięgiem.
	_check(float(Data.MAPS.laka.hp_mult) >= 1.1, "Łąka ma podniesione HP wrogów")
	_check(float(Data.MAPS.las.hp_mult) > float(Data.MAPS.laka.hp_mult),
		"Las trudniejszy od Łąki (mnożnik HP)")
	_check(float(Data.MAPS.lodowa.hp_mult) >= 1.2, "Lodowa ma najwyższy mnożnik HP")
	_check(float(Data.ENEMIES.bat.speed) >= 74.0, "Nietoperz jest szybki")
	_check(float(Data.TOWERS.archer.range) <= 150.0, "Łucznik nie dominuje zasięgiem")
	_check(float(Data.TOWERS.cannon.damage) >= 40.0, "Armata mocna obszarowo")
	_check(Data.wave_total_hp(8, "laka") > 3000.0, "finał Łąki ma realne HP")

	var packed: PackedScene = load("res://scenes/main.tscn")
	var game: Node2D = packed.instantiate()
	game.save_path_override = TEST_PATH
	root.add_child(game)
	await process_frame
	game.start_game("laka")
	game.perk_rng.seed = 12345

	# Pula: perki pod typ wieży tylko, gdy gracz ma taką wieżę.
	_check(not ("bolt" in game.perk_pool()), "bez Pioruna perk Pioruna się nie losuje")
	_check("damage" in game.perk_pool(), "perk ogólny zawsze w puli")
	_check(game.place_tower("archer", Vector2(590, 405), true), "Łucznik postawiony")
	_check(game.place_tower("bolt", Vector2(1120, 380), true), "Piorun postawiony")
	_check("bolt" in game.perk_pool(), "z Piorunem perk Pioruna w puli")
	_check(not ("cannon" in game.perk_pool()), "bez Armaty perk Armaty się nie losuje")

	# Oferty: 3 różne, panel widoczny, fala nie startuje w trakcie wyboru.
	var offers: Array = game.roll_perk_offers()
	_check(offers.size() == 3, "losowane są 3 oferty")
	_check(offers[0] != offers[1] and offers[1] != offers[2] and offers[0] != offers[2],
		"oferty są różne")

	# Po fali 2 (parzystej, nie ostatniej) otwiera się wybór perku.
	game.wave = 2
	game.wave_running = true
	game._check_wave_end()
	_check(game.choosing_perk and game.perk_panel.visible, "po fali 2 wybór perku")
	_check(game.perk_offers.size() == 3, "panel pokazuje 3 oferty")
	_check(game.perk_buttons[0].text != "", "karta perku ma opis")
	_check(game.wave_button.disabled, "przycisk fali zablokowany podczas wyboru")
	game.start_wave()
	_check(game.wave == 2 and not game.wave_running, "fala nie startuje podczas wyboru perku")
	_check(not game.choose_perk("nie_ma_takiego"), "nieznany perk odrzucony")
	_check(game.choosing_perk, "po odrzuceniu wybór nadal trwa")
	var chosen := str(game.perk_offers[0])
	_check(game.choose_perk(chosen), "wybór perku działa")
	_check(game.perk_count(chosen) == 1, "perk zapisany")
	_check(not game.choosing_perk and not game.perk_panel.visible, "panel zamknięty po wyborze")
	_check(game.perk_label.text != "", "HUD pokazuje aktywne perki")

	# Po fali nieparzystej perku nie ma.
	game.wave = 3
	game.wave_running = true
	game._check_wave_end()
	_check(not game.choosing_perk, "po fali 3 brak perku")

	# Efekty i kumulacja: obrażenia, tempo, zasięg, typ wieży.
	var archer: Dictionary = game.towers[0]
	var bolt: Dictionary = game.towers[1]
	game.perk_counts = {}
	var base_archer: Dictionary = game.tower_stats(archer)
	var base_bolt: Dictionary = game.tower_stats(bolt)
	game.open_perk_choice(["damage", "rate", "range"])
	_check(game.choose_perk("damage"), "perk obrażeń wybrany")
	game.open_perk_choice(["damage", "rate", "range"])
	_check(game.choose_perk("damage"), "ten sam perk kumuluje się")
	var buffed: Dictionary = game.tower_stats(archer)
	_check(absf(float(buffed.damage) / float(base_archer.damage) - 1.12 * 1.12) < 0.001,
		"obrażenia +12%% za każdy perk, kumulacyjnie")
	game.open_perk_choice(["rate", "range", "bolt"])
	_check(game.choose_perk("bolt"), "perk Pioruna wybrany")
	var buffed_bolt: Dictionary = game.tower_stats(bolt)
	_check(int(buffed_bolt.chain) == int(base_bolt.chain) + 1, "Piorun trafia o 1 cel więcej")
	_check(float(buffed_bolt.damage) > float(base_bolt.damage), "Piorun zadaje więcej obrażeń")
	game.perk_counts["rate"] = 1
	game.perk_counts["range"] = 1
	game.perk_counts["crit"] = 1
	game.perk_counts["armored"] = 1
	var stats: Dictionary = game.tower_stats(archer)
	_check(float(stats.cooldown) < float(base_archer.cooldown) / 1.09, "tempo +10%")
	_check(absf(float(stats.range) / float(base_archer.range) - 1.08) < 0.001, "zasięg +8%")
	_check(absf(float(stats.crit_chance) - 0.12) < 0.001, "szansa krytyka 12%")
	_check(absf(float(stats.armored_mult) - 1.35) < 0.001, "obrażenia przeciw pancerzowi +35%")

	# Łamacz Pancerzy w praktyce.
	var knight: Dictionary = game.spawn_enemy("knight", 300.0)
	var hp_before := float(knight.hp)
	game.damage_enemy(knight, 20.0, "bolt", false, 0.0, 1.35)
	_check(absf(hp_before - float(knight.hp) - 27.0) < 0.01,
		"perk pancerza zwiększa obrażenia przeciw Rycerzowi")
	game.damage_enemy(knight, 99999.0, "bolt")

	# Skarb Króla: złoto od razu (skalowane falą) i wyższe nagrody.
	game.wave = 6
	var gold_before: int = game.gold
	game.open_perk_choice(["treasure", "damage", "rate"])
	_check("45" in game.perk_buttons[0].text, "karta Skarbu pokazuje kwotę za falę 6")
	_check(game.choose_perk("treasure"), "Skarb wybrany")
	_check(game.gold == gold_before + Data.treasure_gold(6), "Skarb daje złoto od razu")
	gold_before = game.gold
	var knight2: Dictionary = game.spawn_enemy("knight", 300.0)
	game.damage_enemy(knight2, 99999.0, "bolt")
	_check(game.gold == gold_before + int(round(float(Data.ENEMIES.knight.reward) * 1.10)),
		"nagrody za wrogów +10% po Skarbie")

	# Błotniste Drogi: nowi wrogowie idą wolniej.
	game.perk_counts["slow_enemies"] = 2
	var orc: Dictionary = game.spawn_enemy("orc", 300.0)
	_check(absf(float(orc.speed) - float(Data.ENEMIES.orc.speed) * 0.94 * 0.94) < 0.01,
		"wrogowie o 6% wolniej za każdy perk")
	game.damage_enemy(orc, 99999.0, "bolt")

	# Reset: restart i zmiana mapy czyszczą perki.
	game._reset_game()
	_check(game.perk_counts.is_empty() and game.perk_label.text == "",
		"restart czyści perki")
	game.perk_counts = {"damage": 3}
	game.start_game("las")
	_check(game.perk_counts.is_empty(), "zmiana mapy czyści perki")

	# Po ostatniej fali perku nie ma — jest zwycięstwo.
	game.start_game("laka")
	game.wave = Data.wave_count("laka")
	game.wave_running = true
	game._check_wave_end()
	_check(game.won and game.game_over, "ostatnia fala = zwycięstwo")
	_check(not game.choosing_perk and not game.perk_panel.visible,
		"po ostatniej fali brak wyboru perku")

	game.free()
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	if failures > 0:
		push_error("Perk/balance tests failed: %d" % failures)
		quit(1)
		return
	print("PASS: perk pool/offers/choice/stacking/reset/effects, wave balance, boss share")
	quit(0)

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("FAIL: " + message)
