extends SceneTree

## Malowane assety prototypu istnieją i mają sensowne rozmiary.
var failures := 0

func _initialize() -> void:
	var paths := [
		"res://assets/painted/map_laka.png",
		"res://assets/painted/map_las.png",
		"res://assets/painted/map_pustynia.png",
		"res://assets/painted/map_lodowa.png",
		"res://assets/painted/castle.png",
		"res://assets/painted/tower_archer.png",
		"res://assets/painted/tower_cannon.png",
		"res://assets/painted/tower_frost.png",
		"res://assets/painted/tower_bolt.png",
		"res://assets/painted/enemy_slime.png",
		"res://assets/painted/enemy_bat.png",
		"res://assets/painted/enemy_orc.png",
		"res://assets/painted/enemy_knight.png",
		"res://assets/painted/enemy_boss.png",
	]
	for path in paths:
		var texture: Texture2D = load(path)
		_check(texture != null, "brak assetu: " + path)
		if texture:
			_check(texture.get_width() >= 100 and texture.get_height() >= 100,
				"asset za mały: " + path)
	for map_path in paths.slice(0, 4):
		var map_texture: Texture2D = load(map_path)
		_check(map_texture.get_width() == 1600 and map_texture.get_height() == 720,
			"mapa ma mieć 1600x720: " + map_path)
	if failures > 0:
		push_error("Painted asset tests failed: %d" % failures)
		quit(1)
		return
	print("PASS: painted maps (Łąka, Las, Pustynia, Lodowa), castle, 4 towers and 5 enemies load")
	quit(0)

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("FAIL: " + message)
