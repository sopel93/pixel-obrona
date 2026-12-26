extends SceneTree

var failures: int = 0

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		push_error("FAIL: main scene could not be loaded")
		quit(1)
		return
	var game: Node2D = packed.instantiate()
	root.add_child(game)
	game.muted = true
	game.save_path = "user://test_pixel_obrona_mechanics.cfg"
	var absolute_save := ProjectSettings.globalize_path(game.save_path)
	if FileAccess.file_exists(game.save_path):
		DirAccess.remove_absolute(absolute_save)
	game._load_progress()
	game.map_index = 0
	game._reset_level()

	_test_progress_and_unlock(game)
	_test_targeting_modes(game)
	_test_specialization_and_effects(game)
	_test_perks(game)
	_test_freeze_and_speed(game)
	_test_early_wave_call(game)
	_test_boss_escape_is_not_victory(game)
	_test_victory_unlocks_next_map(game)

	if FileAccess.file_exists(game.save_path):
		DirAccess.remove_absolute(absolute_save)
	game.free()
	if failures > 0:
		push_error("Mechanics tests failed: %d" % failures)
		quit(1)
		return
	print("PASS: progress save/unlock, targeting modes, specializations, poison/stun, perks, freeze cooldown, early wave, boss escape")
	quit(0)

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("FAIL: " + message)

func _enemy(kind: String, hp: float, distance: float) -> Dictionary:
	return {
		"kind": kind, "hp": hp, "max_hp": hp, "distance": distance, "speed": 40.0,
		"slow_timer": 0.0, "stun_timer": 0.0, "poison_timer": 0.0, "poison_dps": 0.0,
		"poison_kind": "", "mark_timer": 0.0, "reward": 5,
		"color": Color("#83b75a"), "radius": 17.0
	}

func _tower(id: String, level: int = 1) -> Dictionary:
	var base: Dictionary = {
		"archer": {"range": 145.0, "damage": 8.0, "cooldown": 0.65, "cost": 45, "color": Color("#d6b16b")},
		"cannon": {"range": 125.0, "damage": 24.0, "cooldown": 1.45, "cost": 85, "color": Color("#7d8992")},
		"frost": {"range": 132.0, "damage": 4.0, "cooldown": 0.9, "cost": 65, "color": Color("#78d9ee")},
		"bolt": {"range": 138.0, "damage": 14.0, "cooldown": 1.15, "cost": 105, "color": Color("#e7d66c")}
	}[id]
	return {
		"position": Vector2(640, 360), "color": base.color, "id": id,
		"range": base.range, "damage": base.damage, "cooldown": base.cooldown,
		"timer": 0.0, "level": level, "invested": base.cost,
		"target_mode": 0, "specialization": ""
	}

func _test_progress_and_unlock(game: Node2D) -> void:
	_check(game.unlocked_maps == 1, "only the first map should be unlocked at start")
	var gold_before: int = game.gold
	game._next_map()
	_check(game.map_index == 0, "locked maps must not be selectable")
	_check(game.gold == gold_before, "trying a locked map must not reset the level")
	game.wave = 5
	game._record_best_wave()
	_check(game.best_wave == 5, "best wave should be recorded")
	game.unlocked_maps = 1
	game.best_wave = 0
	game._load_progress()
	_check(game.best_wave == 5, "best wave should survive a save/load round trip")

func _test_targeting_modes(game: Node2D) -> void:
	var size := Vector2(1280, 720)
	var tower := _tower("archer")
	tower.range = 2000.0
	game.enemies.assign([
		_enemy("slime", 50.0, 300.0),
		_enemy("orc", 120.0, 100.0),
		_enemy("bat", 10.0, 200.0)
	])
	tower.target_mode = 0
	_check(game._pick_target(tower, size) == 0, "first mode should target the enemy furthest along the path")
	tower.target_mode = 1
	_check(game._pick_target(tower, size) == 1, "last mode should target the enemy least far along the path")
	tower.target_mode = 2
	_check(game._pick_target(tower, size) == 1, "strong mode should target the enemy with most HP")
	tower.target_mode = 3
	_check(game._pick_target(tower, size) == 2, "weak mode should target the enemy with least HP")
	game.placed_towers.assign([tower])
	game._show_tower_action_panel(0)
	_check(game.tower_info_label.text.contains("Cel: słaby"), "panel should show the current targeting mode")
	game._cycle_target_mode(0)
	_check(int(game.placed_towers[0].target_mode) == 0, "targeting mode should cycle back to first")
	game.enemies.clear()
	game.placed_towers.clear()
	game._hide_tower_action_panel()

func _test_specialization_and_effects(game: Node2D) -> void:
	game.gold = 500
	var archer := _tower("archer", 2)
	var cooldown_before := float(archer.cooldown)
	game.placed_towers.assign([archer])
	_check(not game._upgrade_tower_at(0), "level 3 upgrade without a specialization choice must fail")
	_check(int(game.placed_towers[0].level) == 2, "failed specialization must keep level 2")
	_check(game._upgrade_tower_at(0, "B"), "choosing specialization B should upgrade to level 3")
	_check(str(game.placed_towers[0].specialization) == "B", "specialization should be stored on the tower")
	_check(float(game.placed_towers[0].cooldown) < cooldown_before, "Jad should speed up attacks")

	# Trucizna z trafienia łucznika B działa w czasie.
	var poisoned := _enemy("orc", 100.0, 100.0)
	poisoned.speed = 0.0
	game.enemies.assign([poisoned])
	var shot := {"tower_id": "archer", "specialization": "B", "damage": 40.0}
	game._apply_projectile_hit(shot, game.enemies[0], Vector2(640, 360))
	_check(float(game.enemies[0].poison_timer) > 0.0, "Jad hit should apply poison")
	var hp_after_hit := float(game.enemies[0].hp)
	game._update_enemies(1.0)
	_check(float(game.enemies[0].hp) < hp_after_hit, "poison should deal damage over time")

	# Ogłuszenie armaty A zatrzymuje wroga.
	var stunned := _enemy("orc", 200.0, 100.0)
	game.enemies.assign([stunned])
	var cannon_shot := {"tower_id": "cannon", "specialization": "A", "damage": 10.0, "splash": 90.0}
	game._apply_projectile_hit(cannon_shot, game.enemies[0], Vector2(640, 360))
	_check(float(game.enemies[0].stun_timer) > 0.0, "Ogłusz hit should stun the enemy")
	var distance_before := float(game.enemies[0].distance)
	game._update_enemies(0.4)
	_check(is_equal_approx(float(game.enemies[0].distance), distance_before), "stunned enemy must not move")

	# Piętno mrozu B zwiększa otrzymywane obrażenia o 25%.
	var marked := _enemy("orc", 100.0, 100.0)
	game.enemies.assign([marked])
	var frost_shot := {"tower_id": "frost", "specialization": "B", "damage": 10.0, "slow_duration": 1.8}
	game._apply_projectile_hit(frost_shot, game.enemies[0], Vector2(640, 360))
	_check(float(game.enemies[0].mark_timer) > 0.0, "Piętno hit should mark the enemy")
	var hp_before := float(game.enemies[0].hp)
	game._damage_enemy(game.enemies[0], 40.0)
	_check(is_equal_approx(hp_before - float(game.enemies[0].hp), 50.0), "marked enemy should take 25% more damage")
	game.enemies.clear()
	game.placed_towers.clear()

func _test_perks(game: Node2D) -> void:
	game._reset_buffs()
	game.gold = 100
	game.lives = 10
	game._apply_perk("power")
	_check(is_equal_approx(game.buff_damage, 1.08), "Moc perk should add 8% damage")
	game._apply_perk("range")
	_check(is_equal_approx(game.buff_range, 1.06), "Zasięg perk should add 6% range")
	game._apply_perk("rapid")
	_check(is_equal_approx(game.buff_cooldown, 0.94), "Szybkostrzał perk should reduce cooldown by 6%")
	game._apply_perk("frosts")
	_check(is_equal_approx(float(game.buff_tower.get("frost", 1.0)), 1.25), "Mrozy perk should add 25% frost damage")
	game._apply_perk("gold")
	_check(game.gold == 150, "Złoto perk should grant 50 gold")
	game._apply_perk("heart")
	_check(game.lives == 11, "Serce perk should grant 1 life")
	var stats: Dictionary = game._tower_stats(_tower("frost"))
	_check(float(stats.damage) > 4.0, "perks should affect effective tower stats")
	game._offer_perks()
	_check(game.perk_active, "offering perks should pause the game for a choice")
	_check(game.perk_choices.size() == 3, "perk offer should present exactly 3 choices")
	_check(game.perk_panel.visible, "perk panel should be visible during the choice")
	_check(game._choose_perk(0), "choosing a perk should succeed")
	_check(not game.perk_active and not game.perk_panel.visible, "choosing a perk should close the panel")
	game._reset_buffs()

func _test_freeze_and_speed(game: Node2D) -> void:
	game.wave_running = true
	game.freeze_cooldown = 0.0
	game.enemies.assign([_enemy("slime", 50.0, 100.0), _enemy("orc", 90.0, 200.0)])
	_check(game._activate_freeze(), "freeze should activate during a wave")
	_check(float(game.enemies[0].stun_timer) >= 2.5 and float(game.enemies[1].stun_timer) >= 2.5, "freeze should stun all enemies for 2.5 s")
	_check(is_equal_approx(game.freeze_cooldown, 45.0), "freeze cooldown should be 45 s")
	_check(not game._activate_freeze(), "freeze must not activate during cooldown")
	game._update_abilities(45.0)
	_check(is_equal_approx(game.freeze_cooldown, 0.0), "freeze cooldown should tick down to zero")
	game.wave_running = false
	_check(not game._activate_freeze(), "freeze must not activate outside a wave")
	game.speed = 1.0
	game._cycle_speed()
	_check(game.speed == 2.0, "speed should cycle to x2")
	game._cycle_speed()
	_check(game.speed == 3.0, "speed should cycle to x3")
	game._cycle_speed()
	_check(game.speed == 1.0, "speed should cycle back to x1")
	game.enemies.clear()

func _test_early_wave_call(game: Node2D) -> void:
	game.map_index = 0
	game._reset_level()
	game.wave = 1
	game.wave_running = true
	game.spawn_queue.clear()
	game.enemies.assign([_enemy("slime", 50.0, 100.0)])
	game.gold = 100
	game._start_wave()
	_check(game.wave == 2, "early call should start the next wave")
	_check(game.gold == 107, "early call should grant the gold bonus (6 + floor(1 * 1.5))")
	_check(not game.spawn_queue.is_empty(), "early wave should queue its enemies")
	var wave_before: int = game.wave
	game._start_wave()
	_check(game.wave == wave_before, "another wave must not start while enemies are still spawning")
	game.enemies.clear()
	game.spawn_queue.clear()
	game.wave_running = false

func _test_boss_escape_is_not_victory(game: Node2D) -> void:
	game.map_index = 0
	game.unlocked_maps = 1
	game._reset_level()
	game.wave = game._wave_limit()
	game.wave_running = true
	game.spawn_queue.clear()
	game.enemies.clear()
	game.boss_escaped = true
	game.lives = 10
	game._check_wave_end()
	_check(game.game_over, "the map should end after the final wave")
	_check(game.end_label.text != "ZWYCIĘSTWO!", "boss escape must not count as victory")
	_check(game.unlocked_maps == 1, "boss escape must not unlock the next map")

func _test_victory_unlocks_next_map(game: Node2D) -> void:
	game.map_index = 0
	game.unlocked_maps = 1
	game._reset_level()
	game.wave = game._wave_limit()
	game.wave_running = true
	game.spawn_queue.clear()
	game.enemies.clear()
	game.boss_escaped = false
	game.lives = 10
	game._check_wave_end()
	_check(game.end_label.text == "ZWYCIĘSTWO!", "clearing the final wave with the boss defeated should be victory")
	_check(game.unlocked_maps == 2, "victory should unlock the next map")
	game.unlocked_maps = 1
	game._load_progress()
	_check(game.unlocked_maps == 2, "unlocked maps should survive a save/load round trip")
	game._next_map()
	_check(game.map_index == 1, "unlocked map should be selectable")
