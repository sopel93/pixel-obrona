extends SceneTree

## Menu główne, wybór mapy, dane drugiej mapy (Las) i powrót do menu.
const Data := preload("res://scripts/data.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	# Dane map: dwie mapy, tła 1600x720, trasa od lewej krawędzi do zamku.
	_check(Data.map_ids() == ["laka", "las"], "mapy: Łąka i Las")
	for map_id in Data.map_ids():
		var data: Dictionary = Data.MAPS[map_id]
		var texture: Texture2D = load(data.texture)
		_check(texture != null and texture.get_width() == 1600 and texture.get_height() == 720,
			"tło mapy %s ma 1600x720" % map_id)
		var path: Array = data.path
		_check((path[0] as Vector2).x < 0.0, "trasa %s zaczyna się za lewą krawędzią" % map_id)
		_check((path[path.size() - 1] as Vector2).distance_to(data.castle_pos) < 130.0,
			"trasa %s kończy się przy zamku" % map_id)
	_check(Data.wave_count("laka") == 8, "Łąka ma 8 fal")
	_check(Data.wave_count("las") == 10, "Las ma 10 fal")
	# Las trudniejszy: więcej HP w porównywalnych falach i wcześniejszy Ork.
	for wave_number in range(2, 8):
		_check(Data.wave_total_hp(wave_number, "las") > Data.wave_total_hp(wave_number, "laka"),
			"fala %d Lasu silniejsza niż Łąki" % wave_number)
	_check(Data.wave_total_hp(10, "las") > Data.wave_total_hp(8, "laka"),
		"finał Lasu silniejszy niż finał Łąki")
	_check("orc" in Data.wave_queue(2, "las"), "Ork już w fali 2 Lasu")
	_check("knight" in Data.wave_queue(4, "las"), "Rycerz już w fali 4 Lasu")

	var packed: PackedScene = load("res://scenes/main.tscn")
	var game: Node2D = packed.instantiate()
	game.save_path_override = "user://test_menu_maps.cfg"
	root.add_child(game)
	await process_frame

	# Start: menu główne, HUD ukryty.
	_check(game.in_menu, "gra startuje w menu")
	_check(game.menu_layer.visible, "menu widoczne na starcie")
	_check(not game.hud_layer.visible, "HUD ukryty w menu")
	_check(game.selected_map_id == "laka", "domyślnie wybrana Łąka")

	# Las zablokowany do ukończenia Łąki (0.5.0): kłódka i brak wyboru.
	_check((game.menu_lock_overlays["las"] as Control).visible, "kłódka na Lesie przed ukończeniem Łąki")
	game.select_map("las")
	_check(game.selected_map_id == "laka", "zablokowanego Lasu nie da się wybrać")
	game.save_game.record_victory("laka", 12, 100)
	game._refresh_menu_cards()
	_check(not (game.menu_lock_overlays["las"] as Control).visible, "kłódka znika po ukończeniu Łąki")

	# Wybór Lasu i start gry na właściwej mapie.
	game.select_map("las")
	_check(game.selected_map_id == "las", "wybór mapy Las")
	_check((game.menu_badges["las"] as Label).visible, "plakietka WYBRANA na Lesie")
	_check(not (game.menu_badges["laka"] as Label).visible, "brak plakietki na Łące")
	game.start_game("las")
	_check(not game.in_menu, "GRAJ wychodzi z menu")
	_check(not game.menu_layer.visible and game.hud_layer.visible, "menu ukryte, HUD widoczny")
	_check(game.current_map_id == "las", "bieżąca mapa to Las")
	_check(game.gold == 190 and game.lives == 15, "start Lasu: 190 złota, 15 żyć")
	_check(game.map_title_label.text == "LAS", "tytuł HUD: LAS")
	_check(game.castle_node.position == Data.MAPS.las.castle_pos, "zamek na pozycji Lasu")

	# Walidacja stawiania na Lesie: droga, gęsty las, zamek, dobre miejsce.
	_check(game.placement_error(Vector2(600, 172)) != "", "droga Lasu zablokowana")
	_check(game.placement_error(Vector2(880, 400)) != "", "zakręt drogi Lasu zablokowany")
	_check(game.placement_error(Vector2(150, 505)) != "", "gęsty las zablokowany")
	_check(game.placement_error(Vector2(1455, 135)) != "", "las w prawym górnym rogu zablokowany")
	_check(game.placement_error(Vector2(1410, 452)) != "", "zamek Lasu zablokowany")
	_check(game.placement_error(Vector2(620, 300)) == "", "polana między pasami drogi jest dobra")
	_check(game.place_tower("archer", Vector2(620, 300)), "Łucznik staje na Lesie")

	# Fala Lasu startuje z właściwej kolejki.
	game.start_wave()
	_check(game.wave == 1 and game.wave_running, "fala 1 Lasu rusza")
	_check(game.spawn_queue.size() == Data.wave_queue(1, "las").size(), "kolejka fali Lasu")
	for i in 300:
		game._update_game(0.05)
	_check(game.lives > 0, "po 15 s fali 1 Lasu gracz żyje")

	# Powrót do menu z pauzy czyści rozgrywkę.
	game._on_pause_pressed()
	_check(game.paused and game.pause_panel.visible, "pauza pokazuje panel")
	game._show_menu()
	_check(game.in_menu and game.menu_layer.visible, "powrót do menu z pauzy")
	_check(not game.hud_layer.visible, "HUD ukryty po powrocie do menu")
	_check(game.towers.is_empty() and game.enemies.is_empty(), "menu czyści wieże i wrogów")
	_check(not game.paused and not game.wave_running, "menu zatrzymuje rozgrywkę")

	# Start Łąki z menu: ekonomia i tytuł bez zmian.
	game.select_map("laka")
	game.start_game("laka")
	_check(game.current_map_id == "laka", "bieżąca mapa to Łąka")
	_check(game.gold == 160 and game.lives == 15, "start Łąki: 160 złota, 15 żyć")
	_check(game.map_title_label.text == "ŁĄKA", "tytuł HUD: ŁĄKA")
	_check(game.placement_error(Vector2(398, 140)) != "", "staw Łąki nadal zablokowany")

	# Prędkość startowa z menu działa w grze.
	game._show_menu()
	game._on_menu_speed_pressed()
	_check(game.start_speed == 2.0, "prędkość startowa x2")
	game.start_game("laka")
	_check(game.speed == 2.0, "gra startuje z prędkością x2")

	game.free()
	if FileAccess.file_exists("user://test_menu_maps.cfg"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_menu_maps.cfg"))
	if failures > 0:
		push_error("Menu/map tests failed: %d" % failures)
		quit(1)
		return
	print("PASS: menu, map select, Las data/placement, back to menu, start speed")
	quit(0)

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("FAIL: " + message)
