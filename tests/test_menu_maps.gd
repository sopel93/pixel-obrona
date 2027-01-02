extends SceneTree

## Menu główne, wybór mapy, dane czterech map i powrót do menu.
const Data := preload("res://scripts/data.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	# Dane map: cztery mapy, tła 1600x720, trasa od lewej krawędzi do zamku.
	_check(Data.map_ids() == ["laka", "las", "pustynia", "lodowa"],
		"mapy: Łąka, Las, Pustynia, Lodowa twierdza")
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
	_check(Data.wave_count("pustynia") == 12, "Pustynia ma 12 fal")
	_check(Data.wave_count("lodowa") == 14, "Lodowa twierdza ma 14 fal")
	# Boss zamyka każdą mapę i nie pojawia się wcześniej.
	for map_id in Data.map_ids():
		var last_wave := Data.wave_count(map_id)
		_check("boss" in Data.wave_queue(last_wave, map_id),
			"boss w ostatniej fali mapy %s" % map_id)
		for wave_number in range(1, last_wave):
			_check(not ("boss" in Data.wave_queue(wave_number, map_id)),
				"brak bossa przed finałem mapy %s (fala %d)" % [map_id, wave_number])
	# Finały rosną wraz z kampanią.
	_check(Data.wave_total_hp(12, "pustynia") > Data.wave_total_hp(10, "las"),
		"finał Pustyni silniejszy niż finał Lasu")
	_check(Data.wave_total_hp(14, "lodowa") > Data.wave_total_hp(12, "pustynia"),
		"finał Lodowej twierdzy najsilniejszy")
	_check("knight" in Data.wave_queue(4, "pustynia"), "Rycerz już w fali 4 Pustyni")
	_check("knight" in Data.wave_queue(4, "lodowa"), "Rycerz już w fali 4 Lodowej")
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
	_check(game.gold == 205 and game.lives == 15, "start Lasu: 205 złota, 15 żyć")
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
	_check(game.gold == 170 and game.lives == 15, "start Łąki: 170 złota, 15 żyć")
	_check(game.map_title_label.text == "ŁĄKA", "tytuł HUD: ŁĄKA")
	_check(game.placement_error(Vector2(398, 140)) != "", "staw Łąki nadal zablokowany")

	# Pustynia i Lodowa zablokowane do ukończenia poprzednich map.
	game._show_menu()
	_check((game.menu_lock_overlays["pustynia"] as Control).visible,
		"kłódka na Pustyni przed ukończeniem Lasu")
	_check((game.menu_lock_overlays["lodowa"] as Control).visible,
		"kłódka na Lodowej przed ukończeniem Pustyni")
	game.select_map("pustynia")
	_check(game.selected_map_id != "pustynia", "zablokowanej Pustyni nie da się wybrać")
	game.save_game.record_victory("las", 10, 150)
	game._refresh_menu_cards()
	_check(not (game.menu_lock_overlays["pustynia"] as Control).visible,
		"Pustynia odblokowana po Lesie")
	_check((game.menu_lock_overlays["lodowa"] as Control).visible,
		"Lodowa nadal zablokowana po samym Lesie")

	# Start Pustyni: ekonomia, tytuł, walidacja stawiania.
	game.select_map("pustynia")
	game.start_game("pustynia")
	_check(game.current_map_id == "pustynia", "bieżąca mapa to Pustynia")
	_check(game.gold == 270 and game.lives == 15, "start Pustyni: 270 złota, 15 żyć")
	_check(game.map_title_label.text == "PUSTYNIA", "tytuł HUD: PUSTYNIA")
	_check(game.castle_node.position == Data.MAPS.pustynia.castle_pos,
		"zamek na pozycji Pustyni")
	_check(game.placement_error(Vector2(720, 228)) != "", "droga Pustyni zablokowana")
	_check(game.placement_error(Vector2(300, 185)) != "", "oaza zablokowana")
	_check(game.placement_error(Vector2(1390, 360)) != "", "zamek Pustyni zablokowany")
	_check(game.placement_error(Vector2(700, 420)) == "", "piasek wewnątrz S jest dobry")
	_check(game.place_tower("archer", Vector2(700, 420)), "Łucznik staje na Pustyni")
	game.start_wave()
	_check(game.spawn_queue.size() == Data.wave_queue(1, "pustynia").size(),
		"kolejka fali Pustyni")

	# Lodowa odblokowana po Pustyni; start i walidacja.
	game.save_game.record_victory("pustynia", 9, 200)
	game._show_menu()
	_check(not (game.menu_lock_overlays["lodowa"] as Control).visible,
		"Lodowa odblokowana po Pustyni")
	game.select_map("lodowa")
	_check(game.selected_map_id == "lodowa", "wybór Lodowej twierdzy")
	game.start_game("lodowa")
	_check(game.current_map_id == "lodowa", "bieżąca mapa to Lodowa twierdza")
	_check(game.gold == 265 and game.lives == 15, "start Lodowej: 265 złota, 15 żyć")
	_check(game.map_title_label.text == "LODOWA TWIERDZA", "tytuł HUD: LODOWA TWIERDZA")
	_check(game.castle_node.position == Data.MAPS.lodowa.castle_pos,
		"zamek na pozycji Lodowej")
	_check(game.placement_error(Vector2(720, 158)) != "", "droga Lodowej zablokowana")
	_check(game.placement_error(Vector2(320, 565)) != "", "zamarznięte jezioro zablokowane")
	_check(game.placement_error(Vector2(1380, 400)) != "", "zamek Lodowej zablokowany")
	_check(game.placement_error(Vector2(600, 300)) == "", "śnieżna polana jest dobra")
	_check(game.place_tower("frost", Vector2(600, 300)), "Mróz staje na Lodowej")
	game.start_wave()
	_check(game.spawn_queue.size() == Data.wave_queue(1, "lodowa").size(),
		"kolejka fali Lodowej")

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
	print("PASS: menu, 4 maps data/placement/unlock, back to menu, start speed")
	quit(0)

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("FAIL: " + message)
