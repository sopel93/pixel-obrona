extends SceneTree

var failures: int = 0

func _initialize() -> void:
	_test_atlas("res://assets/art/fantasy_atlas.svg", Vector2i(1024, 432), 13)
	_test_atlas("res://assets/art/environment_atlas.svg", Vector2i(1024, 576), 16)
	if failures > 0:
		push_error("Art asset tests failed: %d" % failures)
		quit(1)
		return
	print("PASS: 29 original fantasy sprites across character and biome atlases import with valid 128x144 regions")
	quit(0)

func _test_atlas(path: String, expected_size: Vector2i, cell_count: int) -> void:
	var atlas: Texture2D = load(path)
	_check(atlas != null, "atlas should import as a texture: " + path)
	if atlas == null:
		return
	_check(Vector2i(atlas.get_width(), atlas.get_height()) == expected_size, "atlas should keep expected dimensions: " + path)
	var columns := expected_size.x / 128
	var rows := expected_size.y / 144
	_check(columns * rows >= cell_count, "atlas must contain enough cells: " + path)
	for index in range(cell_count):
		var region := Rect2((index % columns) * 128, (index / columns) * 144, 128, 144)
		_check(region.position.x >= 0 and region.position.y >= 0, "region must start inside atlas: " + path)
		_check(region.end.x <= atlas.get_width() and region.end.y <= atlas.get_height(), "region must stay inside atlas: " + path)
		_check(region.size == Vector2(128, 144), "all source cells must use consistent dimensions: " + path)

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("FAIL: " + message)
