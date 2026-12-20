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
	game.gold = 200
	game.placed_towers.assign([_tower("archer", Vector2(300, 300))])
	_test_upgrade_increases_power_and_spends_gold(game)
	_test_upgrade_limit_is_enforced(game)
	_test_insufficient_gold_does_not_upgrade(game)
	_test_invalid_indexes_are_safe(game)
	_test_sell_removes_tower_and_refunds_investment(game)
	game.queue_free()
	if failures > 0:
		push_error("Tower interaction tests failed: %d" % failures)
		quit(1)
		return
	print("PASS: tower upgrade, max level, insufficient gold, invalid indexes and sale")
	quit(0)

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("FAIL: " + message)

func _tower(kind: String, position: Vector2) -> Dictionary:
	return {
		"position": position,
		"color": Color("#d6b16b"),
		"id": kind,
		"range": 145.0,
		"damage": 8.0,
		"cooldown": 0.65,
		"timer": 0.0,
		"level": 1,
		"invested": 45
	}

func _test_upgrade_increases_power_and_spends_gold(game: Node2D) -> void:
	var old_damage: float = float(game.placed_towers[0]["damage"])
	var old_gold: int = game.gold
	var upgraded: bool = game._upgrade_tower_at(0)
	_check(upgraded, "tower below max level should upgrade")
	_check(int(game.placed_towers[0]["level"]) == 2, "upgrade should increase tower level")
	_check(float(game.placed_towers[0]["damage"]) > old_damage, "upgrade should increase damage")
	_check(game.gold < old_gold, "upgrade should deduct gold")
	_check(int(game.placed_towers[0]["invested"]) > 45, "upgrade cost should be included in invested value")

func _test_upgrade_limit_is_enforced(game: Node2D) -> void:
	game.placed_towers[0]["level"] = 3
	var old_gold: int = game.gold
	var upgraded: bool = game._upgrade_tower_at(0)
	_check(not upgraded, "level three tower must not upgrade further")
	_check(game.gold == old_gold, "failed upgrade must not spend gold")

func _test_insufficient_gold_does_not_upgrade(game: Node2D) -> void:
	game.placed_towers[0]["level"] = 1
	game.gold = 0
	var old_damage: float = float(game.placed_towers[0]["damage"])
	var upgraded: bool = game._upgrade_tower_at(0)
	_check(not upgraded, "upgrade without enough gold must fail")
	_check(float(game.placed_towers[0]["damage"]) == old_damage, "failed upgrade must preserve tower damage")
	game.gold = 200

func _test_invalid_indexes_are_safe(game: Node2D) -> void:
	_check(not game._upgrade_tower_at(-1), "negative upgrade index must fail")
	_check(not game._upgrade_tower_at(99), "out-of-range upgrade index must fail")
	_check(game._sell_tower_at(-1) == 0, "negative sale index must return zero")
	_check(game._sell_tower_at(99) == 0, "out-of-range sale index must return zero")

func _test_sell_removes_tower_and_refunds_investment(game: Node2D) -> void:
	game.placed_towers[0]["level"] = 2
	game.placed_towers[0]["invested"] = 80
	var old_gold: int = game.gold
	var refund: int = game._sell_tower_at(0)
	_check(refund == 56, "selling should refund 70 percent of total investment")
	_check(game.placed_towers.is_empty(), "sold tower must be removed")
	_check(game.gold == old_gold + refund, "sale refund should be credited to gold")
