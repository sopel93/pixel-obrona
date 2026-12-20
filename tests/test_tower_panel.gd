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
	game.placed_towers.assign([_tower(Vector2(1240.0, 360.0))])

	_check(not game._upgrade_tower_at(-1), "negative tower index must not upgrade")
	_check(not game._upgrade_tower_at(99), "out-of-range tower index must not upgrade")
	_check(game._sell_tower_at(-1) == 0, "negative sale index must return zero")
	_check(game._sell_tower_at(99) == 0, "out-of-range sale index must return zero")
	game.gold = 0
	_check(not game._upgrade_tower_at(0), "upgrade without enough gold must fail")
	_check(int(game.placed_towers[0].level) == 1, "failed upgrade must preserve the tower level")
	game.gold = 200

	game._show_tower_action_panel(0)
	_check(game.tower_action_panel.visible, "selecting a placed tower should show the action panel")
	_check(game.selected_tower_index == 0, "panel should remember the selected tower index")
	_check(game.tower_info_label.text.contains("ŁUCZNIK"), "panel should display a localized tower name")
	_check(game.tower_action_panel.position.x >= 0.0, "panel should not overflow the left edge")
	_check(game.tower_action_panel.position.x + game.tower_action_panel.size.x <= 1280.0, "panel should stay inside the right edge")

	var old_gold: int = game.gold
	game.upgrade_button.pressed.emit()
	_check(int(game.placed_towers[0].level) == 2, "upgrade button should upgrade the selected tower")
	_check(game.gold < old_gold, "upgrade button should deduct the upgrade cost")
	_check(game.tower_action_panel.visible, "panel should remain open after an upgrade")
	_check(game.tower_info_label.text.contains("POZIOM 2/3"), "panel should refresh the displayed level")

	game.placed_towers[0].level = 3
	game._refresh_tower_action_panel()
	_check(game.upgrade_button.disabled, "upgrade button should be disabled at maximum level")

	game.sell_button.pressed.emit()
	_check(game.placed_towers.is_empty(), "sell button should remove the selected tower")
	_check(not game.tower_action_panel.visible, "selling a tower should close the action panel")

	game.free()
	if failures > 0:
		push_error("Tower panel tests failed: %d" % failures)
		quit(1)
		return
	print("PASS: tower panel visibility, localization, edge positioning, upgrade, max level and sale")
	quit(0)

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("FAIL: " + message)

func _tower(position: Vector2) -> Dictionary:
	return {
		"position": position,
		"color": Color("#d6b16b"),
		"id": "archer",
		"range": 145.0,
		"damage": 8.0,
		"cooldown": 0.65,
		"timer": 0.0,
		"level": 1,
		"invested": 45
	}
