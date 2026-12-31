extends SceneTree

## Dźwięk: pliki audio ładują się, mają sensowną długość, muzyka
## zapętla się, throttle ogranicza powtórki, wyciszenie działa.
const SoundScript := preload("res://scripts/sound.gd")
const TEST_PATH := "user://test_audio.cfg"
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	# Każdy efekt istnieje i ma sensowną długość.
	for id in SoundScript.SOUNDS:
		var stream: AudioStream = load(SoundScript.SOUNDS[id][0])
		_check(stream != null, "dźwięk %s ładuje się" % id)
		if stream:
			_check(stream.get_length() > 0.03 and stream.get_length() < 2.0,
				"dźwięk %s ma sensowną długość (%.2f s)" % [id, stream.get_length()])
	var music: AudioStream = load(SoundScript.MUSIC_PATH)
	_check(music != null and music.get_length() > 10.0, "muzyka w tle ładuje się i jest długa")

	var packed: PackedScene = load("res://scenes/main.tscn")
	var game: Node2D = packed.instantiate()
	game.save_path_override = TEST_PATH
	root.add_child(game)
	await process_frame
	var sound: Node = game.sound
	_check(sound != null, "menedżer dźwięku istnieje")
	_check(sound.streams.size() == SoundScript.SOUNDS.size(), "wszystkie efekty załadowane")
	_check(sound.music_player.stream != null, "odtwarzacz muzyki ma strumień")
	_check(sound.music_player.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD,
		"muzyka zapętlona")
	_check(sound.music_started, "muzyka startuje od menu")

	# Throttle: ten sam efekt nie gra częściej niż co minimalny odstęp.
	_check(sound.play("hit"), "pierwsze trafienie gra")
	_check(not sound.play("hit"), "natychmiastowa powtórka zablokowana przez throttle")
	_check(sound.play("shoot_archer"), "inny efekt gra od razu")
	# Limit głosów: zalew różnych efektów nie przekracza puli.
	for id in SoundScript.SOUNDS:
		sound.play(id)
	_check(sound.active_voice_count() <= SoundScript.MAX_VOICES,
		"liczba głosów w limicie puli")
	_check(not sound.play("nie_ma_takiego"), "nieznany dźwięk odrzucony")

	# Wyciszenie: magistrala cicha i play() odmawia; po włączeniu wraca.
	sound.set_muted(true)
	_check(AudioServer.is_bus_mute(0), "wyciszenie magistrali")
	_check(not sound.play("ui_click"), "wyciszony dźwięk nie gra")
	sound.set_muted(false)
	_check(not AudioServer.is_bus_mute(0), "dźwięk przywrócony")

	# Przyciski wyciszenia w menu i pauzie istnieją i przełączają stan.
	_check(game.menu_mute_button != null and game.pause_mute_button != null,
		"przyciski wyciszenia w menu i pauzie")
	game._toggle_muted()
	_check(game.save_game.muted and "WYŁ" in game.menu_mute_button.text,
		"przycisk menu pokazuje WYŁ")
	game._toggle_muted()
	_check(not game.save_game.muted and "WŁ" in game.pause_mute_button.text,
		"przycisk pauzy pokazuje WŁ")

	game.free()
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	if failures > 0:
		push_error("Audio tests failed: %d" % failures)
		quit(1)
		return
	print("PASS: audio files, music loop, throttle, voice cap, mute")
	quit(0)

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("FAIL: " + message)
