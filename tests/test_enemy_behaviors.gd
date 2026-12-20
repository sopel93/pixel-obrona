extends SceneTree

var failures: int = 0

func _initialize() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var game: Node = packed.instantiate()
	root.add_child(game)

	_test_blob_splits_into_two_minis(game)
	_test_mini_does_not_split_again(game)
	_test_healer_restores_nearby_enemy_health(game)
	_test_healer_does_not_heal_out_of_range_or_over_max(game)

	game.queue_free()
	if failures > 0:
		push_error("Enemy behavior tests failed: %d" % failures)
		quit(1)
		return
	print("PASS: blob split and healer support regression tests")
	quit(0)

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("FAIL: " + message)

func _test_blob_splits_into_two_minis(game: Node) -> void:
	game.enemies.assign([_enemy("blob", 0.0, 0.0, 0.0)])
	game._process_enemy_deaths()
	_check(game.enemies.size() == 2, "a defeated blob must create exactly two mini blobs")
	if game.enemies.size() == 2:
		_check(game.enemies[0].kind == "mini" and game.enemies[1].kind == "mini", "blob children must be mini enemies")
		_check(game.enemies[0].hp < 90.0 and game.enemies[0].speed > 45.0, "mini blobs must be weaker and faster than blobs")

func _test_mini_does_not_split_again(game: Node) -> void:
	game.enemies.assign([_enemy("mini", 0.0, 0.0, 0.0)])
	game._process_enemy_deaths()
	_check(game.enemies.is_empty(), "a defeated mini blob must be removed without splitting")

func _test_healer_restores_nearby_enemy_health(game: Node) -> void:
	var ally := _enemy("orc", 0.0, 35.0, 0.0)
	ally.hp = 20.0
	game.enemies.assign([_enemy("healer", 58.0, 0.0, 0.0), ally])
	game._update_healer_support(1.0)
	_check(game.enemies[1].hp > 20.0, "healer must restore health to a nearby living ally")

func _test_healer_does_not_heal_out_of_range_or_over_max(game: Node) -> void:
	var far_ally := _enemy("orc", 0.0, 500.0, 0.0)
	far_ally.hp = 20.0
	var full_ally := _enemy("knight", 105.0, 25.0, 0.0)
	game.enemies.assign([_enemy("healer", 58.0, 0.0, 0.0), far_ally, full_ally])
	game._update_healer_support(10.0)
	_check(is_equal_approx(game.enemies[1].hp, 20.0), "healer must not heal targets outside its support radius")
	_check(game.enemies[2].hp <= game.enemies[2].max_hp, "healing must never exceed maximum health")

func _enemy(kind: String, hp: float, distance: float, unused: float) -> Dictionary:
	var defaults := {
		"blob": {"hp": 90.0, "speed": 45.0, "reward": 10, "color": Color("#659e55"), "radius": 24.0},
		"mini": {"hp": 24.0, "speed": 76.0, "reward": 2, "color": Color("#91c86c"), "radius": 11.0},
		"healer": {"hp": 58.0, "speed": 34.0, "reward": 9, "color": Color("#d6b66e"), "radius": 18.0},
		"orc": {"hp": 75.0, "speed": 31.0, "reward": 12, "color": Color("#658e4b"), "radius": 21.0},
		"knight": {"hp": 105.0, "speed": 35.0, "reward": 15, "color": Color("#77818d"), "radius": 22.0}
	}
	var data: Dictionary = defaults[kind].duplicate(true)
	var maximum: float = data.hp
	data["kind"] = kind
	data["hp"] = hp
	data["max_hp"] = maximum
	data["distance"] = distance
	data["speed"] = data.speed
	data["slow_timer"] = 0.0
	return data
