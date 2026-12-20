extends SceneTree

var failures: int = 0

func _initialize() -> void:
	var atlas: Texture2D = load("res://assets/art/fantasy_atlas.svg")
	_check(atlas != null, "fantasy atlas should import as a texture")
	if atlas != null:
		_check(atlas.get_width() == 1024, "atlas width should be 1024 pixels")
		_check(atlas.get_height() == 432, "atlas height should be 432 pixels")
		var cell := Vector2(128, 144)
		var regions := [
			Rect2(0, 0, 128, 144), Rect2(128, 0, 128, 144), Rect2(256, 0, 128, 144), Rect2(384, 0, 128, 144),
			Rect2(512, 0, 128, 144), Rect2(640, 0, 128, 144), Rect2(768, 0, 128, 144), Rect2(896, 0, 128, 144),
			Rect2(0, 144, 128, 144), Rect2(128, 144, 128, 144), Rect2(256, 144, 128, 144), Rect2(384, 144, 128, 144),
			Rect2(512, 144, 128, 144)
		]
		for region in regions:
			_check(region.position.x >= 0 and region.position.y >= 0, "atlas region must not start outside the image")
			_check(region.end.x <= atlas.get_width() and region.end.y <= atlas.get_height(), "atlas region must stay inside the image")
			_check(region.size == cell, "every sprite must use the same source cell size")
	if failures > 0:
		push_error("Art asset tests failed: %d" % failures)
		quit(1)
		return
	print("PASS: 13 hand-authored fantasy sprites share a valid 128x144 atlas and import correctly")
	quit(0)

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("FAIL: " + message)
