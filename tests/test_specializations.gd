extends SceneTree

## Specjalizacje wież na poziomie 3: dane, panel wyboru, efekty
## (szybkostrzelność, przebicie pancerza, wybuch, spowolnienie,
## łańcuch, ogłuszenie) i trwałość wyboru.
const Data := preload("res://scripts/data.gd")
const TEST_PATH := "user://test_specializations.cfg"
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	# Dane: każda wieża ma dwie opisane specjalizacje.
	for tower_id in Data.TOWERS:
		for branch in ["A", "B"]:
			var spec: Dictionary = Data.specialization(tower_id, branch)
			_check(not spec.is_empty(), "specjalizacja %s/%s istnieje" % [tower_id, branch])
			_check(str(spec.name) != "" and str(spec.desc) != "",
				"specjalizacja %s/%s ma nazwę i opis" % [tower_id, branch])
	_check(Data.specialization("archer", "C").is_empty(), "brak gałęzi C")
	_check(Data.specialization("archer", "").is_empty(), "brak specjalizacji = pusty słownik")

	var packed: PackedScene = load("res://scenes/main.tscn")
	var game: Node2D = packed.instantiate()
	game.save_path_override = TEST_PATH
	root.add_child(game)
	await process_frame
	game.start_game("laka")
	game.gold = 2000

	# Przepływ wyboru: poziom 2 → panel → anuluj → panel → wybór A.
	_check(game.place_tower("archer", Vector2(590, 405)), "Łucznik postawiony")
	var archer: Dictionary = game.towers[0]
	game.inspected_tower = archer
	game._on_upgrade_pressed()
	_check(int(archer.level) == 2, "ulepszenie 1→2 bez panelu")
	_check(not game.spec_panel.visible, "panel specjalizacji ukryty na poziomie 2")
	var gold_before: int = game.gold
	game._on_upgrade_pressed()
	_check(game.spec_panel.visible and game.choosing_spec, "panel wyboru na poziomie 2→3")
	_check(int(archer.level) == 2 and game.gold == gold_before, "samo otwarcie panelu nic nie kosztuje")
	_check("Szybki Łuk" in game.spec_button_a.text, "przycisk A opisuje Szybki Łuk")
	_check("Przebijający Strzał" in game.spec_button_b.text, "przycisk B opisuje Przebijający Strzał")
	game._close_spec_panel()
	_check(not game.spec_panel.visible and int(archer.level) == 2, "anulowanie zostawia poziom 2")
	game._on_upgrade_pressed()
	_check(game.choose_specialization("A"), "wybór specjalizacji A")
	_check(int(archer.level) == 3 and str(archer.specialization) == "A", "poziom 3 + specjalizacja A")
	_check(game.gold < gold_before, "specjalizacja kosztuje złoto")
	_check(not game.spec_panel.visible and not game.choosing_spec, "panel zamknięty po wyborze")
	_check((archer.node as Node2D).has_meta("spec_gem"), "klejnot specjalizacji nad wieżą")
	_check("Szybki Łuk" in game.tower_panel_label.text, "panel wieży pokazuje specjalizację")
	_check(not game.choose_specialization("B"), "nie można zmienić specjalizacji")

	# Efekty statystyk względem gołego poziomu 3.
	var base_archer := {"id": "archer", "level": 3, "specialization": ""}
	var fast_archer := {"id": "archer", "level": 3, "specialization": "A"}
	var pierce_archer := {"id": "archer", "level": 3, "specialization": "B"}
	_check(float(game.tower_stats(fast_archer).cooldown) < float(game.tower_stats(base_archer).cooldown) * 0.7,
		"Szybki Łuk strzela wyraźnie szybciej")
	_check(float(game.tower_stats(pierce_archer).range) == float(game.tower_stats(base_archer).range) + 35.0,
		"Przebijający Strzał: zasięg +35")
	_check(bool(game.tower_stats(pierce_archer).pierce), "Przebijający Strzał przebija pancerz")
	_check(not bool(game.tower_stats(fast_archer).pierce), "Szybki Łuk nie przebija pancerza")

	var base_cannon := {"id": "cannon", "level": 3, "specialization": ""}
	var splash_cannon := {"id": "cannon", "level": 3, "specialization": "A"}
	var heavy_cannon := {"id": "cannon", "level": 3, "specialization": "B"}
	_check(float(game.tower_stats(splash_cannon).splash) > float(game.tower_stats(base_cannon).splash) * 1.4,
		"Wielki Wybuch: większy splash")
	_check(float(game.tower_stats(heavy_cannon).damage) > float(game.tower_stats(base_cannon).damage) * 1.6,
		"Ciężkie Pociski: dużo większe obrażenia")

	var base_frost := {"id": "frost", "level": 3, "specialization": ""}
	var deep_frost := {"id": "frost", "level": 3, "specialization": "A"}
	var shard_frost := {"id": "frost", "level": 3, "specialization": "B"}
	_check(absf(float(game.tower_stats(deep_frost).slow) - 0.65) < 0.001,
		"Głęboki Mróz: spowolnienie 65%")
	_check(absf(float(game.tower_stats(deep_frost).slow_time) - 2.6) < 0.001,
		"Głęboki Mróz: dłuższe spowolnienie")
	_check(float(game.tower_stats(shard_frost).damage) > float(game.tower_stats(base_frost).damage) * 2.5,
		"Lodowe Odłamki: obrażenia x2,6")

	var storm_bolt := {"id": "bolt", "level": 3, "specialization": "A"}
	var stun_bolt := {"id": "bolt", "level": 3, "specialization": "B"}
	_check(int(game.tower_stats(storm_bolt).chain) == 6, "Burza: łańcuch na 6 celów")
	_check(absf(float(game.tower_stats(stun_bolt).stun) - 0.45) < 0.001,
		"Ogłuszający Grom: ogłuszenie 0,45 s")

	# Przebicie pancerza w praktyce: Rycerz dostaje pełne obrażenia.
	var knight: Dictionary = game.spawn_enemy("knight", 300.0)
	var hp_before := float(knight.hp)
	game.damage_enemy(knight, 20.0, "archer", false)
	_check(absf(hp_before - float(knight.hp) - 10.0) < 0.01, "pancerz tnie strzał Łucznika o połowę")
	hp_before = float(knight.hp)
	game.damage_enemy(knight, 20.0, "archer", true)
	_check(absf(hp_before - float(knight.hp) - 20.0) < 0.01, "przebicie ignoruje pancerz")

	# Ogłuszenie w praktyce: błyskawica zatrzymuje wroga.
	_check(game.place_tower("bolt", Vector2(1120, 380), true), "Piorun postawiony")
	var bolt: Dictionary = game.towers[game.towers.size() - 1]
	bolt.level = 3
	bolt.specialization = "B"
	var orc: Dictionary = game.spawn_enemy("orc", 700.0)
	(orc.node as Node2D).position = Vector2(1050, 380)
	game._lightning_strike(bolt, orc, game.tower_stats(bolt))
	_check(float(orc.stun_timer) > 0.0, "błyskawica ogłusza wroga")
	var distance_before := float(orc.distance)
	game._update_enemies(0.2)
	_check(absf(float(orc.distance) - distance_before) < 0.001, "ogłuszony wróg stoi w miejscu")
	game._update_enemies(0.5)
	var distance_after_stun := float(orc.distance)
	game._update_enemies(0.2)
	_check(float(orc.distance) > distance_after_stun, "po ogłuszeniu wróg idzie dalej")

	game.free()
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	if failures > 0:
		push_error("Specialization tests failed: %d" % failures)
		quit(1)
		return
	print("PASS: specialization data, choice panel, stat effects, pierce, stun")
	quit(0)

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("FAIL: " + message)
