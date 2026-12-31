extends SceneTree

## Panel wieży i podgląd stawiania prototypu.
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var game: Node2D = packed.instantiate()
	game.save_path_override = "user://test_tower_panel.cfg"
	root.add_child(game)
	await process_frame

	# Podgląd: wybór karty pokazuje ducha i pasek potwierdzenia.
	game.selected_tower_id = "bolt"
	game.ghost_pos = Vector2(780, 330)
	game._refresh_ghost()
	_check(game.ghost.visible, "duch wieży powinien być widoczny")
	_check(game.confirm_bar.visible, "pasek POSTAW/ANULUJ powinien być widoczny")
	_check(game.ghost_valid, "miejsce w środku łąki powinno być dobre")
	_check(not game.confirm_button.disabled, "POSTAW powinno być aktywne")
	game.ghost_pos = Vector2(360, 405)
	game._refresh_ghost()
	_check(not game.ghost_valid, "miejsce na drodze powinno być złe")
	_check(game.confirm_button.disabled, "POSTAW powinno być zablokowane na drodze")
	_check(game.ghost_footprint.points.size() > 8, "duch pokazuje pierścień podstawy")
	_check(game.ghost_center.visible, "duch pokazuje znacznik środka zasięgu")
	game._cancel_placement()
	_check(not game.ghost.visible, "anulowanie ukrywa ducha")

	# Panel postawionej wieży: zasięg, ulepszenie i sprzedaż.
	game.place_tower("archer", Vector2(590, 405))
	game._inspect_at(Vector2(590, 365))
	_check(game.tower_panel.visible, "panel wieży powinien się pokazać")
	_check(not game.inspected_tower.is_empty(), "wieża powinna być zaznaczona")
	_check(game.inspected_range.visible, "dotknięta wieża pokazuje zasięg")
	_check(game.inspected_range.position == Vector2(590, 405),
		"zasięg wyśrodkowany na podstawie wieży")
	_check(game.inspected_footprint.points.size() > 8, "zaznaczona wieża pokazuje pierścień podstawy")
	_check(game.inspected_center.visible, "zaznaczona wieża pokazuje znacznik środka zasięgu")
	# Uziemienie v3 (feedback Wojtka po 0.3.3): BEZ cienia i BEZ kępy trawy
	# pod budynkami, cała podstawa widoczna, płytki sink per budynek.
	var tower_node: Node2D = game.inspected_tower.node
	var tower_sprite: Sprite2D = tower_node.get_meta("sprite")
	var sprite_bottom := tower_sprite.position.y + float(tower_node.get_meta("height")) * 0.5
	_check(sprite_bottom >= 4.0 and sprite_bottom <= 14.0,
		"podstawa wieży płytko osadzona na gruncie (sink 4-14 px)")
	_check(not tower_node.has_meta("plinth"), "brak dysku/plinthu pod wieżą")
	_check(not tower_node.has_meta("shadow"), "brak cienia pod wieżą")
	_check(not tower_node.has_meta("foreground"), "brak kępy trawy przy wieży")
	for building_id in ["archer", "cannon", "frost", "bolt", "castle"]:
		var sink_value: float = game._building_sink(building_id)
		_check(sink_value >= 4.0 and sink_value <= 14.0,
			"sink budynku %s w rozsądnym zakresie" % building_id)
	var radius_before: float = game.inspected_range_edge.points[0].length()
	_check(absf(radius_before - float(game.tower_stats(game.inspected_tower).range)) < 0.01,
		"promień okręgu równy zasięgowi wieży")
	# Ulepszenie odświeża promień zasięgu.
	game.gold = 500
	game._on_upgrade_pressed()
	var radius_after: float = game.inspected_range_edge.points[0].length()
	_check(game.inspected_range.visible, "zasięg nadal widoczny po ulepszeniu")
	_check(radius_after > radius_before, "ulepszenie powiększa pokazywany zasięg")
	# Dotknięcie pustego miejsca ukrywa zasięg.
	game._inspect_at(Vector2(200, 150))
	_check(not game.inspected_range.visible, "puste miejsce ukrywa zasięg")
	_check(not game.tower_panel.visible, "puste miejsce ukrywa panel")
	# Ponowne zaznaczenie i zamknięcie panelu ukrywa zasięg.
	game._inspect_at(Vector2(590, 365))
	_check(game.inspected_range.visible, "ponowne dotknięcie pokazuje zasięg")
	game._close_tower_panel()
	_check(not game.inspected_range.visible, "zamknięcie panelu ukrywa zasięg")
	# Sprzedaż ukrywa zasięg.
	game._inspect_at(Vector2(590, 365))
	var gold_before: int = game.gold
	game._on_sell_pressed()
	_check(game.towers.is_empty(), "sprzedaż usuwa wieżę")
	_check(game.gold > gold_before, "sprzedaż zwraca złoto")
	_check(not game.inspected_range.visible, "sprzedaż ukrywa zasięg")

	game.free()
	if failures > 0:
		push_error("Tower panel tests failed: %d" % failures)
		quit(1)
		return
	print("PASS: placement ghost/confirm, tower inspect/sell panel")
	quit(0)

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("FAIL: " + message)
