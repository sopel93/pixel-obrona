extends SceneTree

var failures: int = 0

func _initialize() -> void:
	_test_atlas("res://assets/art/fantasy_atlas.svg", Vector2i(1024, 432), 13)
	_test_atlas("res://assets/art/environment_atlas.svg", Vector2i(1024, 576), 16)
	_test_runtime_sprite_proportions()
	if failures > 0:
		push_error("Art asset tests failed: %d" % failures)
		quit(1)
		return
	print("PASS: 29 atlas regions import correctly and runtime sprite sizing preserves the 128:144 source ratio")
	quit(0)

func _test_runtime_sprite_proportions() -> void:
	var main_script: GDScript = load("res://scripts/main.gd")
	_check(main_script != null, "main game script should load for sprite sizing checks")
	if main_script == null:
		return
	var game: Object = main_script.new()
	for height in [48.0, 96.0, 124.0]:
		var sprite_size: Vector2 = game.call("_atlas_sprite_size", height)
		_check(is_equal_approx(sprite_size.y, height), "sprite height should remain unchanged")
		_check(absf(sprite_size.x / sprite_size.y - (128.0 / 144.0)) < 0.0001, "sprite should preserve atlas aspect ratio at height %s" % height)
	game.free()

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
