extends Node2D

# Pierwszy pionowy wycinek przebudowy: pozioma plansza i HUD nakładany na świat.
# Grafika jest na tym etapie blokoutem technicznym, nie finalnym zestawem assetów.

const TOWER_TYPES := [
	{"id": "archer", "label": "Łucznik", "cost": 60, "color": Color("#d6b16b")},
	{"id": "cannon", "label": "Armata", "cost": 90, "color": Color("#7d8992")},
	{"id": "frost", "label": "Mróz", "cost": 110, "color": Color("#78d9ee")},
	{"id": "bolt", "label": "Piorun", "cost": 130, "color": Color("#e7d66c")}
]

var selected_tower: Dictionary = {}
var placed_towers: Array[Dictionary] = []
var gold := 250
var lives := 20
var wave := 1
var enemy_x := 0.0
var enemy_direction := 1.0
var hud_layer: CanvasLayer
var status_label: Label
var selection_label: Label

func _ready() -> void:
	_build_hud()
	get_viewport().size_changed.connect(queue_redraw)
	enemy_x = get_viewport_rect().size.x * 0.12

func _process(delta: float) -> void:
	var size := get_viewport_rect().size
	enemy_x += 54.0 * delta
	if enemy_x > size.x * 0.92:
		enemy_x = size.x * 0.08
	queue_redraw()

func _draw() -> void:
	var size := get_viewport_rect().size
	# Pełnoekranowe tło mapy — bez wydzielonego panelu pod ikonami.
	draw_rect(Rect2(Vector2.ZERO, size), Color("#526c43"))
	_draw_terrain(size)
	_draw_route(size)
	_draw_goal(size)
	_draw_enemy(size)
	for tower in placed_towers:
		_draw_tower(tower.position, tower.color, false)
	if not selected_tower.is_empty():
		var p := get_global_mouse_position()
		draw_circle(p, 76.0, Color(0.3, 0.85, 0.55, 0.12))
		draw_arc(p, 76.0, 0.0, TAU, 64, Color(0.65, 1.0, 0.72, 0.75), 2.0)

func _draw_terrain(size: Vector2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 82731
	for i in range(90):
		var p := Vector2(rng.randf_range(0, size.x), rng.randf_range(0, size.y))
		var radius := rng.randf_range(3.0, 13.0)
		var tint := [Color("#617c4b"), Color("#49643d"), Color("#718751")][i % 3]
		draw_circle(p, radius, Color(tint, 0.34))

func _route_points(size: Vector2) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(-20, size.y * 0.57),
		Vector2(size.x * 0.18, size.y * 0.57),
		Vector2(size.x * 0.32, size.y * 0.42),
		Vector2(size.x * 0.49, size.y * 0.42),
		Vector2(size.x * 0.64, size.y * 0.59),
		Vector2(size.x * 0.82, size.y * 0.59),
		Vector2(size.x + 20, size.y * 0.43)
	])

func _draw_route(size: Vector2) -> void:
	var points := _route_points(size)
	draw_polyline(points, Color("#403d32"), 92.0, true)
	draw_polyline(points, Color("#b6a17a"), 78.0, true)
	draw_polyline(points, Color("#d0bd91"), 3.0, true)

func _draw_goal(size: Vector2) -> void:
	var p := Vector2(size.x * 0.91, size.y * 0.42)
	draw_circle(p, 48.0, Color("#344b36"))
	draw_circle(p, 36.0, Color("#a9b5a0"))
	draw_rect(Rect2(p + Vector2(-13, -22), Vector2(26, 44)), Color("#596e80"))
	draw_polygon(PackedVector2Array([p + Vector2(-22, -20), p + Vector2(0, -42), p + Vector2(22, -20)]), PackedColorArray([Color("#9a5142"), Color("#9a5142"), Color("#9a5142")]))

func _draw_enemy(size: Vector2) -> void:
	var y := size.y * (0.57 if enemy_x < size.x * 0.25 else (0.42 if enemy_x < size.x * 0.49 else (0.59 if enemy_x < size.x * 0.82 else 0.43)))
	draw_circle(Vector2(enemy_x, y + 9), 17, Color(0, 0, 0, 0.22))
	draw_circle(Vector2(enemy_x, y), 16, Color("#8b5545"))
	draw_circle(Vector2(enemy_x - 5, y - 5), 5, Color("#d8a18a"))
	draw_circle(Vector2(enemy_x + 5, y - 5), 5, Color("#d8a18a"))

func _draw_tower(p: Vector2, tint: Color, preview: bool) -> void:
	draw_circle(p + Vector2(0, 9), 24, Color(0, 0, 0, 0.25))
	draw_circle(p, 22, Color("#443b32"))
	draw_circle(p, 17, tint)
	draw_circle(p + Vector2(-5, -6), 5, Color(1, 1, 1, 0.42))
	if preview:
		draw_arc(p, 76, 0, TAU, 64, Color("#a8f0b0"), 2)

func _build_hud() -> void:
	hud_layer = CanvasLayer.new()
	add_child(hud_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	hud_layer.add_child(root)

	var top := HBoxContainer.new()
	top.position = Vector2(20, 16)
	top.add_theme_constant_override("separation", 12)
	root.add_child(top)
	status_label = Label.new()
	status_label.text = "♥ %d     ◈ %d zł     FALA %d" % [lives, gold, wave]
	status_label.add_theme_font_size_override("font_size", 23)
	status_label.add_theme_color_override("font_color", Color("#fff3d6"))
	status_label.add_theme_color_override("font_shadow_color", Color("#20251e"))
	status_label.add_theme_constant_override("shadow_offset_x", 2)
	status_label.add_theme_constant_override("shadow_offset_y", 2)
	top.add_child(status_label)

	var pause := Button.new()
	pause.text = "Ⅱ"
	pause.position = Vector2(root.get_viewport_rect().size.x - 76, 14)
	pause.size = Vector2(58, 48)
	pause.add_theme_font_size_override("font_size", 24)
	pause.pressed.connect(_on_pause)
	root.add_child(pause)

	var tower_row := HBoxContainer.new()
	tower_row.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	tower_row.anchor_top = 1.0
	tower_row.anchor_bottom = 1.0
	tower_row.offset_left = 18
	tower_row.offset_right = -18
	tower_row.offset_top = -76
	tower_row.offset_bottom = -12
	tower_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tower_row.add_theme_constant_override("separation", 12)
	root.add_child(tower_row)

	for tower_data in TOWER_TYPES:
		var button := Button.new()
		button.text = "%s\n%d zł" % [tower_data.label, tower_data.cost]
		button.custom_minimum_size = Vector2(132, 62)
		button.add_theme_font_size_override("font_size", 16)
		button.modulate = tower_data.color
		button.pressed.connect(_select_tower.bind(tower_data))
		tower_row.add_child(button)

	selection_label = Label.new()
	selection_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	selection_label.position = Vector2(22, -108)
	selection_label.add_theme_color_override("font_color", Color("#fff3d6"))
	selection_label.add_theme_font_size_override("font_size", 17)
	root.add_child(selection_label)

func _select_tower(data: Dictionary) -> void:
	selected_tower = data
	selection_label.text = "Wybrano: %s — dotknij wolnego miejsca na mapie" % data.label
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if selected_tower.is_empty():
		return
	var point := Vector2.ZERO
	var pressed := false
	if event is InputEventScreenTouch and event.pressed:
		point = event.position
		pressed = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		point = event.position
		pressed = true
	if not pressed:
		return
	var size := get_viewport_rect().size
	if point.y > size.y * 0.29 and point.y < size.y * 0.78 and point.x < size.x * 0.88:
		var cost: int = selected_tower.cost
		if gold >= cost:
			gold -= cost
			placed_towers.append({"position": point, "color": selected_tower.color})
			status_label.text = "♥ %d     ◈ %d zł     FALA %d" % [lives, gold, wave]
			selected_tower = {}
			selection_label.text = "Wieża postawiona"
			queue_redraw()

func _on_pause() -> void:
	get_tree().paused = not get_tree().paused
