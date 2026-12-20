extends SceneTree

var failures: int = 0

func _initialize() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var game: Node = packed.instantiate()
	root.add_child(game)

	game.gold = 200
	game.placed_towers = [_tower("archer", Vector2(300, 300))]
	_test_upgrade_increases_power_and_spends_gold(game)
	_test_upgrade_limit_is_enforced(game)
	_test_sell_removes_tower_and_refunds_investment(game)

	game.queue_free()
	if failures > 0:
		push_error("Tower interaction tests failed: %d" % failures)
		quit(1)
		return
	print("PASS: tower upgrade, limit and sale regression tests")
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

func _test_upgrade_increases_power_and_spends_gold(game: Node) -> void:
	var old_damage: float = game.placed_towers[0].damage
	var old_gold: int = game.gold
	var upgraded: bool = game._upgrade_tower_at(0)
	_check(upgraded, "tower below max level should upgrade")
	_check(game.placed_towers[0].level == 2, "upgrade should increase tower level")
	_check(game.placed_towers[0].damage > old_damage, "upgrade should increase damage")
	_check(game.gold < old_gold, "upgrade should deduct gold")
	_check(game.placed_towers[0].invested > 45, "upgrade cost should be included in invested value")

func _test_upgrade_limit_is_enforced(game: Node) -> void:
	game.placed_towers[0].level = 3
	var old_gold: int = game.gold
	var upgraded: bool = game._upgrade_tower_at(0)
	_check(not upgraded, "level three tower must not upgrade further")
	_check(game.gold == old_gold, "failed upgrade must not spend gold")

func _test_sell_removes_tower_and_refunds_investment(game: Node) -> void:
	game.placed_towers[0].level = 2
	game.placed_towers[0].invested = 80
	var old_gold: int = game.gold
	var refund: int = game._sell_tower_at(0)
	_check(refund == 56, "selling should refund 70 percent of total investment")
	_check(game.placed_towers.is_empty(), "sold tower must be removed")
	_check(game.gold == old_gold + refund, "sale refund should be credited to gold")
