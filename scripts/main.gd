extends Node2D

# Godot 4.x — poziomy, pełnoekranowy tower defense.
# Interfejs jest nakładką na świat; nie rezerwujemy osobnego paska na HUD.

const TOWER_TYPES := [
	{"id":"archer","label":"Łucznik","cost":45,"color":Color("#d6b16b"),"range":145.0,"damage":8.0,"cooldown":0.65},
	{"id":"cannon","label":"Armata","cost":85,"color":Color("#7d8992"),"range":125.0,"damage":24.0,"cooldown":1.45},
	{"id":"frost","label":"Mróz","cost":65,"color":Color("#78d9ee"),"range":132.0,"damage":4.0,"cooldown":0.9},
	{"id":"bolt","label":"Piorun","cost":105,"color":Color("#e7d66c"),"range":138.0,"damage":14.0,"cooldown":1.15}
]
const MAPS := [
	{"name":"Łąka","ground":Color("#526f43"),"path":Color("#b9a17a"),"points":[Vector2(-0.02,0.57),Vector2(0.18,0.57),Vector2(0.31,0.38),Vector2(0.48,0.38),Vector2(0.62,0.61),Vector2(0.82,0.61),Vector2(0.91,0.43)]},
	{"name":"Pustynia","ground":Color("#c5a568"),"path":Color("#80613d"),"points":[Vector2(-0.02,0.35),Vector2(0.18,0.35),Vector2(0.31,0.62),Vector2(0.49,0.62),Vector2(0.62,0.35),Vector2(0.82,0.35),Vector2(0.91,0.57)]},
	{"name":"Lodowa twierdza","ground":Color("#a9c5d5"),"path":Color("#667f9a"),"points":[Vector2(-0.02,0.64),Vector2(0.16,0.64),Vector2(0.29,0.36),Vector2(0.47,0.36),Vector2(0.61,0.62),Vector2(0.81,0.62),Vector2(0.91,0.36)]},
	{"name":"Ciemny Las","ground":Color("#344b36"),"path":Color("#756044"),"points":[Vector2(-0.02,0.43),Vector2(0.17,0.43),Vector2(0.29,0.65),Vector2(0.48,0.65),Vector2(0.62,0.36),Vector2(0.82,0.36),Vector2(0.91,0.58)]}
]

const FANTASY_ATLAS := preload("res://assets/art/fantasy_atlas.svg")
const ART_REGIONS := {
	"archer": Rect2(0, 0, 128, 144),
	"cannon": Rect2(128, 0, 128, 144),
	"frost": Rect2(256, 0, 128, 144),
	"bolt": Rect2(384, 0, 128, 144),
	"slime": Rect2(512, 0, 128, 144),
	"bat": Rect2(640, 0, 128, 144),
	"orc": Rect2(768, 0, 128, 144),
	"knight": Rect2(896, 0, 128, 144),
	"blob": Rect2(0, 144, 128, 144),
	"healer": Rect2(128, 144, 128, 144),
	"boss": Rect2(256, 144, 128, 144),
	"mini": Rect2(384, 144, 128, 144),
	"castle": Rect2(512, 144, 128, 144)
}

const ENVIRONMENT_ATLAS := preload("res://assets/art/environment_atlas.svg")
const ENVIRONMENT_REGIONS := [
	[Rect2(0,0,128,144),Rect2(128,0,128,144),Rect2(256,0,128,144),Rect2(384,0,128,144)],
	[Rect2(512,0,128,144),Rect2(640,0,128,144),Rect2(768,0,128,144),Rect2(896,0,128,144)],
	[Rect2(0,144,128,144),Rect2(128,144,128,144),Rect2(256,144,128,144),Rect2(384,144,128,144)],
	[Rect2(512,144,128,144),Rect2(640,144,128,144),Rect2(768,144,128,144),Rect2(896,144,128,144)]
]

var map_index := 0
var gold := 120
var lives := 20
var wave := 0
var selected_tower: Dictionary = {}
var placed_towers: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
var projectiles: Array[Dictionary] = []
var effects: Array[Dictionary] = []
var spawn_queue: Array[String] = []
var spawn_timer := 0.0
var wave_running := false
var paused := false
var game_over := false
var speed := 1.0
var hud: CanvasLayer
var status_label: Label
var hint_label: Label
var wave_button: Button
var pause_button: Button
var map_label: Label
var end_panel: PanelContainer
var end_label: Label
var end_button: Button
var tower_action_panel: PanelContainer
var tower_info_label: Label
var upgrade_button: Button
var sell_button: Button
var selected_tower_index: int = -1
var tower_buttons: Array[Button] = []
var _cached_path_size := Vector2.ZERO
var _cached_path_map := -1
var _cached_segments: Array[Dictionary] = []
var _cached_path_total := 0.0

func _ready() -> void:
	_build_hud()
	_update_status()
	get_viewport().size_changed.connect(_layout_hud)
	_layout_hud()
	queue_redraw()

func _process(delta: float) -> void:
	if paused or game_over:
		return
	var dt := minf(delta, 0.05) * speed
	_update_spawning(dt)
	_update_enemies(dt)
	_update_healer_support(dt)
	_update_towers(dt)
	_update_projectiles(dt)
	_process_enemy_deaths()
	_update_effects(dt)
	_check_wave_end()
	queue_redraw()

func _draw() -> void:
	var size := get_viewport_rect().size
	var map: Dictionary = MAPS[map_index]
	draw_rect(Rect2(Vector2.ZERO, size), map.ground)
	_draw_environment(size)
	var points := _world_path(size)
	draw_polyline(points, Color(0,0,0,0.22), 112.0, true)
	draw_polyline(points, map.path, 94.0, true)
	draw_polyline(points, Color(1,0.91,0.72,0.36), 3.0, true)
	_draw_goal(size)
	for tower in placed_towers:
		_draw_tower(tower.position, tower.color, tower.level, str(tower.get("id", "archer")))
	for enemy in enemies:
		_draw_enemy(enemy, size)
	for projectile in projectiles:
		draw_circle(projectile.position, projectile.radius, projectile.color)
	for effect in effects:
		var alpha: float = clampf(effect.life / effect.max_life, 0.0, 1.0)
		draw_arc(effect.position, effect.radius * (1.0 + (1.0-alpha)*0.4), 0, TAU, 28, Color(effect.color, alpha), 3.0)
	if not selected_tower.is_empty():
		var p := get_global_mouse_position()
		draw_circle(p, selected_tower.range, Color(0.5,0.9,0.65,0.07))
		draw_arc(p, selected_tower.range, 0, TAU, 64, Color(0.7,1.0,0.75,0.65), 2.0)


func _atlas_sprite_size(height: float) -> Vector2:
	# Wszystkie komórki atlasu mają 128×144 px; zachowujemy ich proporcje.
	var safe_height := maxf(height, 0.0)
	return Vector2(safe_height * (128.0 / 144.0), safe_height)

func _draw_environment(size: Vector2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 82731 + map_index * 913
	for i in range(110):
		var p := Vector2(rng.randf_range(0,size.x), rng.randf_range(0,size.y))
		var radius := rng.randf_range(4.0,16.0)
		var shade := Color(1,1,1,0.055) if i % 3 == 0 else Color(0,0,0,0.055)
		draw_circle(p, radius, shade)
	for i in range(22):
		var p := Vector2(rng.randf_range(20,size.x-20), rng.randf_range(90,size.y-105))
		draw_circle(p, rng.randf_range(5,12), Color(0.12,0.18,0.12,0.20))

	# Dekoracje atlasu są rozmieszczane deterministycznie i poza korytarzem trasy.
	var decoration_rng := RandomNumberGenerator.new()
	decoration_rng.seed = 82731 + map_index * 913
	var drawn := 0
	for attempt in range(64):
		if drawn >= 34:
			break
		var p := Vector2(decoration_rng.randf_range(38.0, size.x - 38.0), decoration_rng.randf_range(92.0, size.y - 112.0))
		if _is_near_path(p, size, 92.0):
			continue
		var region: Rect2 = ENVIRONMENT_REGIONS[map_index][decoration_rng.randi_range(0, 3)]
		var sprite_height := decoration_rng.randf_range(48.0, 88.0)
		var sprite_size := _atlas_sprite_size(sprite_height)
		draw_texture_rect_region(ENVIRONMENT_ATLAS, Rect2(p - sprite_size * 0.5, sprite_size), region)
		drawn += 1

func _world_path(size: Vector2) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point in MAPS[map_index].points:
		result.append(Vector2(point.x * size.x, point.y * size.y))
	return result

func _draw_goal(size: Vector2) -> void:
	var path_points := _world_path(size)
	var p: Vector2 = path_points[path_points.size() - 1]
	var sprite_size := _atlas_sprite_size(124.0)
	draw_texture_rect_region(FANTASY_ATLAS, Rect2(p - Vector2(sprite_size.x * 0.5, 74.0), sprite_size), ART_REGIONS["castle"])

func _draw_tower(p: Vector2, tint: Color, level: int, tower_id: String) -> void:
	draw_circle(p + Vector2(0, 25), 34, Color(0, 0, 0, 0.24))
	var source: Rect2 = ART_REGIONS.get(tower_id, ART_REGIONS["archer"])
	var sprite_size := _atlas_sprite_size(96.0)
	draw_texture_rect_region(FANTASY_ATLAS, Rect2(p - Vector2(sprite_size.x * 0.5, 48.0), sprite_size), source)
	for i in range(level):
		draw_circle(p + Vector2(-9 + i * 9, 43), 3.0, Color("#ffe08a"))

func _draw_enemy(enemy: Dictionary, size: Vector2) -> void:
	var path_point: Vector2 = _path_position(enemy.distance, size)
	var kind: String = str(enemy.get("kind", "slime"))
	var radius: float = float(enemy.get("radius", 17.0))
	var bob := sin(float(Time.get_ticks_msec()) * 0.006 + float(enemy.get("distance", 0.0)) * 0.025) * 1.8
	var p := path_point + Vector2(0, bob)
	var sprite_height := radius * (3.15 if kind == "boss" else 2.85)
	var sprite_size := _atlas_sprite_size(sprite_height)
	draw_circle(path_point + Vector2(0, radius * 0.9), radius * 1.2, Color(0, 0, 0, 0.24))
	var source: Rect2 = ART_REGIONS.get(kind, ART_REGIONS["slime"])
	draw_texture_rect_region(FANTASY_ATLAS, Rect2(p - sprite_size * 0.5, sprite_size), source)
	if kind == "healer":
		draw_arc(p, radius + 9.0, 0.0, TAU, 28, Color("#f5d58a", 0.72), 2.5)
	var bar_width := radius * 2.2
	var bar := Rect2(p + Vector2(-bar_width * 0.5, -radius * 1.65), Vector2(bar_width, 5))
	draw_rect(bar, Color("#202020"))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(float(enemy.hp) / maxf(float(enemy.max_hp), 1.0), 0.0, 1.0), bar.size.y)), Color("#d65c4e"))

func _path_lengths(size: Vector2) -> Array[Dictionary]:
	if _cached_path_map == map_index and _cached_path_size == size and not _cached_segments.is_empty():
		return _cached_segments
	var points := _world_path(size)
	var segments: Array[Dictionary] = []
	var total := 0.0
	for i in range(1,points.size()):
		var a: Vector2 = points[i-1]
		var b: Vector2 = points[i]
		var segment_length := a.distance_to(b)
		if segment_length > 0.001:
			segments.append({"a":a,"b":b,"start":total,"length":segment_length})
			total += segment_length
	_cached_path_size = size
	_cached_path_map = map_index
	_cached_segments = segments
	_cached_path_total = total
	return _cached_segments

func _path_position(distance: float, size: Vector2) -> Vector2:
	var segments := _path_lengths(size)
	for segment in segments:
		if distance <= segment.start + segment.length:
			var t := clampf((distance-segment.start)/segment.length,0.0,1.0)
			return segment.a.lerp(segment.b,t)
	return _world_path(size)[-1]

func _path_total(size: Vector2) -> float:
	_path_lengths(size)
	return _cached_path_total

func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	hud.add_child(root)

	var top_panel := PanelContainer.new()
	top_panel.position = Vector2(18,14)
	top_panel.add_theme_stylebox_override("panel",_glass_style())
	root.add_child(top_panel)
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation",18)
	top_panel.add_child(top_row)
	status_label = Label.new()
	status_label.add_theme_font_size_override("font_size",22)
	status_label.add_theme_color_override("font_color",Color("#fff3d6"))
	top_row.add_child(status_label)

	pause_button = _make_float_button("Ⅱ",Vector2(54,48))
	pause_button.pressed.connect(_toggle_pause)
	root.add_child(pause_button)
	var map_button := _make_float_button("MAPA",Vector2(90,44))
	map_button.pressed.connect(_next_map)
	root.add_child(map_button)
	map_label = Label.new()
	map_label.add_theme_font_size_override("font_size",15)
	map_label.add_theme_color_override("font_color",Color("#fff3d6"))
	root.add_child(map_label)

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation",10)
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(bottom)
	for tower_data in TOWER_TYPES:
		var button := _make_float_button("%s\n%d" % [tower_data.label,tower_data.cost],Vector2(118,62))
		button.pressed.connect(_select_tower.bind(tower_data))
		bottom.add_child(button)
		tower_buttons.append(button)
	wave_button = _make_float_button("START FALI",Vector2(124,62))
	wave_button.pressed.connect(_start_wave)
	bottom.add_child(wave_button)

	hint_label = Label.new()
	hint_label.add_theme_font_size_override("font_size",16)
	hint_label.add_theme_color_override("font_color",Color("#fff3d6"))
	hint_label.add_theme_color_override("font_shadow_color",Color("#1c241b"))
	hint_label.add_theme_constant_override("shadow_offset_x",2)
	hint_label.add_theme_constant_override("shadow_offset_y",2)
	root.add_child(hint_label)

	end_panel = PanelContainer.new()
	end_panel.visible = false
	end_panel.custom_minimum_size = Vector2(360,190)
	end_panel.add_theme_stylebox_override("panel",_glass_style())
	end_panel.set_anchors_preset(Control.PRESET_CENTER)
	end_panel.position = Vector2(-180,-95)
	root.add_child(end_panel)
	var end_content := VBoxContainer.new()
	end_content.add_theme_constant_override("separation",14)
	end_panel.add_child(end_content)
	end_label = Label.new()
	end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_label.add_theme_font_size_override("font_size",24)
	end_label.add_theme_color_override("font_color",Color("#fff0c8"))
	end_content.add_child(end_label)
	end_button = _make_float_button("ZAGRAJ PONOWNIE",Vector2(230,56))
	end_button.pressed.connect(_on_end_button)
	end_content.add_child(end_button)

	tower_action_panel = PanelContainer.new()
	tower_action_panel.visible = false
	tower_action_panel.custom_minimum_size = Vector2(264, 184)
	tower_action_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	tower_action_panel.add_theme_stylebox_override("panel", _glass_style())
	root.add_child(tower_action_panel)
	var tower_actions := VBoxContainer.new()
	tower_actions.add_theme_constant_override("separation", 7)
	tower_action_panel.add_child(tower_actions)
	tower_info_label = Label.new()
	tower_info_label.add_theme_font_size_override("font_size", 14)
	tower_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tower_info_label.add_theme_color_override("font_color", Color("#fff3d6"))
	tower_actions.add_child(tower_info_label)
	upgrade_button = _make_float_button("ULEPSZ", Vector2(232, 44))
	upgrade_button.pressed.connect(_on_upgrade_selected_tower)
	tower_actions.add_child(upgrade_button)
	sell_button = _make_float_button("SPRZEDAJ", Vector2(232, 44))
	sell_button.pressed.connect(_on_sell_selected_tower)
	tower_actions.add_child(sell_button)

func _glass_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08,0.12,0.09,0.66)
	style.border_color = Color(0.85,0.78,0.57,0.45)
	style.set_border_width_all(1)
	style.set_corner_radius_all(14)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style

func _make_float_button(caption: String, button_size: Vector2) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = button_size
	button.add_theme_font_size_override("font_size",15)
	button.add_theme_color_override("font_color",Color("#fff3d6"))
	button.add_theme_stylebox_override("normal",_glass_style())
	var pressed_style := _glass_style()
	pressed_style.bg_color = Color(0.22,0.30,0.19,0.88)
	pressed_style.border_color = Color("#e8cb83")
	button.add_theme_stylebox_override("pressed",pressed_style)
	button.add_theme_stylebox_override("hover",pressed_style)
	return button

func _layout_hud() -> void:
	if hud == null:
		return
	var root: Control = hud.get_child(0)
	var size := get_viewport_rect().size
	var top_panel: PanelContainer = root.get_child(0)
	top_panel.position = Vector2(16,12)
	pause_button.position = Vector2(size.x-70,12)
	var map_button: Button = root.get_child(2)
	map_button.position = Vector2(size.x-174,14)
	map_label.position = Vector2(size.x-290,25)
	var bottom: HBoxContainer = root.get_child(4)
	bottom.position = Vector2(0,size.y-78)
	bottom.size = Vector2(size.x,66)
	hint_label.position = Vector2(20,size.y-112)
	if end_panel:
		end_panel.position = (size - end_panel.size) * 0.5
	if tower_action_panel and tower_action_panel.visible:
		_position_tower_action_panel()

func _update_status() -> void:
	if status_label:
		status_label.text = "♥ %d     ◈ %d zł     FALA %d/%d" % [lives,gold,wave,_wave_limit()]
	if map_label:
		map_label.text = MAPS[map_index].name
	if wave_button:
		wave_button.text = "FALA %d" % (wave+1) if not wave_running else "W TRAKCIE"

func _select_tower(data: Dictionary) -> void:
	if game_over or paused:
		return
	selected_tower = data
	_hide_tower_action_panel()
	hint_label.text = "Wybrano %s — dotknij wolnego miejsca poza drogą" % data.label
	for i in range(tower_buttons.size()):
		tower_buttons[i].modulate = Color("#f1d48b") if TOWER_TYPES[i].id == data.id else Color.WHITE
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if paused or game_over:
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
	if point.y < 76 or point.y > size.y-120:
		return
	for i in range(placed_towers.size()-1, -1, -1):
		if point.distance_to(placed_towers[i].position) < 48.0:
			if selected_tower.is_empty():
				_show_tower_action_panel(i)
			else:
				hint_label.text = "Najpierw zakończ wybór wieży do budowy."
			return
	if selected_tower.is_empty():
		_hide_tower_action_panel()
		return
	if _is_near_path(point,size,62.0):
		hint_label.text = "Nie można budować na drodze."
		return
	if gold < selected_tower.cost:
		hint_label.text = "Za mało złota."
		return
	gold -= selected_tower.cost
	placed_towers.append({"position":point,"color":selected_tower.color,"id":selected_tower.id,"range":selected_tower.range,"damage":selected_tower.damage,"cooldown":selected_tower.cooldown,"timer":0.2,"level":1,"invested":selected_tower.cost})
	hint_label.text = "%s postawiony." % selected_tower.label
	selected_tower = {}
	_hide_tower_action_panel()
	for button in tower_buttons:
		button.modulate = Color.WHITE
	_update_status()
	queue_redraw()

func _show_tower_action_panel(index: int) -> void:
	if index < 0 or index >= placed_towers.size():
		return
	selected_tower_index = index
	tower_action_panel.visible = true
	_refresh_tower_action_panel()
	_position_tower_action_panel()
	queue_redraw()

func _hide_tower_action_panel() -> void:
	selected_tower_index = -1
	if tower_action_panel:
		tower_action_panel.visible = false
	queue_redraw()

func _position_tower_action_panel() -> void:
	if selected_tower_index < 0 or selected_tower_index >= placed_towers.size():
		tower_action_panel.visible = false
		return
	var size := get_viewport_rect().size
	tower_action_panel.reset_size()
	var panel_size := tower_action_panel.get_combined_minimum_size()
	var tower_pos: Vector2 = placed_towers[selected_tower_index].position
	var max_x := maxf(12.0, size.x - panel_size.x - 12.0)
	var x := clampf(tower_pos.x - panel_size.x * 0.5, 12.0, max_x)
	var y := tower_pos.y - panel_size.y - 34.0
	if y < 88.0:
		y = tower_pos.y + 38.0
	var max_y := maxf(84.0, size.y - panel_size.y - 88.0)
	y = clampf(y, 84.0, max_y)
	tower_action_panel.position = Vector2(x, y)

func _refresh_tower_action_panel() -> void:
	if selected_tower_index < 0 or selected_tower_index >= placed_towers.size():
		_hide_tower_action_panel()
		return
	var tower: Dictionary = placed_towers[selected_tower_index]
	var level := int(tower.get("level", 1))
	var upgrade_cost := 35 if level == 1 else 55
	var tower_names := {"archer":"ŁUCZNIK", "cannon":"ARMATA", "frost":"MRÓZ", "bolt":"PIORUN"}
	var title: String = tower_names.get(str(tower.get("id", "")), "WIEŻA")
	tower_info_label.text = "%s  •  POZIOM %d/3\nObrażenia: %.1f   |   Zasięg: %.0f\nKoszt ulepszenia: %d zł" % [title, level, float(tower.get("damage", 0.0)), float(tower.get("range", 0.0)), upgrade_cost]
	upgrade_button.disabled = level >= 3 or gold < upgrade_cost
	upgrade_button.text = "MAKSYMALNY POZIOM" if level >= 3 else "ULEPSZ • %d zł" % upgrade_cost
	var invested := int(tower.get("invested", 0))
	sell_button.text = "SPRZEDAJ • %d zł" % roundi(invested * 0.70)

func _on_upgrade_selected_tower() -> void:
	if _upgrade_tower_at(selected_tower_index):
		_refresh_tower_action_panel()
		_position_tower_action_panel()
		hint_label.text = "Wieża ulepszona."
	else:
		_refresh_tower_action_panel()

func _on_sell_selected_tower() -> void:
	var refund := _sell_tower_at(selected_tower_index)
	_hide_tower_action_panel()
	hint_label.text = "Sprzedano wieżę. Zwrot: %d zł." % refund
func _upgrade_tower_at(index: int) -> bool:
	if index < 0 or index >= placed_towers.size():
		return false
	var tower: Dictionary = placed_towers[index]
	var level: int = int(tower.get("level", 1))
	if level >= 3:
		return false
	var upgrade_cost: int = 35 if level == 1 else 55
	if gold < upgrade_cost:
		return false
	gold -= upgrade_cost
	tower["level"] = level + 1
	tower["damage"] = float(tower.get("damage", 0.0)) * 1.35
	tower["range"] = float(tower.get("range", 0.0)) + 12.0
	tower["cooldown"] = float(tower.get("cooldown", 1.0)) * 0.92
	tower["invested"] = int(tower.get("invested", 0)) + upgrade_cost
	placed_towers[index] = tower
	_update_status()
	if selected_tower_index == index and tower_action_panel and tower_action_panel.visible:
		_refresh_tower_action_panel()
	queue_redraw()
	return true

func _sell_tower_at(index: int) -> int:
	if index < 0 or index >= placed_towers.size():
		return 0
	var tower: Dictionary = placed_towers[index]
	var invested: int = int(tower.get("invested", 0))
	var refund: int = roundi(invested * 0.70)
	placed_towers.remove_at(index)
	if selected_tower_index == index:
		_hide_tower_action_panel()
	elif selected_tower_index > index:
		selected_tower_index -= 1
	gold += refund
	_update_status()
	queue_redraw()
	return refund

func _is_near_path(point: Vector2, size: Vector2, margin: float) -> bool:
	var points := _world_path(size)
	for i in range(1,points.size()):
		var a: Vector2 = points[i-1]
		var b: Vector2 = points[i]
		var nearest := Geometry2D.get_closest_point_to_segment(point,a,b)
		if point.distance_to(nearest) < margin:
			return true
	return false

func _start_wave() -> void:
	if wave_running or game_over or paused or wave >= _wave_limit():
		return
	wave += 1
	spawn_queue.clear()
	var count := 5 + wave * 2 + map_index
	for i in range(count):
		var kind := "slime"
		if wave >= 4 and i % 7 == 6:
			kind = "healer"
		elif wave >= 3 and i % 6 == 4:
			kind = "blob"
		elif wave > 1 and i % 3 == 1:
			kind = "bat"
		elif wave > 2 and i % 4 == 3:
			kind = "orc"
		elif wave > 3 and i % 5 == 4:
			kind = "knight"
		spawn_queue.append(kind)
	if wave == _wave_limit():
		spawn_queue.append("boss")
	spawn_timer = 0.0
	wave_running = true
	hint_label.text = "Nadciąga fala %d!" % wave
	_update_status()

func _update_spawning(delta: float) -> void:
	if not wave_running or spawn_queue.is_empty():
		return
	spawn_timer -= delta
	if spawn_timer > 0:
		return
	var kind: String = spawn_queue.pop_front()
	var hp := 26.0 + wave*9.0
	var move_speed := 48.0
	var reward := 5
	var color := Color("#83b75a")
	var radius := 17.0
	match kind:
		"bat":
			hp = 18.0 + wave*6.0
			move_speed = 70.0
			reward = 6
			color = Color("#8772ad")
			radius = 14.0
		"orc":
			hp = 75.0 + wave*18.0
			move_speed = 31.0
			reward = 12
			color = Color("#658e4b")
			radius = 21.0
		"knight":
			hp = 105.0 + wave*22.0
			move_speed = 35.0
			reward = 15
			color = Color("#77818d")
			radius = 22.0
		"blob":
			hp = 92.0 + wave*13.0
			move_speed = 42.0
			reward = 10
			color = Color("#659e55")
			radius = 24.0
		"healer":
			hp = 58.0 + wave*10.0
			move_speed = 34.0
			reward = 9
			color = Color("#d6b66e")
			radius = 18.0
		"boss":
			hp = 520.0 + wave*65.0
			move_speed = 22.0
			reward = 60
			color = Color("#9b514b")
			radius = 31.0
	enemies.append({"kind":kind,"hp":hp,"max_hp":hp,"distance":0.0,"speed":move_speed,"slow_timer":0.0,"reward":reward,"color":color,"radius":radius})
	spawn_timer = 0.78 if kind != "orc" else 1.05

func _update_enemies(delta: float) -> void:
	var size := get_viewport_rect().size
	var total := _path_total(size)
	for i in range(enemies.size()-1,-1,-1):
		var enemy: Dictionary = enemies[i]
		enemy.slow_timer = maxf(enemy.get("slow_timer",0.0)-delta,0.0)
		var speed_factor := 0.48 if enemy.slow_timer > 0.0 else 1.0
		enemy.distance += enemy.speed * speed_factor * delta
		if enemy.distance >= total:
			enemies.remove_at(i)
			lives -= 1 if enemy.kind != "boss" else 3
			hint_label.text = "Przeciwnik przedarł się przez obronę!"
			if lives <= 0:
				lives = 0
				game_over = true
				_show_end(false)
			_update_status()
		else:
			enemies[i] = enemy

func _update_towers(delta: float) -> void:
	var size := get_viewport_rect().size
	for i in range(placed_towers.size()):
		var tower: Dictionary = placed_towers[i]
		tower.timer -= delta
		if tower.timer <= 0:
			var target_index := -1
			var furthest := -1.0
			for j in range(enemies.size()):
				var enemy: Dictionary = enemies[j]
				var p := _path_position(enemy.distance,size)
				if p.distance_to(tower.position) <= tower.range and enemy.distance > furthest:
					furthest = enemy.distance
					target_index = j
			if target_index >= 0:
				var target: Dictionary = enemies[target_index]
				projectiles.append({"position":tower.position,"target":target,"speed":390.0,"damage":tower.damage,"color":tower.color,"radius":5.0,"tower_id":tower.id})
				tower.timer = tower.cooldown
		placed_towers[i] = tower

func _update_projectiles(delta: float) -> void:
	for i in range(projectiles.size()-1,-1,-1):
		var shot: Dictionary = projectiles[i]
		var target: Dictionary = shot.target
		if not enemies.has(target):
			projectiles.remove_at(i)
			continue
		var target_pos := _path_position(target.distance,get_viewport_rect().size)
		var direction: Vector2 = target_pos - shot.position
		var step: float = float(shot.speed) * delta
		if direction.length() <= step:
			target.hp -= shot.damage
			if shot.tower_id == "frost":
				target.slow_timer = 1.8
			elif shot.tower_id == "cannon":
				for nearby in enemies:
					if nearby != target and _path_position(nearby.distance,get_viewport_rect().size).distance_to(target_pos) <= 58.0:
						nearby.hp -= shot.damage * 0.55
			elif shot.tower_id == "bolt":
				var chained := false
				for nearby in enemies:
					if nearby != target and _path_position(nearby.distance,get_viewport_rect().size).distance_to(target_pos) <= 82.0:
						nearby.hp -= shot.damage * 0.65
						chained = true
						break
			effects.append({"position":target_pos,"life":0.22,"max_life":0.22,"radius":13.0,"color":shot.color})
			projectiles.remove_at(i)
			_process_enemy_deaths()
		else:
			shot.position += direction.normalized() * step
			projectiles[i] = shot

func _process_enemy_deaths() -> void:
	# Obsługujemy zgony w jednym miejscu, aby nagroda nie była przyznawana
	# wielokrotnie, a blob zawsze rozpadał się dokładnie na dwie mini jednostki.
	for i in range(enemies.size() - 1, -1, -1):
		var enemy: Dictionary = enemies[i]
		if float(enemy.get("hp", 0.0)) > 0.0:
			continue
		gold += int(enemy.get("reward", 0))
		if enemy.get("kind", "") == "blob":
			var child_distance: float = float(enemy.get("distance", 0.0))
			for child_index in range(2):
				enemies.append({
					"kind":"mini",
					"hp":24.0 + wave * 2.0,
					"max_hp":24.0 + wave * 2.0,
					"distance":child_distance,
					"speed":76.0,
					"slow_timer":0.0,
					"reward":2,
					"color":Color("#91c86c"),
					"radius":11.0
				})
		enemies.remove_at(i)
	_update_status()

func _update_healer_support(delta: float) -> void:
	const SUPPORT_RADIUS := 132.0
	const HEAL_PER_SECOND := 10.0
	if delta <= 0.0:
		return
	for healer_index in range(enemies.size()):
		var healer: Dictionary = enemies[healer_index]
		if healer.get("kind", "") != "healer" or float(healer.get("hp", 0.0)) <= 0.0:
			continue
		var healer_distance: float = float(healer.get("distance", 0.0))
		for ally_index in range(enemies.size()):
			if ally_index == healer_index:
				continue
			var ally: Dictionary = enemies[ally_index]
			if float(ally.get("hp", 0.0)) <= 0.0:
				continue
			if absf(float(ally.get("distance", 0.0)) - healer_distance) > SUPPORT_RADIUS:
				continue
			var maximum: float = float(ally.get("max_hp", ally.get("hp", 0.0)))
			ally["hp"] = minf(maximum, float(ally.get("hp", 0.0)) + HEAL_PER_SECOND * delta)
			enemies[ally_index] = ally

func _update_effects(delta: float) -> void:
	for i in range(effects.size()-1,-1,-1):
		effects[i].life -= delta
		if effects[i].life <= 0:
			effects.remove_at(i)

func _check_wave_end() -> void:
	if wave_running and spawn_queue.is_empty() and enemies.is_empty():
		wave_running = false
		var bonus := 12 + wave*2
		gold += bonus
		hint_label.text = "Fala odparta! Bonus: %d zł" % bonus
		_update_status()
		if wave >= _wave_limit():
			game_over = true
			_show_end(true)

func _wave_limit() -> int:
	return 8 + map_index * 2

func _show_end(victory: bool) -> void:
	end_label.text = "ZWYCIĘSTWO!" if victory else "KONIEC GRY"
	end_button.text = "NASTĘPNA MAPA" if victory and map_index < MAPS.size()-1 else "ZAGRAJ PONOWNIE"
	end_panel.visible = true
	end_panel.size = Vector2(360,190)
	end_panel.position = (get_viewport_rect().size-end_panel.size)*0.5
	hint_label.text = "Udało się obronić krainę!" if victory else "Twoja baza została zdobyta."

func _on_end_button() -> void:
	end_panel.visible = false
	if end_label.text == "ZWYCIĘSTWO!" and map_index < MAPS.size()-1:
		map_index += 1
	_reset_level()

func _toggle_pause() -> void:
	paused = not paused
	pause_button.text = "▶" if paused else "Ⅱ"
	hint_label.text = "Gra wstrzymana." if paused else "Obrona trwa."
	get_tree().paused = false

func _next_map() -> void:
	map_index = (map_index + 1) % MAPS.size()
	_reset_level()

func _reset_level() -> void:
	gold = 120 + map_index*50
	lives = 20
	wave = 0
	placed_towers.clear()
	_hide_tower_action_panel()
	enemies.clear()
	projectiles.clear()
	effects.clear()
	spawn_queue.clear()
	wave_running = false
	game_over = false
	end_panel.visible = false
	selected_tower = {}
	_update_status()
	hint_label.text = "Mapa: %s. Wybierz wieżę i rozpocznij falę." % MAPS[map_index].name
	queue_redraw()
