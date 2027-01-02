extends SceneTree

## Zapis postępu: gwiazdki, rekord, łańcuch odblokowań map, ustawienia,
## odporność na uszkodzony plik i integracja z menu.
const SaveGameScript := preload("res://scripts/save_game.gd")
const TEST_PATH := "user://test_progress.cfg"
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _cleanup() -> void:
	var absolute := ProjectSettings.globalize_path(TEST_PATH)
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(absolute)

func _run() -> void:
	_cleanup()
	# Świeży zapis: Łąka otwarta, Las zablokowany.
	var save = SaveGameScript.new(TEST_PATH)
	save.load_progress()
	_check(save.is_unlocked("laka"), "Łąka dostępna od razu")
	_check(not save.is_unlocked("las"), "Las zablokowany na starcie")
	_check(not save.is_unlocked("pustynia"), "Pustynia zablokowana na starcie")
	_check(not save.is_unlocked("lodowa"), "Lodowa zablokowana na starcie")
	_check(save.unlock_hint("las") != "", "podpowiedź odblokowania Lasu")
	_check(save.unlock_hint("pustynia") == "Ukończ Las, aby odblokować Pustynię",
		"podpowiedź odblokowania Pustyni")
	_check(save.unlock_hint("lodowa") == "Ukończ Pustynię, aby odblokować Lodową twierdzę",
		"podpowiedź odblokowania Lodowej")
	_check(not save.is_unlocked("nie_ma_takiej"), "nieznana mapa niedostępna")
	_check(not save.is_completed("laka") and save.stars("laka") == 0, "brak postępu na starcie")
	_check(not save.muted and save.start_speed == 1.0, "domyślne ustawienia")

	# Gwiazdki wg pozostałych żyć.
	_check(SaveGameScript.stars_for_lives(15) == 3, "15 żyć = 3 gwiazdki")
	_check(SaveGameScript.stars_for_lives(12) == 3, "12 żyć = 3 gwiazdki")
	_check(SaveGameScript.stars_for_lives(11) == 2, "11 żyć = 2 gwiazdki")
	_check(SaveGameScript.stars_for_lives(7) == 2, "7 żyć = 2 gwiazdki")
	_check(SaveGameScript.stars_for_lives(6) == 1, "6 żyć = 1 gwiazdka")
	_check(SaveGameScript.stars_for_lives(1) == 1, "1 życie = 1 gwiazdka")
	_check(SaveGameScript.stars_for_lives(0) == 0, "0 żyć = 0 gwiazdek")

	# Zwycięstwo na Łące odblokowuje Las i zapisuje rekord.
	var result: Dictionary = save.record_victory("laka", 10, 150)
	_check(int(result.stars) == 2, "zwycięstwo z 10 życiami = 2 gwiazdki")
	_check(int(result.score) == 1150, "wynik = życia*100 + złoto")
	_check("las" in result.newly_unlocked, "Las nowo odblokowany")
	_check(save.is_unlocked("las"), "Las odblokowany po Łące")
	_check(not save.is_unlocked("pustynia"), "Pustynia nadal zablokowana po samej Łące")
	_check(save.unlock_hint("laka") == "", "brak podpowiedzi dla odblokowanej mapy")
	# Łańcuch dalej: Las odblokowuje Pustynię, Pustynia Lodową.
	var result_las: Dictionary = save.record_victory("las", 9, 180)
	_check("pustynia" in result_las.newly_unlocked, "Pustynia nowo odblokowana po Lesie")
	_check(save.is_unlocked("pustynia"), "Pustynia odblokowana po Lesie")
	_check(not save.is_unlocked("lodowa"), "Lodowa nadal zablokowana po Lesie")
	var result_pustynia: Dictionary = save.record_victory("pustynia", 8, 210)
	_check("lodowa" in result_pustynia.newly_unlocked, "Lodowa nowo odblokowana po Pustyni")
	_check(save.is_unlocked("lodowa"), "Lodowa odblokowana po Pustyni")
	_check(save.stars("pustynia") == 2 and save.best_score("pustynia") == 1010,
		"gwiazdki i rekord Pustyni zapisane")
	# Słabszy wynik nie obniża gwiazdek ani rekordu.
	save.record_victory("laka", 3, 20)
	_check(save.stars("laka") == 2, "gwiazdki nie spadają")
	_check(save.best_score("laka") == 1150, "rekord nie spada")

	# Ustawienia + zapis/odczyt (restart aplikacji).
	save.muted = true
	save.start_speed = 2.0
	_check(save.save_progress() == OK, "zapis pliku postępu")
	var reloaded = SaveGameScript.new(TEST_PATH)
	reloaded.load_progress()
	_check(reloaded.is_completed("laka") and reloaded.stars("laka") == 2, "postęp po odczycie")
	_check(reloaded.is_unlocked("las"), "odblokowanie po odczycie")
	_check(reloaded.is_completed("pustynia") and reloaded.is_unlocked("lodowa"),
		"postęp Pustyni i odblokowanie Lodowej po odczycie")
	_check(reloaded.muted and reloaded.start_speed == 2.0, "ustawienia po odczycie")

	# Uszkodzony plik: wartości domyślne, bez wywrotki.
	var file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	file.store_string("to nie jest config {{{ ]]]\nśmieci ;;; === ###")
	file.close()
	var corrupted = SaveGameScript.new(TEST_PATH)
	corrupted.load_progress()
	_check(not corrupted.is_completed("laka"), "uszkodzony plik = świeży postęp")
	_check(not corrupted.is_unlocked("las"), "uszkodzony plik = Las zablokowany")

	# Złe typy wartości w poprawnym configu też nie wywalają gry.
	var config := ConfigFile.new()
	config.set_value("map_laka", "completed", "tak")
	config.set_value("map_laka", "stars", "dużo")
	config.set_value("map_laka", "best_score", -50)
	config.set_value("settings", "muted", 123)
	config.set_value("settings", "start_speed", 99.0)
	config.save(TEST_PATH)
	var wrong_types = SaveGameScript.new(TEST_PATH)
	wrong_types.load_progress()
	_check(not wrong_types.is_completed("laka"), "zły typ completed = false")
	_check(wrong_types.stars("laka") == 0, "zły typ stars = 0")
	_check(wrong_types.best_score("laka") == 0, "ujemny rekord przycięty do 0")
	_check(not wrong_types.muted and wrong_types.start_speed == 1.0, "złe ustawienia = domyślne")

	# Integracja z grą i menu (osobny plik testowy, nie prawdziwy zapis).
	_cleanup()
	var packed: PackedScene = load("res://scenes/main.tscn")
	var game: Node2D = packed.instantiate()
	game.save_path_override = TEST_PATH
	root.add_child(game)
	await process_frame
	_check((game.menu_lock_overlays["las"] as Control).visible, "kłódka na Lesie w menu")
	_check(not (game.menu_lock_overlays["laka"] as Control).visible, "brak kłódki na Łące")
	game.select_map("las")
	_check(game.selected_map_id == "laka", "zablokowanego Lasu nie da się wybrać")
	_check(game.save_game.unlock_hint("las") == "Ukończ Łąkę, aby odblokować Las",
		"napis, jak odblokować Las")
	# Wygrana na Łące: zapis, gwiazdki i odblokowanie w menu.
	game.start_game("laka")
	game.lives = 13
	game.gold = 200
	game._end_game(true)
	_check(game.save_game.is_completed("laka"), "wygrana zapisana w postępie")
	_check(game.save_game.stars("laka") == 3, "13 żyć = 3 gwiazdki w grze")
	_check("★" in game.end_label.text, "panel końca pokazuje gwiazdki")
	_check("Las" in game.end_label.text, "panel końca ogłasza odblokowanie Lasu")
	game._show_menu()
	_check(not (game.menu_lock_overlays["las"] as Control).visible, "kłódka znika po wygranej")
	_check("★★★" in (game.menu_progress_labels["laka"] as Label).text,
		"menu pokazuje gwiazdki Łąki")
	_check("Rekord" in (game.menu_progress_labels["laka"] as Label).text,
		"menu pokazuje rekord Łąki")
	game.select_map("las")
	_check(game.selected_map_id == "las", "Las wybieralny po odblokowaniu")
	# Wyciszenie i prędkość zapisują się od razu.
	game._toggle_muted()
	_check(game.save_game.muted, "wyciszenie włączone")
	_check(AudioServer.is_bus_mute(0), "magistrala audio wyciszona")
	game._on_menu_speed_pressed()
	var after = SaveGameScript.new(TEST_PATH)
	after.load_progress()
	_check(after.muted, "wyciszenie przetrwało zapis/odczyt")
	_check(after.start_speed == 2.0, "prędkość startowa przetrwała zapis/odczyt")
	_check(after.is_completed("laka"), "postęp przetrwał zapis/odczyt")
	game._toggle_muted()
	_check(not AudioServer.is_bus_mute(0), "dźwięk przywrócony po teście")
	game.free()
	_cleanup()

	if failures > 0:
		push_error("Progress tests failed: %d" % failures)
		quit(1)
		return
	print("PASS: save/load, stars, map unlock chain, settings, corrupt data, menu progress")
	quit(0)

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("FAIL: " + message)
