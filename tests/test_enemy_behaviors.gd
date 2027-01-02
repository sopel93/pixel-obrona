extends SceneTree

## Zachowania wrogów i balans fal prototypu.
const Data := preload("res://scripts/data.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	# Brak ściany HP na falach 3-4: łączne HP rośnie gładko.
	for wave_number in range(2, Data.WAVES.size() + 1):
		var ratio := Data.wave_total_hp(wave_number) / Data.wave_total_hp(wave_number - 1)
		_check(ratio < 1.9, "fala %d rośnie za mocno: x%.2f" % [wave_number, ratio])
	# Piorun wzmocniony w 0.7.0 (18 -> 22 obrażenia, szybszy, tańszy).
	_check(float(Data.TOWERS.bolt.damage) >= 22.0, "Piorun ma mieć co najmniej 22 obrażenia")
	_check(float(Data.TOWERS.bolt.cooldown) <= 1.0 and int(Data.TOWERS.bolt.cost) <= 100,
		"Piorun ma strzelać co 1,0 s i kosztować co najwyżej 100")
	# Armata nie trafia latających, Łucznik tak; Rycerz/Boss opancerzeni.
	_check(not bool(Data.TOWERS.cannon.can_hit_flying), "Armata nie powinna trafiać Nietoperzy")
	_check(bool(Data.ENEMIES.bat.flying), "Nietoperz ma latać")
	_check(bool(Data.ENEMIES.knight.armored) and bool(Data.ENEMIES.boss.armored),
		"Rycerz i Boss mają mieć pancerz")

	var packed: PackedScene = load("res://scenes/main.tscn")
	var game: Node2D = packed.instantiate()
	root.add_child(game)
	await process_frame
	# Pancerz: Łucznik zadaje Rycerzowi połowę, Piorun pełne obrażenia.
	game.wave = 5
	var knight: Dictionary = game.spawn_enemy("knight", 300.0)
	var hp_before := float(knight.hp)
	game.damage_enemy(knight, 20.0, "archer")
	_check(absf(hp_before - float(knight.hp) - 10.0) < 0.01, "pancerz ma ciąć obrażenia Łucznika o połowę")
	hp_before = float(knight.hp)
	game.damage_enemy(knight, 20.0, "bolt")
	_check(absf(hp_before - float(knight.hp) - 20.0) < 0.01, "Piorun ma zadawać pełne obrażenia")
	# Śmierć daje złoto i usuwa wroga.
	var gold_before: int = game.gold
	game.damage_enemy(knight, 99999.0, "bolt")
	_check(game.gold == gold_before + int(Data.ENEMIES.knight.reward), "śmierć wroga ma dawać złoto")
	_check(game.enemies.is_empty(), "martwy wróg ma zniknąć z listy")
	game.free()
	if failures > 0:
		push_error("Enemy/balance tests failed: %d" % failures)
		quit(1)
		return
	print("PASS: smooth wave growth, bolt buff, armor/flying rules, kill reward")
	quit(0)

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("FAIL: " + message)
