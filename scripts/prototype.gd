extends Node2D

## Pixel Obrona — „malowane fantasy” (styl A): menu główne, wybór mapy
## (Łąka / Las) i rozgrywka. Dane map i balansu: scripts/data.gd.
## Scena zbudowana z węzłów: Sprite2D, CPUParticles2D, Line2D i tweenów,
## zamiast statycznego rysowania w _draw(). Dane balansu: scripts/data.gd.

const Data := preload("res://scripts/data.gd")
const SaveGameScript := preload("res://scripts/save_game.gd")
const SoundScript := preload("res://scripts/sound.gd")
const CASTLE_TEXTURE := preload("res://assets/painted/castle.png")
# Sink każdego budynku z osobna (px poniżej punktu styku z gruntem):
# podstawa sprite'a ma dotykać ziemi i być w całości widoczna — bez cienia
# i bez kępy trawy (feedback Wojtka po 0.3.2/0.3.3). Dobrane z powiększeń.
const BUILDING_SINKS := {
	"archer": 8.0, "cannon": 6.0, "frost": 8.0, "bolt": 8.0, "castle": 12.0,
}

# Mapy 1600x720 (20:9, pełny ekran telefonu). Trasa, zamek, przeszkody
# i fale każdej mapy są w Data.MAPS — tu tylko bieżący wybór.
const VIEW_SIZE := Vector2(1600, 720)

var current_map_id := "laka"
var selected_map_id := "laka"
var in_menu := true
var start_speed := 1.0
var path_points: Array = []

var gold: int = Data.START_GOLD
var lives: int = Data.START_LIVES
var wave: int = 0
var wave_running := false
var paused := false
var game_over := false
var won := false
var speed := 1.0
var time := 0.0

var towers: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
var projectiles: Array[Dictionary] = []
var spawn_queue: Array = []
var spawn_timer := 0.0
var shake := 0.0
var damage_labels := 0

var selected_tower_id := ""
var ghost_pos := Vector2(800, 430)
var ghost_valid := false
var inspected_tower: Dictionary = {}

var world: Node2D
var entities: Node2D
var fx_layer: Node2D
var ghost: Node2D
var ghost_sprite: Sprite2D
var ghost_range_fill: Polygon2D
var ghost_range_edge: Line2D
var ghost_footprint: Line2D
var ghost_center: Polygon2D
var inspected_range: Node2D
var inspected_range_fill: Polygon2D
var inspected_range_edge: Line2D
var inspected_footprint: Line2D
var inspected_center: Polygon2D
var glow_texture: GradientTexture2D
var textures: Dictionary = {}

var hud_gold: Label
var hud_lives: Label
var hud_wave: Label
var message_label: Label
var wave_button: Button
var speed_button: Button
var confirm_bar: PanelContainer
var confirm_label: Label
var confirm_button: Button
var tower_panel: PanelContainer
var tower_panel_label: Label
var upgrade_button: Button
var sell_button: Button
var end_panel: PanelContainer
var end_label: Label
var pause_panel: PanelContainer
var cards: Dictionary = {}
var hud_layer: CanvasLayer
var map_title_label: Label
var bg_sprite: Sprite2D
var castle_node: Node2D
var menu_layer: CanvasLayer
var menu_bg: TextureRect
var menu_cards: Dictionary = {}
var menu_badges: Dictionary = {}
var menu_progress_labels: Dictionary = {}
var menu_lock_overlays: Dictionary = {}
var menu_speed_button: Button
var menu_mute_button: Button
var pause_mute_button: Button
var spec_panel: PanelContainer
var spec_title_label: Label
var spec_button_a: Button
var spec_button_b: Button
var choosing_spec := false
var perk_panel: PanelContainer
var perk_title_label: Label
var perk_buttons: Array[Button] = []
var perk_label: Label
var choosing_perk := false
var perk_offers: Array = []
var perk_counts: Dictionary = {}
var perk_rng := RandomNumberGenerator.new()

## Zapis postępu/ustawień i dźwięk. save_path_override ustawiają testy
## przed dodaniem sceny do drzewa, żeby nie ruszać prawdziwego zapisu.
var save_path_override := ""
var save_game: RefCounted
var sound: Node
var demo_mode := false

var _segments: Array[Dictionary] = []
var _path_total := 0.0

func _ready() -> void:
	perk_rng.randomize()
	demo_mode = "demo-shot" in OS.get_cmdline_user_args()
	save_game = SaveGameScript.new(save_path_override if save_path_override != "" else SaveGameScript.DEFAULT_PATH)
	save_game.load_progress()
	start_speed = save_game.start_speed
	sound = SoundScript.new()
	add_child(sound)
	sound.set_muted(save_game.muted)
	_load_textures()
	_build_world()
	_build_hud()
	_build_menu()
	_load_map("laka")
	_show_menu()
	sound.start_music()
	if demo_mode:
		_setup_demo()
		_save_demo_screenshot.call_deferred()

func _persist() -> void:
	if not demo_mode:
		save_game.save_progress()

func _toggle_muted() -> void:
	save_game.muted = not save_game.muted
	sound.set_muted(save_game.muted)
	_refresh_mute_buttons()
	_persist()
	if not save_game.muted:
		sound.play("ui_click")

func _refresh_mute_buttons() -> void:
	var text := "DŹWIĘK: WYŁ" if save_game.muted else "DŹWIĘK: WŁ"
	if menu_mute_button:
		menu_mute_button.text = text
	if pause_mute_button:
		pause_mute_button.text = text

func _load_textures() -> void:
	for map_id in Data.MAPS:
		textures["map_" + map_id] = load(Data.MAPS[map_id].texture)
	for id in Data.TOWERS:
		textures[id] = load(Data.TOWERS[id].texture)
	for id in Data.ENEMIES:
		textures[id] = load(Data.ENEMIES[id].texture)
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 1))
	gradient.set_color(1, Color(1, 1, 1, 0))
	glow_texture = GradientTexture2D.new()
	glow_texture.gradient = gradient
	glow_texture.fill = GradientTexture2D.FILL_RADIAL
	glow_texture.fill_from = Vector2(0.5, 0.5)
	glow_texture.fill_to = Vector2(1.0, 0.5)
	glow_texture.width = 128
	glow_texture.height = 128

func map_data() -> Dictionary:
	return Data.MAPS[current_map_id]

func _build_path() -> void:
	path_points = map_data().path
	_segments.clear()
	_path_total = 0.0
	for i in range(1, path_points.size()):
		var a: Vector2 = path_points[i - 1]
		var b: Vector2 = path_points[i]
		var length := a.distance_to(b)
		_segments.append({"a": a, "b": b, "start": _path_total, "length": length})
		_path_total += length

func path_position(distance: float) -> Vector2:
	var d := clampf(distance, 0.0, _path_total)
	for seg in _segments:
		if d <= float(seg.start) + float(seg.length):
			var t := (d - float(seg.start)) / maxf(float(seg.length), 0.001)
			return (seg.a as Vector2).lerp(seg.b, t)
	return path_points[path_points.size() - 1]

func path_direction(distance: float) -> Vector2:
	var a := path_position(distance)
	var b := path_position(minf(distance + 8.0, _path_total))
	return (b - a).normalized() if a.distance_to(b) > 0.01 else Vector2.RIGHT

func distance_to_path(point: Vector2) -> float:
	var best := 1e9
	for seg in _segments:
		var a: Vector2 = seg.a
		var b: Vector2 = seg.b
		var ab := b - a
		var t := clampf((point - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		best = minf(best, point.distance_to(a + ab * t))
	return best

# ------------------------------------------------------------------ świat

func _build_world() -> void:
	world = Node2D.new()
	add_child(world)
	bg_sprite = Sprite2D.new()
	bg_sprite.texture = textures["map_" + current_map_id]
	bg_sprite.position = VIEW_SIZE * 0.5
	bg_sprite.z_index = -20
	world.add_child(bg_sprite)

	entities = Node2D.new()
	entities.y_sort_enabled = true
	world.add_child(entities)

	castle_node = _make_sprite(CASTLE_TEXTURE, 218.0, "building", "castle")
	castle_node.position = map_data().castle_pos
	entities.add_child(castle_node)

	fx_layer = Node2D.new()
	fx_layer.z_index = 40
	world.add_child(fx_layer)

	_build_ghost()

## Buduje sprite'a uziemionego na pozycji węzła (punkt styku z gruntem
## i zarazem środek zasięgu wieży). Budynki: tylko płytkie osadzenie
## sprite'a (sink per budynek), cała podstawa widoczna, BEZ cienia
## i BEZ kępy trawy. Wrogowie zachowują miękki cień.
func _building_sink(building_id: String) -> float:
	return float(BUILDING_SINKS.get(building_id, 8.0))

func _soft_shadow(width: float, height: float, alpha: float) -> Sprite2D:
	var shadow := Sprite2D.new()
	shadow.texture = glow_texture
	shadow.modulate = Color(0.05, 0.10, 0.03, alpha)
	shadow.scale = Vector2(width / 128.0, height / 128.0)
	shadow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return shadow

func _make_sprite(texture: Texture2D, height: float, style: String = "ground", building_id: String = "") -> Node2D:
	var root := Node2D.new()
	var scale_factor := height / float(texture.get_height())
	var display_width := float(texture.get_width()) * scale_factor
	var sink := 0.0
	var shadow: Sprite2D
	if style == "building":
		# Bez cienia i bez trawy: samo osadzenie sprite'a na gruncie.
		sink = _building_sink(building_id)
	elif style == "flying":
		# Latający wróg: mniejszy, jaśniejszy cień przesunięty pod nim.
		shadow = _soft_shadow(display_width * 0.62, height * 0.22, 0.20)
		shadow.position = Vector2(8, 18)
		root.add_child(shadow)
	else:
		sink = clampf(height * 0.07, 5.0, 11.0)
		shadow = _soft_shadow(display_width * 0.92, height * 0.26, 0.34)
		shadow.position = Vector2(display_width * 0.05, 4)
		root.add_child(shadow)
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.scale = Vector2.ONE * scale_factor
	var base_y := -height * 0.5 - 14.0 if style == "flying" else -height * 0.5 + sink
	sprite.position = Vector2(0, base_y)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	root.add_child(sprite)
	root.set_meta("sprite", sprite)
	root.set_meta("height", height)
	root.set_meta("base_scale", scale_factor)
	root.set_meta("display_width", display_width)
	root.set_meta("sink", sink)
	root.set_meta("sprite_base_y", base_y)
	if shadow:
		root.set_meta("shadow", shadow)
	return root

func _ellipse_points(radii: Vector2, steps: int = 28) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in steps:
		var angle := TAU * float(i) / float(steps)
		points.append(Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	return points

func _circle_points(radius: float, steps: int = 96) -> PackedVector2Array:
	return _ellipse_points(Vector2(radius, radius), steps)

func _build_ghost() -> void:
	ghost = Node2D.new()
	ghost.z_index = -5
	ghost.visible = false
	world.add_child(ghost)
	ghost_range_fill = Polygon2D.new()
	ghost_range_fill.color = Color(1.0, 0.9, 0.45, 0.10)
	ghost.add_child(ghost_range_fill)
	ghost_range_edge = Line2D.new()
	ghost_range_edge.width = 3.0
	ghost_range_edge.default_color = Color(1.0, 0.9, 0.45, 0.85)
	ghost_range_edge.closed = true
	ghost_range_edge.antialiased = true
	ghost.add_child(ghost_range_edge)
	ghost_sprite = Sprite2D.new()
	ghost_sprite.modulate = Color(1, 1, 1, 0.82)
	ghost.add_child(ghost_sprite)
	# Pierścień podstawy i znacznik środka nad sprite'em: widać centrum zasięgu.
	ghost_footprint = Line2D.new()
	ghost_footprint.width = 3.0
	ghost_footprint.default_color = Color(1.0, 0.92, 0.55, 0.95)
	ghost_footprint.closed = true
	ghost_footprint.antialiased = true
	ghost_footprint.z_index = 50
	ghost.add_child(ghost_footprint)
	ghost_center = Polygon2D.new()
	ghost_center.polygon = _circle_points(6.0, 24)
	ghost_center.color = Color(1.0, 0.92, 0.55, 0.98)
	ghost_center.z_index = 51
	ghost.add_child(ghost_center)
	_build_inspected_range()

## Okrąg zasięgu zbudowanej wieży: idealnie okrągły (ten sam promień
## w każdą stronę), wyśrodkowany na podstawie wieży.
func _build_inspected_range() -> void:
	inspected_range = Node2D.new()
	inspected_range.z_index = -4
	inspected_range.visible = false
	world.add_child(inspected_range)
	inspected_range_fill = Polygon2D.new()
	inspected_range_fill.color = Color(1.0, 0.85, 0.4, 0.12)
	inspected_range.add_child(inspected_range_fill)
	inspected_range_edge = Line2D.new()
	inspected_range_edge.width = 3.5
	inspected_range_edge.default_color = Color(1.0, 0.88, 0.45, 0.95)
	inspected_range_edge.closed = true
	inspected_range_edge.antialiased = true
	inspected_range.add_child(inspected_range_edge)
	inspected_footprint = Line2D.new()
	inspected_footprint.width = 3.5
	inspected_footprint.default_color = Color(1.0, 0.88, 0.45, 0.98)
	inspected_footprint.closed = true
	inspected_footprint.antialiased = true
	inspected_footprint.z_index = 50
	inspected_range.add_child(inspected_footprint)
	inspected_center = Polygon2D.new()
	inspected_center.polygon = _circle_points(6.0, 24)
	inspected_center.color = Color(1.0, 0.88, 0.45, 0.98)
	inspected_center.z_index = 51
	inspected_range.add_child(inspected_center)

func _refresh_inspected_range() -> void:
	if inspected_tower.is_empty():
		inspected_range.visible = false
		return
	var radius := float(tower_stats(inspected_tower).range)
	inspected_range.position = inspected_tower.position
	inspected_range_fill.polygon = _circle_points(radius)
	inspected_range_edge.points = _circle_points(radius)
	var node: Node2D = inspected_tower.node
	var footprint := Vector2(float(node.get_meta("display_width")) * 0.52,
		maxf(14.0, float(node.get_meta("height")) * 0.135))
	inspected_footprint.points = _ellipse_points(footprint, 48)
	inspected_footprint.position = Vector2(0, 4)
	inspected_range.visible = true

func _close_tower_panel() -> void:
	inspected_tower = {}
	tower_panel.visible = false
	if inspected_range:
		inspected_range.visible = false

# ------------------------------------------------------------------ HUD

func _panel_style(bg: Color, border: Color, radius: int = 14, border_width: int = 3) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_size = 6
	style.shadow_offset = Vector2(0, 3)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style

func _make_label(text: String, size: int, color: Color = Color(1, 0.96, 0.86)) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	return label

func _make_button(text: String, size: int = 22) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_size_override("font_size", size)
	button.add_theme_color_override("font_color", Color(1, 0.96, 0.86))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_disabled_color", Color(0.75, 0.72, 0.65))
	button.add_theme_stylebox_override("normal", _panel_style(Color(0.23, 0.16, 0.10, 0.95), Color(0.85, 0.65, 0.30)))
	button.add_theme_stylebox_override("hover", _panel_style(Color(0.34, 0.23, 0.13, 0.98), Color(1.0, 0.8, 0.4)))
	button.add_theme_stylebox_override("pressed", _panel_style(Color(0.16, 0.11, 0.07, 0.98), Color(1.0, 0.8, 0.4)))
	button.add_theme_stylebox_override("disabled", _panel_style(Color(0.18, 0.16, 0.14, 0.85), Color(0.45, 0.4, 0.32)))
	button.pressed.connect(func() -> void:
		if sound:
			sound.play("ui_click"))
	return button

func _build_hud() -> void:
	hud_layer = CanvasLayer.new()
	var layer := hud_layer
	add_child(layer)

	var top := PanelContainer.new()
	top.position = Vector2(14, 12)
	top.add_theme_stylebox_override("panel", _panel_style(Color(0.13, 0.10, 0.07, 0.88), Color(0.85, 0.65, 0.30)))
	layer.add_child(top)
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 22)
	top.add_child(top_row)
	hud_lives = _make_label("♥ 15", 26, Color(1, 0.55, 0.5))
	hud_gold = _make_label("● 160", 26, Color(1, 0.84, 0.35))
	hud_wave = _make_label("FALA 0/8", 26)
	top_row.add_child(hud_lives)
	top_row.add_child(hud_gold)
	top_row.add_child(hud_wave)

	map_title_label = _make_label("ŁĄKA", 30, Color(1, 0.9, 0.6))
	map_title_label.position = Vector2(700, 14)
	map_title_label.size = Vector2(200, 40)
	map_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(map_title_label)

	speed_button = _make_button("x1", 22)
	speed_button.position = Vector2(1428, 12)
	speed_button.custom_minimum_size = Vector2(64, 48)
	speed_button.pressed.connect(_on_speed_pressed)
	layer.add_child(speed_button)
	var pause_button := _make_button("❚❚", 20)
	pause_button.position = Vector2(1504, 12)
	pause_button.custom_minimum_size = Vector2(64, 48)
	pause_button.pressed.connect(_on_pause_pressed)
	layer.add_child(pause_button)

	message_label = _make_label("", 21)
	message_label.position = Vector2(500, 62)
	message_label.size = Vector2(600, 30)
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(message_label)

	perk_label = _make_label("", 19, Color(1.0, 0.88, 0.55))
	perk_label.position = Vector2(16, 74)
	perk_label.size = Vector2(470, 30)
	layer.add_child(perk_label)

	_build_cards(layer)
	_build_confirm_bar(layer)
	_build_tower_panel(layer)
	_build_spec_panel(layer)
	_build_perk_panel(layer)
	_build_overlays(layer)

func _build_cards(layer: CanvasLayer) -> void:
	var bar := HBoxContainer.new()
	bar.position = Vector2(533, 604)
	bar.add_theme_constant_override("separation", 10)
	layer.add_child(bar)
	for id in ["archer", "cannon", "frost", "bolt"]:
		var data: Dictionary = Data.TOWERS[id]
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(126, 104)
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.add_theme_stylebox_override("panel", _panel_style(Color(0.16, 0.12, 0.08, 0.92), Color(0.85, 0.65, 0.30)))
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 0)
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(column)
		var icon := TextureRect.new()
		icon.texture = textures[id]
		icon.custom_minimum_size = Vector2(0, 58)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(icon)
		var name_label := _make_label(str(data.label), 19)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(name_label)
		var cost_label := _make_label("● %d" % int(data.cost), 18, Color(1, 0.84, 0.35))
		cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cost_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(cost_label)
		card.gui_input.connect(_on_card_input.bind(id))
		bar.add_child(card)
		cards[id] = card

	wave_button = _make_button("▶ FALA 1", 26)
	wave_button.position = Vector2(1402, 620)
	wave_button.custom_minimum_size = Vector2(168, 76)
	wave_button.add_theme_stylebox_override("normal", _panel_style(Color(0.16, 0.42, 0.18, 0.97), Color(0.65, 0.95, 0.45), 16, 3))
	wave_button.add_theme_stylebox_override("hover", _panel_style(Color(0.22, 0.55, 0.23, 0.98), Color(0.8, 1.0, 0.55), 16, 3))
	wave_button.pressed.connect(start_wave)
	layer.add_child(wave_button)

func _build_confirm_bar(layer: CanvasLayer) -> void:
	confirm_bar = PanelContainer.new()
	confirm_bar.position = Vector2(560, 532)
	confirm_bar.visible = false
	confirm_bar.add_theme_stylebox_override("panel", _panel_style(Color(0.13, 0.10, 0.07, 0.94), Color(0.85, 0.65, 0.30)))
	layer.add_child(confirm_bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	confirm_bar.add_child(row)
	confirm_label = _make_label("", 21)
	row.add_child(confirm_label)
	confirm_button = _make_button("POSTAW", 21)
	confirm_button.pressed.connect(_on_confirm_placement)
	row.add_child(confirm_button)
	var cancel := _make_button("ANULUJ", 21)
	cancel.pressed.connect(_cancel_placement)
	row.add_child(cancel)

func _build_tower_panel(layer: CanvasLayer) -> void:
	tower_panel = PanelContainer.new()
	tower_panel.position = Vector2(560, 532)
	tower_panel.visible = false
	tower_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.13, 0.10, 0.07, 0.94), Color(0.85, 0.65, 0.30)))
	layer.add_child(tower_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	tower_panel.add_child(row)
	tower_panel_label = _make_label("", 21)
	row.add_child(tower_panel_label)
	upgrade_button = _make_button("ULEPSZ", 21)
	upgrade_button.pressed.connect(_on_upgrade_pressed)
	row.add_child(upgrade_button)
	sell_button = _make_button("SPRZEDAJ", 21)
	sell_button.pressed.connect(_on_sell_pressed)
	row.add_child(sell_button)
	var close := _make_button("✕", 21)
	close.pressed.connect(_close_tower_panel)
	row.add_child(close)

## Panel wyboru specjalizacji przy ulepszeniu na poziom 3:
## dwa duże przyciski z opisami, gra wstrzymana na czas wyboru.
func _build_spec_panel(layer: CanvasLayer) -> void:
	spec_panel = PanelContainer.new()
	spec_panel.position = Vector2(370, 168)
	spec_panel.custom_minimum_size = Vector2(860, 384)
	spec_panel.visible = false
	spec_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.13, 0.10, 0.07, 0.97), Color(1.0, 0.85, 0.35), 20, 4))
	layer.add_child(spec_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	spec_panel.add_child(column)
	spec_title_label = _make_label("Specjalizacja", 36, Color(1, 0.88, 0.5))
	spec_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(spec_title_label)
	var hint := _make_label("Wybierz jedną — wybór jest trwały dla tej wieży.", 21)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	column.add_child(row)
	spec_button_a = _make_button("", 25)
	spec_button_a.custom_minimum_size = Vector2(404, 196)
	spec_button_a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	spec_button_a.pressed.connect(func() -> void: choose_specialization("A"))
	row.add_child(spec_button_a)
	spec_button_b = _make_button("", 25)
	spec_button_b.custom_minimum_size = Vector2(404, 196)
	spec_button_b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	spec_button_b.pressed.connect(func() -> void: choose_specialization("B"))
	row.add_child(spec_button_b)
	var cancel := _make_button("ANULUJ (zostaje poziom 2)", 22)
	cancel.custom_minimum_size = Vector2(0, 56)
	cancel.pressed.connect(_close_spec_panel)
	column.add_child(cancel)

func _open_spec_panel() -> void:
	if inspected_tower.is_empty():
		return
	var data: Dictionary = Data.TOWERS[inspected_tower.id]
	var cost := _upgrade_cost(inspected_tower)
	spec_title_label.text = "Specjalizacja: %s → poziom 3" % data.label
	for branch in ["A", "B"]:
		var spec: Dictionary = Data.specialization(str(inspected_tower.id), branch)
		var button := spec_button_a if branch == "A" else spec_button_b
		button.text = "%s\n\n%s\n\nKoszt: ● %d" % [spec.name, spec.desc, cost]
		button.disabled = gold < cost
	choosing_spec = true
	spec_panel.visible = true
	tower_panel.visible = false

func _close_spec_panel() -> void:
	choosing_spec = false
	spec_panel.visible = false
	_refresh_tower_panel()

func _upgrade_cost(tower: Dictionary) -> int:
	return int(round(float(Data.TOWERS[tower.id].cost) * 1.15 * float(tower.level)))

func choose_specialization(branch: String) -> bool:
	if inspected_tower.is_empty() or int(inspected_tower.level) != 2:
		return false
	if Data.specialization(str(inspected_tower.id), branch).is_empty():
		return false
	var cost := _upgrade_cost(inspected_tower)
	if gold < cost:
		sound.play("error")
		return false
	gold -= cost
	inspected_tower.invested = int(inspected_tower.invested) + cost
	inspected_tower.level = 3
	inspected_tower.specialization = branch
	_apply_spec_gem(inspected_tower)
	choosing_spec = false
	spec_panel.visible = false
	var node: Node2D = inspected_tower.node
	_burst(node.position + Vector2(0, -70), Data.specialization(str(inspected_tower.id), branch).gem, 34, 230.0)
	_ring(node.position, 70.0, Color(1.0, 0.85, 0.4, 0.9))
	sound.play("spec_choose")
	_show_message("Specjalizacja: %s." % Data.specialization(str(inspected_tower.id), branch).name)
	_refresh_tower_panel()
	_update_hud()
	return true

## Mały kolorowy klejnot nad wieżą pokazuje wybraną specjalizację.
func _apply_spec_gem(tower: Dictionary) -> void:
	var node: Node2D = tower.node
	if node.has_meta("spec_gem"):
		(node.get_meta("spec_gem") as Node).queue_free()
	var spec: Dictionary = Data.specialization(str(tower.id), str(tower.get("specialization", "")))
	if spec.is_empty():
		return
	var height := float(Data.TOWERS[tower.id].height)
	var gem := Polygon2D.new()
	gem.polygon = PackedVector2Array([Vector2(0, -13), Vector2(10, 0), Vector2(0, 13), Vector2(-10, 0)])
	gem.color = spec.gem
	gem.position = Vector2(0, -height - 16.0 + float(node.get_meta("sink")))
	gem.z_index = 20
	var outline := Line2D.new()
	outline.points = gem.polygon
	outline.closed = true
	outline.width = 2.5
	outline.default_color = Color(0.15, 0.1, 0.05, 0.9)
	gem.add_child(outline)
	node.add_child(gem)
	node.set_meta("spec_gem", gem)
	node.set_meta("spec_gem_base_y", gem.position.y)

## Panel wyboru perku co 2 ukończone fale: 3 duże karty, gra
## wstrzymana na czas wyboru (jak przy specjalizacji).
func _build_perk_panel(layer: CanvasLayer) -> void:
	perk_panel = PanelContainer.new()
	perk_panel.position = Vector2(190, 128)
	perk_panel.custom_minimum_size = Vector2(1220, 464)
	perk_panel.visible = false
	perk_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.13, 0.10, 0.07, 0.97), Color(1.0, 0.85, 0.35), 20, 4))
	layer.add_child(perk_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	perk_panel.add_child(column)
	perk_title_label = _make_label("Wybierz wzmocnienie", 38, Color(1, 0.88, 0.5))
	perk_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(perk_title_label)
	var hint := _make_label("Perk działa do końca tej mapy i kumuluje się z poprzednimi.", 21)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	column.add_child(row)
	for i in 3:
		var button := _make_button("", 26)
		button.custom_minimum_size = Vector2(388, 272)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.pressed.connect(_on_perk_button.bind(i))
		row.add_child(button)
		perk_buttons.append(button)

func perk_count(perk_id: String) -> int:
	return int(perk_counts.get(perk_id, 0))

## Pula losowania: perki pod typ wieży tylko, gdy gracz ma taką wieżę,
## więc żadna z 3 ofert nie jest martwa.
func perk_pool() -> Array:
	var pool: Array = []
	for perk_id in Data.PERKS:
		var required := str(Data.PERKS[perk_id].requires_tower)
		if required == "" or towers.any(func(t: Dictionary) -> bool: return str(t.id) == required):
			pool.append(perk_id)
	return pool

func roll_perk_offers() -> Array:
	var pool := perk_pool()
	var offers: Array = []
	while offers.size() < 3 and not pool.is_empty():
		var index := perk_rng.randi_range(0, pool.size() - 1)
		offers.append(pool[index])
		pool.remove_at(index)
	return offers

func perk_description(perk_id: String) -> String:
	var desc := str(Data.PERKS[perk_id].desc)
	if perk_id == "treasure":
		desc = "Od razu +%d ● oraz\n+10%% nagród za wrogów." % Data.treasure_gold(wave)
	var owned := perk_count(perk_id)
	if owned > 0:
		desc += "\n(Masz już: x%d)" % owned
	return desc

func open_perk_choice(offers: Array = []) -> void:
	perk_offers = offers if not offers.is_empty() else roll_perk_offers()
	perk_title_label.text = "Fala %d odparta — wybierz wzmocnienie" % wave
	for i in perk_buttons.size():
		if i < perk_offers.size():
			var perk_id := str(perk_offers[i])
			perk_buttons[i].visible = true
			perk_buttons[i].text = "%s\n%s\n\n%s" % [
				str(Data.PERKS[perk_id].icon), str(Data.PERKS[perk_id].name),
				perk_description(perk_id)]
		else:
			perk_buttons[i].visible = false
	choosing_perk = true
	perk_panel.visible = true
	sound.play("spec_choose")

func _on_perk_button(index: int) -> void:
	if index < perk_offers.size():
		choose_perk(str(perk_offers[index]))

func choose_perk(perk_id: String) -> bool:
	if not choosing_perk or not Data.PERKS.has(perk_id):
		return false
	perk_counts[perk_id] = perk_count(perk_id) + 1
	choosing_perk = false
	perk_offers = []
	perk_panel.visible = false
	if perk_id == "treasure":
		gold += Data.treasure_gold(wave)
		_burst(Vector2(800, 300), Color(1.0, 0.84, 0.35), 36, 240.0)
	sound.play("upgrade")
	_show_message("Perk: %s (x%d)." % [str(Data.PERKS[perk_id].name), perk_count(perk_id)])
	_refresh_perk_label()
	_refresh_tower_panel()
	_update_hud()
	return true

func _refresh_perk_label() -> void:
	if not perk_label:
		return
	var parts: Array[String] = []
	for perk_id in Data.PERKS:
		if perk_count(perk_id) > 0:
			parts.append("%s x%d" % [str(Data.PERKS[perk_id].icon), perk_count(perk_id)])
	perk_label.text = "Perki: " + "  ".join(parts) if not parts.is_empty() else ""

## Mnożniki perków używane w statystykach wież i ekonomii.
func perk_range_mult() -> float:
	return pow(1.08, float(perk_count("range")))

func perk_reward_mult() -> float:
	return pow(1.10, float(perk_count("treasure")))

func perk_enemy_speed_mult() -> float:
	return maxf(pow(0.94, float(perk_count("slow_enemies"))), 0.70)

func _build_overlays(layer: CanvasLayer) -> void:
	end_panel = PanelContainer.new()
	end_panel.position = Vector2(510, 168)
	end_panel.custom_minimum_size = Vector2(580, 364)
	end_panel.visible = false
	end_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.13, 0.10, 0.07, 0.96), Color(0.85, 0.65, 0.30), 20, 4))
	layer.add_child(end_panel)
	var end_column := VBoxContainer.new()
	end_column.alignment = BoxContainer.ALIGNMENT_CENTER
	end_column.add_theme_constant_override("separation", 22)
	end_panel.add_child(end_column)
	end_label = _make_label("", 34, Color(1, 0.88, 0.5))
	end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_column.add_child(end_label)
	var restart := _make_button("ZAGRAJ PONOWNIE", 24)
	restart.pressed.connect(_reset_game)
	end_column.add_child(restart)
	var end_menu := _make_button("MENU GŁÓWNE", 24)
	end_menu.pressed.connect(_show_menu)
	end_column.add_child(end_menu)

	pause_panel = PanelContainer.new()
	pause_panel.position = Vector2(600, 168)
	pause_panel.custom_minimum_size = Vector2(400, 364)
	pause_panel.visible = false
	pause_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.13, 0.10, 0.07, 0.96), Color(0.85, 0.65, 0.30), 20, 4))
	layer.add_child(pause_panel)
	var pause_column := VBoxContainer.new()
	pause_column.alignment = BoxContainer.ALIGNMENT_CENTER
	pause_column.add_theme_constant_override("separation", 18)
	pause_panel.add_child(pause_column)
	var pause_title := _make_label("PAUZA", 34, Color(1, 0.88, 0.5))
	pause_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_column.add_child(pause_title)
	var resume := _make_button("WZNÓW", 24)
	resume.pressed.connect(_on_pause_pressed)
	pause_column.add_child(resume)
	pause_mute_button = _make_button("DŹWIĘK: WŁ", 24)
	pause_mute_button.pressed.connect(_toggle_muted)
	pause_column.add_child(pause_mute_button)
	var restart2 := _make_button("OD NOWA", 24)
	restart2.pressed.connect(func() -> void: paused = false; pause_panel.visible = false; _reset_game())
	pause_column.add_child(restart2)
	var pause_menu := _make_button("MENU GŁÓWNE", 24)
	pause_menu.pressed.connect(_show_menu)
	pause_column.add_child(pause_menu)

# ------------------------------------------------------------------ menu główne

func _build_menu() -> void:
	menu_layer = CanvasLayer.new()
	menu_layer.layer = 10
	add_child(menu_layer)
	menu_bg = TextureRect.new()
	menu_bg.texture = textures["map_" + selected_map_id]
	menu_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	menu_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	menu_layer.add_child(menu_bg)
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.08, 0.05, 0.45)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_layer.add_child(shade)

	var title := _make_label("Pixel Obrona", 92, Color(1.0, 0.87, 0.45))
	title.position = Vector2(300, 22)
	title.size = Vector2(1000, 115)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_outline_color", Color(0.16, 0.09, 0.03))
	title.add_theme_constant_override("outline_size", 14)
	menu_layer.add_child(title)
	var subtitle := _make_label("Broń zamku przed falami potworów!", 27, Color(1, 0.96, 0.86))
	subtitle.position = Vector2(400, 140)
	subtitle.size = Vector2(800, 36)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_layer.add_child(subtitle)

	# Cztery karty map w jednym rzędzie (368 px + odstępy = 1544 px).
	var card_x := 28.0
	for map_id in Data.map_ids():
		_build_menu_card(map_id, Vector2(card_x, 192))
		card_x += 392.0

	var play := _make_button("▶  GRAJ", 42)
	play.position = Vector2(620, 524)
	play.custom_minimum_size = Vector2(360, 90)
	play.add_theme_stylebox_override("normal", _panel_style(Color(0.16, 0.42, 0.18, 0.97), Color(0.65, 0.95, 0.45), 18, 4))
	play.add_theme_stylebox_override("hover", _panel_style(Color(0.22, 0.55, 0.23, 0.98), Color(0.8, 1.0, 0.55), 18, 4))
	play.add_theme_stylebox_override("pressed", _panel_style(Color(0.11, 0.32, 0.13, 0.98), Color(0.8, 1.0, 0.55), 18, 4))
	play.pressed.connect(_on_play_pressed)
	menu_layer.add_child(play)

	var speed_panel := PanelContainer.new()
	speed_panel.position = Vector2(36, 622)
	speed_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.13, 0.10, 0.07, 0.88), Color(0.85, 0.65, 0.30)))
	menu_layer.add_child(speed_panel)
	var speed_row := HBoxContainer.new()
	speed_row.add_theme_constant_override("separation", 12)
	speed_panel.add_child(speed_row)
	speed_row.add_child(_make_label("Prędkość startowa", 21))
	menu_speed_button = _make_button("x%d" % int(start_speed), 21)
	menu_speed_button.custom_minimum_size = Vector2(64, 44)
	menu_speed_button.pressed.connect(_on_menu_speed_pressed)
	speed_row.add_child(menu_speed_button)

	menu_mute_button = _make_button("DŹWIĘK: WŁ", 21)
	menu_mute_button.position = Vector2(1296, 622)
	menu_mute_button.custom_minimum_size = Vector2(210, 60)
	menu_mute_button.pressed.connect(_toggle_muted)
	menu_layer.add_child(menu_mute_button)
	_refresh_mute_buttons()

	var version := _make_label("v0.9.0", 20, Color(1, 0.96, 0.86, 0.75))
	version.position = Vector2(1470, 672)
	version.size = Vector2(100, 28)
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	menu_layer.add_child(version)
	_refresh_menu_cards()

func _build_menu_card(map_id: String, pos: Vector2) -> void:
	var data: Dictionary = Data.MAPS[map_id]
	var card := PanelContainer.new()
	card.position = pos
	card.custom_minimum_size = Vector2(368, 306)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	menu_layer.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(column)
	var thumb := TextureRect.new()
	thumb.texture = textures["map_" + map_id]
	thumb.custom_minimum_size = Vector2(0, 118)
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(thumb)
	var name_row := HBoxContainer.new()
	name_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(name_row)
	var name_label := _make_label(str(data.label), 30, Color(1, 0.9, 0.6))
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_row.add_child(name_label)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_row.add_child(spacer)
	var badge := _make_label("✓ WYBRANA", 20, Color(0.65, 0.95, 0.45))
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_row.add_child(badge)
	var desc := _make_label(str(data.description), 19)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(desc)
	var info := _make_label("%s  •  %d fal  •  %d ● na start" % [
		str(data.difficulty), Data.wave_count(map_id), int(data.start_gold)],
		19, Color(1, 0.84, 0.35))
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(info)
	var progress := _make_label("", 21, Color(1.0, 0.85, 0.35))
	progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(progress)
	menu_progress_labels[map_id] = progress
	card.gui_input.connect(_on_menu_card_input.bind(map_id))
	menu_cards[map_id] = card
	menu_badges[map_id] = badge
	_build_lock_overlay(map_id, pos)

## Nakładka zablokowanej mapy: przyciemnienie, rysowana kłódka
## i czytelny napis, jak odblokować. Nie przechwytuje dotyku —
## kliknięcie karty pokazuje komunikat z podpowiedzią.
func _build_lock_overlay(map_id: String, pos: Vector2) -> void:
	var overlay := Control.new()
	overlay.position = pos
	overlay.size = Vector2(368, 306)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_layer.add_child(overlay)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.05, 0.04, 0.74)
	shade.size = Vector2(368, 306)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(shade)
	var lock := Node2D.new()
	lock.position = Vector2(184, 118)
	overlay.add_child(lock)
	var shackle := Line2D.new()
	var arc := PackedVector2Array()
	for i in 25:
		var angle := PI + PI * float(i) / 24.0
		arc.append(Vector2(cos(angle) * 30.0, sin(angle) * 34.0 - 6.0))
	shackle.points = arc
	shackle.width = 11.0
	shackle.default_color = Color(0.85, 0.87, 0.9)
	shackle.antialiased = true
	lock.add_child(shackle)
	var body := Polygon2D.new()
	body.polygon = PackedVector2Array([
		Vector2(-44, -8), Vector2(44, -8), Vector2(44, 52), Vector2(-44, 52)])
	body.color = Color(0.95, 0.75, 0.3)
	lock.add_child(body)
	var body_outline := Line2D.new()
	body_outline.points = body.polygon
	body_outline.closed = true
	body_outline.width = 4.0
	body_outline.default_color = Color(0.35, 0.22, 0.05)
	lock.add_child(body_outline)
	var keyhole := Polygon2D.new()
	keyhole.polygon = _circle_points(9.0, 24)
	keyhole.color = Color(0.2, 0.13, 0.04)
	keyhole.position = Vector2(0, 16)
	lock.add_child(keyhole)
	var keyhole_stem := Polygon2D.new()
	keyhole_stem.polygon = PackedVector2Array([
		Vector2(-4, 18), Vector2(4, 18), Vector2(6, 38), Vector2(-6, 38)])
	keyhole_stem.color = Color(0.2, 0.13, 0.04)
	lock.add_child(keyhole_stem)
	var locked_label := _make_label("ZABLOKOWANA", 32, Color(1, 0.9, 0.6))
	locked_label.position = Vector2(24, 192)
	locked_label.size = Vector2(320, 42)
	locked_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	locked_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(locked_label)
	var hint_label := _make_label(
		save_game.unlock_hint(map_id).replace(", aby odblokować ", ",\naby odblokować "), 18)
	hint_label.position = Vector2(16, 238)
	hint_label.size = Vector2(336, 52)
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(hint_label)
	overlay.visible = false
	menu_lock_overlays[map_id] = overlay

func _on_menu_card_input(event: InputEvent, map_id: String) -> void:
	var pressed: bool = (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
		or (event is InputEventScreenTouch and event.pressed)
	if pressed:
		select_map(map_id)

func select_map(map_id: String) -> void:
	if not save_game.is_unlocked(map_id):
		sound.play("error")
		var overlay := menu_lock_overlays[map_id] as Control
		overlay.pivot_offset = overlay.size * 0.5
		var tween := create_tween()
		tween.tween_property(overlay, "scale", Vector2.ONE * 1.04, 0.09)
		tween.tween_property(overlay, "scale", Vector2.ONE, 0.14)
		return
	selected_map_id = map_id
	menu_bg.texture = textures["map_" + map_id]
	_refresh_menu_cards()

func _on_play_pressed() -> void:
	if not save_game.is_unlocked(selected_map_id):
		sound.play("error")
		select_map(selected_map_id)  # puls kłódki jako podpowiedź
		return
	start_game(selected_map_id)

func _stars_text(stars: int) -> String:
	var text := ""
	for i in 3:
		text += "★" if i < stars else "☆"
	return text

func _refresh_menu_cards() -> void:
	for map_id in menu_cards:
		var selected: bool = map_id == selected_map_id
		(menu_cards[map_id] as PanelContainer).add_theme_stylebox_override("panel",
			_panel_style(Color(0.22, 0.17, 0.10, 0.96) if selected else Color(0.13, 0.10, 0.07, 0.92),
				Color(1.0, 0.85, 0.35) if selected else Color(0.85, 0.65, 0.30),
				16, 5 if selected else 3))
		(menu_badges[map_id] as Label).visible = selected
		(menu_lock_overlays[map_id] as Control).visible = not save_game.is_unlocked(map_id)
		var progress_label := menu_progress_labels[map_id] as Label
		if save_game.is_completed(map_id):
			progress_label.text = "%s   Rekord: %d pkt" % [
				_stars_text(save_game.stars(map_id)), save_game.best_score(map_id)]
		elif save_game.is_unlocked(map_id):
			progress_label.text = "☆☆☆   Jeszcze nieukończona"
		else:
			# Podpowiedź odblokowania pokazuje nakładka z kłódką.
			progress_label.text = "☆☆☆"

func _on_menu_speed_pressed() -> void:
	start_speed = 2.0 if start_speed == 1.0 else (3.0 if start_speed == 2.0 else 1.0)
	menu_speed_button.text = "x%d" % int(start_speed)
	save_game.start_speed = start_speed
	_persist()

func _show_menu() -> void:
	in_menu = true
	paused = false
	_reset_game()
	menu_layer.visible = true
	hud_layer.visible = false
	if not save_game.is_unlocked(selected_map_id):
		selected_map_id = "laka"
	select_map(selected_map_id)
	_refresh_menu_cards()

func start_game(map_id: String) -> void:
	selected_map_id = map_id
	in_menu = false
	_load_map(map_id)
	menu_layer.visible = false
	hud_layer.visible = true

func _load_map(map_id: String) -> void:
	current_map_id = map_id
	_build_path()
	bg_sprite.texture = textures["map_" + map_id]
	castle_node.position = map_data().castle_pos
	map_title_label.text = str(map_data().label).to_upper()
	_reset_game()

# ------------------------------------------------------------------ gra

func _reset_game() -> void:
	for tower in towers:
		(tower.node as Node).queue_free()
	for enemy in enemies:
		(enemy.node as Node).queue_free()
	for projectile in projectiles:
		(projectile.node as Node).queue_free()
	towers.clear()
	enemies.clear()
	projectiles.clear()
	spawn_queue.clear()
	gold = int(map_data().start_gold)
	lives = int(map_data().start_lives)
	wave = 0
	wave_running = false
	game_over = false
	won = false
	paused = false
	speed = start_speed
	selected_tower_id = ""
	inspected_tower = {}
	choosing_spec = false
	choosing_perk = false
	perk_offers = []
	perk_counts = {}
	if is_node_ready():
		end_panel.visible = false
		pause_panel.visible = false
		confirm_bar.visible = false
		tower_panel.visible = false
		spec_panel.visible = false
		perk_panel.visible = false
		_refresh_perk_label()
		ghost.visible = false
		if inspected_range:
			inspected_range.visible = false
		speed_button.text = "x%d" % int(speed)
		_show_message("Wybierz wieżę i postaw ją przy drodze.")
		_update_hud()

func _show_message(text: String) -> void:
	if message_label:
		message_label.text = text

func _update_hud() -> void:
	if not hud_gold:
		return
	hud_lives.text = "♥ %d" % lives
	hud_gold.text = "● %d" % gold
	hud_wave.text = "FALA %d/%d" % [wave, Data.wave_count(current_map_id)]
	if game_over:
		wave_button.text = "KONIEC"
		wave_button.disabled = true
	elif choosing_perk:
		wave_button.text = "★ PERK"
		wave_button.disabled = true
	elif wave_running:
		wave_button.text = "FALA TRWA…"
		wave_button.disabled = true
	elif wave >= Data.wave_count(current_map_id):
		wave_button.text = "WYGRANA"
		wave_button.disabled = true
	else:
		wave_button.text = "▶ FALA %d" % (wave + 1)
		wave_button.disabled = false
	for id in cards:
		var card: PanelContainer = cards[id]
		var affordable := gold >= int(Data.TOWERS[id].cost)
		var border := Color(1.0, 0.85, 0.35) if id == selected_tower_id else Color(0.85, 0.65, 0.30)
		card.add_theme_stylebox_override("panel", _panel_style(
			Color(0.24, 0.18, 0.10, 0.96) if id == selected_tower_id else Color(0.16, 0.12, 0.08, 0.92),
			border, 14, 4 if id == selected_tower_id else 3))
		card.modulate = Color.WHITE if affordable else Color(0.55, 0.55, 0.55)

func _process(delta: float) -> void:
	if in_menu or paused or game_over or choosing_spec or choosing_perk:
		return
	_update_game(minf(delta, 0.05) * speed)

func _update_game(dt: float) -> void:
	time += dt
	_update_spawning(dt)
	_update_enemies(dt)
	_update_towers(dt)
	_update_projectiles(dt)
	_animate_entities(dt)
	_check_wave_end()
	if shake > 0.01:
		shake = maxf(shake - dt * 26.0, 0.0)
		world.position = Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
	else:
		world.position = Vector2.ZERO

func start_wave() -> void:
	if wave_running or game_over or choosing_perk or choosing_spec \
			or wave >= Data.wave_count(current_map_id):
		return
	wave += 1
	spawn_queue = Data.wave_queue(wave, current_map_id)
	spawn_timer = 0.2
	wave_running = true
	sound.play("wave_start")
	_show_message("Fala %d nadchodzi!" % wave)
	_update_hud()

func _update_spawning(dt: float) -> void:
	if not wave_running or spawn_queue.is_empty():
		return
	spawn_timer -= dt
	if spawn_timer <= 0.0:
		spawn_enemy(str(spawn_queue.pop_front()), 0.0)
		spawn_timer = Data.SPAWN_INTERVAL

func spawn_enemy(kind: String, distance: float) -> Dictionary:
	var data: Dictionary = Data.ENEMIES[kind]
	var hp := float(data.hp) * Data.wave_hp_multiplier(maxi(wave, 1), current_map_id)
	var node := _make_sprite(textures[kind], float(data.height), "flying" if bool(data.flying) else "ground")
	node.position = path_position(distance)
	entities.add_child(node)
	var bar_width := clampf(float(data.height) * 0.58, 36.0, 76.0)
	var bar_bg := Polygon2D.new()
	bar_bg.polygon = PackedVector2Array([
		Vector2(-bar_width / 2, -3), Vector2(bar_width / 2, -3),
		Vector2(bar_width / 2, 3), Vector2(-bar_width / 2, 3)])
	bar_bg.color = Color(0.08, 0.06, 0.05, 0.85)
	bar_bg.position = Vector2(0, -float(data.height) - 12.0)
	node.add_child(bar_bg)
	var bar_fg := Polygon2D.new()
	bar_fg.polygon = bar_bg.polygon
	bar_fg.color = Color(0.35, 0.9, 0.35)
	bar_fg.position = bar_bg.position
	node.add_child(bar_fg)
	var enemy := {
		"kind": kind, "hp": hp, "max_hp": hp, "distance": distance,
		"speed": float(data.speed) * perk_enemy_speed_mult(), "reward": int(data.reward),
		"flying": bool(data.flying), "armored": bool(data.armored),
		"lives": int(data.lives), "node": node, "bar": bar_fg,
		"bar_width": bar_width, "slow_timer": 0.0, "slow_factor": 0.0,
		"stun_timer": 0.0,
		"flash": 0.0, "phase": randf() * TAU, "dead": false,
	}
	enemies.append(enemy)
	return enemy

func _update_enemies(dt: float) -> void:
	for enemy in enemies.duplicate():
		if bool(enemy.dead):
			continue
		enemy.slow_timer = maxf(float(enemy.slow_timer) - dt, 0.0)
		enemy.stun_timer = maxf(float(enemy.get("stun_timer", 0.0)) - dt, 0.0)
		var factor := 1.0 - (float(enemy.slow_factor) if float(enemy.slow_timer) > 0.0 else 0.0)
		if float(enemy.stun_timer) > 0.0:
			factor = 0.0
		enemy.distance = float(enemy.distance) + float(enemy.speed) * factor * dt
		if float(enemy.distance) >= _path_total:
			_enemy_escaped(enemy)
			continue
		(enemy.node as Node2D).position = path_position(float(enemy.distance))

func _enemy_escaped(enemy: Dictionary) -> void:
	enemy.dead = true
	lives -= int(enemy.lives)
	sound.play("leak")
	shake = 9.0 if enemy.kind == "boss" else 5.0
	_burst(path_position(_path_total), Color(1, 0.4, 0.3), 26, 190.0)
	_show_message("%s dotarł do zamku! -%d ♥" % [Data.ENEMIES[enemy.kind].label, int(enemy.lives)])
	(enemy.node as Node).queue_free()
	enemies.erase(enemy)
	if enemy.kind == "boss":
		# Król Ogrów w zamku to porażka, nawet gdy zostały życia.
		_show_message("Król Ogrów zdobył zamek!")
		_end_game(false)
	elif lives <= 0:
		lives = 0
		_end_game(false)
	_update_hud()

func _check_wave_end() -> void:
	if not wave_running or not spawn_queue.is_empty() or not enemies.is_empty() or game_over:
		return
	wave_running = false
	var bonus := 8 + wave
	gold += bonus
	if wave >= Data.wave_count(current_map_id):
		_end_game(true)
	elif wave % 2 == 0:
		# Co 2 ukończone fale (nie po ostatniej): wybór perku 1 z 3.
		_show_message("Fala %d odparta! Bonus +%d ●" % [wave, bonus])
		open_perk_choice()
	else:
		_show_message("Fala %d odparta! Bonus +%d ●" % [wave, bonus])
	_update_hud()

func _end_game(victory: bool) -> void:
	game_over = true
	won = victory
	end_panel.visible = true
	if victory:
		var result: Dictionary = save_game.record_victory(current_map_id, lives, gold)
		_persist()
		sound.play("victory")
		var text := "ZWYCIĘSTWO!\n%s\nWynik: %d pkt (rekord: %d)" % [
			_stars_text(int(result.stars)), int(result.score),
			save_game.best_score(current_map_id)]
		for map_id in result.newly_unlocked:
			text += "\nOdblokowano mapę: %s!" % Data.MAPS[map_id].label
		end_label.text = text
		for i in 5:
			_burst(Vector2(380 + i * 210, 220 + (i % 2) * 120),
				Color.from_hsv(randf(), 0.75, 1.0), 34, 260.0)
	else:
		sound.play("defeat")
		end_label.text = "ZAMEK UPADŁ\nSpróbuj ponownie."
	_update_hud()

# ------------------------------------------------------------------ wieże

func placement_error(pos: Vector2) -> String:
	if pos.x < 56 or pos.x > 1480 or pos.y < 96 or pos.y > 588:
		return "Poza mapą"
	if distance_to_path(pos) < 58.0:
		return "Za blisko drogi"
	for obstacle in map_data().obstacles:
		var delta: Vector2 = (pos - (obstacle.center as Vector2)) / (obstacle.radii as Vector2)
		if delta.length() < 1.0:
			return str(obstacle.error)
	if pos.distance_to(map_data().castle_pos) < 120.0:
		return "Za blisko zamku"
	for tower in towers:
		if pos.distance_to(tower.position) < 78.0:
			return "Miejsce zajęte"
	return ""

func place_tower(id: String, pos: Vector2, free: bool = false) -> bool:
	var data: Dictionary = Data.TOWERS[id]
	if not free and gold < int(data.cost):
		return false
	if placement_error(pos) != "":
		return false
	if not free:
		gold -= int(data.cost)
	var node := _make_sprite(textures[id], float(data.height), "building", id)
	node.position = pos
	entities.add_child(node)
	# Kryształy Mrozu i Pioruna dostają pulsującą poświatę.
	if id == "frost" or id == "bolt":
		var glow := Sprite2D.new()
		glow.texture = glow_texture
		glow.modulate = Color(0.45, 0.85, 1.0, 0.4) if id == "frost" else Color(0.75, 0.5, 1.0, 0.4)
		glow.scale = Vector2.ONE * 0.95
		glow.position = Vector2(0, -float(data.height) * 0.84 + float(node.get_meta("sink")))
		glow.z_index = -1
		var material := CanvasItemMaterial.new()
		material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		glow.material = material
		node.add_child(glow)
		node.set_meta("glow", glow)
	towers.append({
		"id": id, "position": pos, "node": node, "level": 1,
		"timer": 0.25, "invested": int(data.cost), "phase": randf() * TAU,
		"specialization": "",
	})
	_burst(pos + Vector2(0, -10), Color(0.9, 0.8, 0.55), 16, 130.0)
	_update_hud()
	return true

func tower_stats(tower: Dictionary) -> Dictionary:
	var data: Dictionary = Data.TOWERS[tower.id]
	var level := int(tower.level)
	var stats := {
		"damage": float(data.damage) * (1.0 + 0.65 * float(level - 1)),
		"cooldown": float(data.cooldown) * (1.0 - 0.08 * float(level - 1)),
		"range": float(data.range) + 13.0 * float(level - 1),
		"splash": float(data.splash), "chain": int(data.chain),
		"slow": float(data.slow), "slow_time": float(data.slow_time),
		"can_hit_flying": bool(data.can_hit_flying),
		"pierce": false, "stun": 0.0,
		"crit_chance": 0.0, "armored_mult": 1.0,
	}
	var spec: Dictionary = Data.specialization(
		str(tower.id), str(tower.get("specialization", "")))
	if not spec.is_empty():
		stats.damage = float(stats.damage) * float(spec.damage_mult)
		stats.cooldown = float(stats.cooldown) * float(spec.cooldown_mult)
		stats.range = float(stats.range) + float(spec.range_add)
		stats.splash = float(stats.splash) * float(spec.splash_mult)
		stats.chain = int(stats.chain) + int(spec.chain_add)
		stats.slow = clampf(float(stats.slow) + float(spec.slow_add), 0.0, 0.85)
		stats.slow_time = float(stats.slow_time) + float(spec.slow_time_add)
		stats.pierce = bool(spec.pierce)
		stats.stun = float(spec.stun)
	# Perki (kumulujące się w obrębie mapy).
	stats.damage = float(stats.damage) * pow(1.12, float(perk_count("damage")))
	stats.cooldown = float(stats.cooldown) / pow(1.10, float(perk_count("rate")))
	stats.range = float(stats.range) * perk_range_mult()
	match str(tower.id):
		"archer":
			stats.damage = float(stats.damage) * pow(1.30, float(perk_count("archer")))
		"cannon":
			stats.damage = float(stats.damage) * pow(1.30, float(perk_count("cannon")))
			stats.splash = float(stats.splash) * pow(1.25, float(perk_count("cannon")))
		"frost":
			stats.damage = float(stats.damage) * pow(1.30, float(perk_count("frost")))
			stats.slow = clampf(float(stats.slow) + 0.12 * float(perk_count("frost")), 0.0, 0.85)
		"bolt":
			stats.damage = float(stats.damage) * pow(1.15, float(perk_count("bolt")))
			stats.chain = mini(int(stats.chain) + perk_count("bolt"), 9)
	stats.crit_chance = 1.0 - pow(0.88, float(perk_count("crit")))
	stats.armored_mult = pow(1.35, float(perk_count("armored")))
	return stats

func _update_towers(dt: float) -> void:
	for tower in towers:
		tower.timer = float(tower.timer) - dt
		if float(tower.timer) > 0.0:
			continue
		var stats := tower_stats(tower)
		var target: Dictionary = {}
		var best_distance := -1.0
		for enemy in enemies:
			if bool(enemy.dead):
				continue
			if bool(enemy.flying) and not bool(stats.can_hit_flying):
				continue
			var enemy_pos := (enemy.node as Node2D).position
			if (tower.position as Vector2).distance_to(enemy_pos) <= float(stats.range) \
					and float(enemy.distance) > best_distance:
				best_distance = float(enemy.distance)
				target = enemy
		if not target.is_empty():
			_fire(tower, target, stats)
			tower.timer = float(stats.cooldown)

func _fire(tower: Dictionary, target: Dictionary, stats: Dictionary) -> void:
	var data: Dictionary = Data.TOWERS[tower.id]
	var from: Vector2 = tower.position + Vector2(0, -float(data.height) * 0.84 + float((tower.node as Node2D).get_meta("sink")))
	_recoil(tower, target)
	_muzzle_flash(from, data.projectile_color)
	sound.play("shoot_" + str(tower.id))
	if int(stats.chain) > 0:
		_lightning_strike(tower, target, stats)
		return
	var node := Node2D.new()
	node.position = from
	node.z_index = 30
	world.add_child(node)
	var head := Sprite2D.new()
	head.texture = glow_texture
	head.modulate = data.projectile_color
	head.scale = Vector2.ONE * (0.42 if tower.id == "cannon" else 0.3)
	node.add_child(head)
	var core := Polygon2D.new()
	core.polygon = _circle_points(7.0 if tower.id == "cannon" else 4.5, 16)
	core.color = Color(0.12, 0.12, 0.14) if tower.id == "cannon" else Color.WHITE
	node.add_child(core)
	var trail := Line2D.new()
	trail.width = 5.0 if tower.id == "cannon" else 3.5
	trail.default_color = Color(data.projectile_color, 0.55)
	trail.antialiased = true
	trail.z_index = -1
	node.add_child(trail)
	projectiles.append({
		"node": node, "trail": trail, "target": target, "from_tower": tower.id,
		"damage": float(stats.damage), "splash": float(stats.splash),
		"slow": float(stats.slow), "slow_time": float(stats.slow_time),
		"pierce": bool(stats.get("pierce", false)),
		"crit_chance": float(stats.get("crit_chance", 0.0)),
		"armored_mult": float(stats.get("armored_mult", 1.0)),
		"speed": 430.0 if tower.id == "cannon" else 560.0,
		"history": [from],
	})

func _recoil(tower: Dictionary, target: Dictionary) -> void:
	var node: Node2D = tower.node
	var sprite: Sprite2D = node.get_meta("sprite")
	var target_pos := (target.node as Node2D).position
	sprite.flip_h = target_pos.x < (tower.position as Vector2).x
	var dir := (target_pos - (tower.position as Vector2)).normalized()
	var height := float(node.get_meta("height"))
	var base_pos := Vector2(0, float(node.get_meta("sprite_base_y")))
	var tween := create_tween()
	tween.tween_property(sprite, "position", base_pos - dir * 7.0, 0.06)
	tween.tween_property(sprite, "position", base_pos, 0.16) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _muzzle_flash(pos: Vector2, color: Color) -> void:
	var flash := Sprite2D.new()
	flash.texture = glow_texture
	flash.modulate = Color(color, 0.9)
	flash.position = pos
	flash.scale = Vector2.ONE * 0.25
	var material := CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	flash.material = material
	fx_layer.add_child(flash)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(flash, "scale", Vector2.ONE * 0.55, 0.12)
	tween.tween_property(flash, "modulate:a", 0.0, 0.14)
	tween.chain().tween_callback(flash.queue_free)

func _update_projectiles(dt: float) -> void:
	for projectile in projectiles.duplicate():
		var target: Dictionary = projectile.target
		var node: Node2D = projectile.node
		if target.is_empty() or bool(target.get("dead", true)):
			node.queue_free()
			projectiles.erase(projectile)
			continue
		var target_pos := (target.node as Node2D).position + Vector2(0, -34)
		var to_target := target_pos - node.position
		var step := float(projectile.speed) * dt
		if to_target.length() <= step + 6.0:
			_projectile_hit(projectile, target, target_pos)
			node.queue_free()
			projectiles.erase(projectile)
			continue
		node.position += to_target.normalized() * step
		var history: Array = projectile.history
		history.push_front(node.position)
		if history.size() > 9:
			history.pop_back()
		var trail: Line2D = projectile.trail
		trail.clear_points()
		for point in history:
			trail.add_point(node.to_local(point))

func _projectile_hit(projectile: Dictionary, target: Dictionary, pos: Vector2) -> void:
	if float(projectile.splash) > 0.0:
		sound.play("explosion")
		_burst(pos, Color(1.0, 0.62, 0.25), 30, 240.0)
		_ring(pos, float(projectile.splash), Color(1.0, 0.7, 0.3, 0.8))
		shake = maxf(shake, 2.5)
		for enemy in enemies.duplicate():
			if bool(enemy.dead) or bool(enemy.flying):
				continue
			if (enemy.node as Node2D).position.distance_to(pos) <= float(projectile.splash):
				damage_enemy(enemy, float(projectile.damage), str(projectile.from_tower),
					false, float(projectile.get("crit_chance", 0.0)),
					float(projectile.get("armored_mult", 1.0)))
	elif float(projectile.slow) > 0.0:
		sound.play("hit")
		_burst(pos, Color(0.6, 0.9, 1.0), 18, 170.0)
		_ring(pos, 44.0, Color(0.6, 0.9, 1.0, 0.85))
		target.slow_timer = float(projectile.slow_time)
		target.slow_factor = float(projectile.slow)
		damage_enemy(target, float(projectile.damage), str(projectile.from_tower),
			false, float(projectile.get("crit_chance", 0.0)),
			float(projectile.get("armored_mult", 1.0)))
	else:
		sound.play("hit")
		_burst(pos, Color(1.0, 0.9, 0.6), 7, 130.0)
		damage_enemy(target, float(projectile.damage), str(projectile.from_tower),
			bool(projectile.get("pierce", false)),
			float(projectile.get("crit_chance", 0.0)),
			float(projectile.get("armored_mult", 1.0)))

func _lightning_strike(tower: Dictionary, first: Dictionary, stats: Dictionary) -> void:
	var data: Dictionary = Data.TOWERS[tower.id]
	var from: Vector2 = tower.position + Vector2(0, -float(data.height) * 0.78)
	var chain: Array[Dictionary] = [first]
	var current := first
	while chain.size() < int(stats.chain):
		var next: Dictionary = {}
		var best := 150.0
		for enemy in enemies:
			if bool(enemy.dead) or enemy in chain:
				continue
			var dist := (enemy.node as Node2D).position.distance_to((current.node as Node2D).position)
			if dist < best:
				best = dist
				next = enemy
		if next.is_empty():
			break
		chain.append(next)
		current = next
	var points := PackedVector2Array([from])
	var damage := float(stats.damage)
	for enemy in chain:
		var end := (enemy.node as Node2D).position + Vector2(0, -40)
		points.append_array(_jagged_points(points[points.size() - 1], end))
		_burst(end, Color(0.8, 0.6, 1.0), 12, 180.0)
		if float(stats.get("stun", 0.0)) > 0.0:
			enemy.stun_timer = maxf(float(enemy.get("stun_timer", 0.0)), float(stats.stun))
		damage_enemy(enemy, damage, "bolt", false,
			float(stats.get("crit_chance", 0.0)),
			float(stats.get("armored_mult", 1.0)))
		damage *= 0.75
	for width_color in [[7.0, Color(0.65, 0.4, 1.0, 0.55)], [3.0, Color(1, 1, 1, 0.95)]]:
		var line := Line2D.new()
		line.points = points
		line.width = float(width_color[0])
		line.default_color = width_color[1]
		line.antialiased = true
		var material := CanvasItemMaterial.new()
		material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		line.material = material
		fx_layer.add_child(line)
		var tween := create_tween()
		tween.tween_property(line, "modulate:a", 0.0, 0.22)
		tween.tween_callback(line.queue_free)

func _jagged_points(a: Vector2, b: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	var segments := 7
	var perpendicular := (b - a).normalized().orthogonal()
	for i in range(1, segments + 1):
		var t := float(i) / float(segments)
		var offset := 0.0 if i == segments else randf_range(-16.0, 16.0)
		points.append(a.lerp(b, t) + perpendicular * offset)
	return points

func damage_enemy(enemy: Dictionary, amount: float, source: String, pierce: bool = false,
		crit_chance: float = 0.0, armored_mult: float = 1.0) -> void:
	if bool(enemy.dead):
		return
	var dealt := amount
	if bool(enemy.armored):
		dealt *= armored_mult
		if source == "archer" and not pierce:
			dealt *= 0.5
	if crit_chance > 0.0 and randf() < crit_chance:
		dealt *= 2.5
	enemy.hp = float(enemy.hp) - dealt
	enemy.flash = 1.0
	_damage_number((enemy.node as Node2D).position + Vector2(0, -float(Data.ENEMIES[enemy.kind].height) - 22.0), dealt)
	var ratio := clampf(float(enemy.hp) / float(enemy.max_hp), 0.0, 1.0)
	var bar: Polygon2D = enemy.bar
	bar.scale.x = ratio
	bar.position.x = -float(enemy.bar_width) * 0.5 * (1.0 - ratio)
	bar.color = Color(0.35, 0.9, 0.35) if ratio > 0.5 else (Color(0.95, 0.8, 0.3) if ratio > 0.25 else Color(0.95, 0.35, 0.3))
	if float(enemy.hp) <= 0.0:
		_kill_enemy(enemy)

func _kill_enemy(enemy: Dictionary) -> void:
	enemy.dead = true
	var reward := int(round(float(enemy.reward) * perk_reward_mult()))
	gold += reward
	sound.play("boss_die" if enemy.kind == "boss" else "enemy_die")
	var node: Node2D = enemy.node
	var pos := node.position
	_burst(pos + Vector2(0, -34), Color(0.65, 0.95, 0.45) if enemy.kind == "slime" else Color(1.0, 0.8, 0.4),
		36 if enemy.kind == "boss" else 20, 240.0 if enemy.kind == "boss" else 180.0)
	if enemy.kind == "boss":
		shake = 8.0
		_ring(pos, 130.0, Color(1.0, 0.85, 0.4, 0.9))
		_show_message("Król Ogrów pokonany! +%d ●" % reward)
	enemies.erase(enemy)
	var sprite: Sprite2D = node.get_meta("sprite")
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(sprite, "scale", sprite.scale * Vector2(1.25, 0.35), 0.28)
	tween.tween_property(node, "modulate:a", 0.0, 0.3)
	tween.chain().tween_callback(node.queue_free)
	_update_hud()

# ------------------------------------------------------------------ animacje i efekty

func _animate_entities(dt: float) -> void:
	for enemy in enemies:
		var node: Node2D = enemy.node
		var sprite: Sprite2D = node.get_meta("sprite")
		var height := float(node.get_meta("height"))
		var dir := path_direction(float(enemy.distance))
		if absf(dir.x) > 0.15:
			sprite.flip_h = dir.x < 0.0
		var walk := time * (7.0 if enemy.kind == "bat" else 5.2) + float(enemy.phase)
		if enemy.kind == "slime":
			var squash := sin(walk * 1.7)
			sprite.scale = Vector2.ONE * float(node.get_meta("base_scale")) * Vector2(1.0 + squash * 0.10, 1.0 - squash * 0.12)
			sprite.position.y = float(node.get_meta("sprite_base_y")) - absf(sin(walk * 1.7)) * 5.0
		elif enemy.kind == "bat":
			sprite.position.y = float(node.get_meta("sprite_base_y")) + sin(walk * 2.4) * 7.0
			sprite.scale = Vector2.ONE * float(node.get_meta("base_scale")) * Vector2(1.0, 1.0 + sin(walk * 2.4) * 0.13)
			sprite.rotation = sin(walk) * 0.08
		else:
			sprite.position.y = float(node.get_meta("sprite_base_y")) - absf(sin(walk)) * 3.5
			sprite.rotation = sin(walk) * 0.045
		enemy.flash = maxf(float(enemy.flash) - dt * 7.0, 0.0)
		var flash := float(enemy.flash)
		var tint := Color(1.0 + flash * 1.6, 1.0 + flash * 1.6, 1.0 + flash * 1.6)
		if float(enemy.get("stun_timer", 0.0)) > 0.0:
			tint = Color(1.35, 1.2, 0.55)
		elif float(enemy.slow_timer) > 0.0:
			tint = Color(0.65, 0.9, 1.25)
		sprite.modulate = tint
	for tower in towers:
		var node: Node2D = tower.node
		if node.has_meta("spec_gem"):
			var gem: Polygon2D = node.get_meta("spec_gem")
			gem.position.y = float(node.get_meta("spec_gem_base_y")) \
				+ sin(time * 2.6 + float(tower.phase)) * 3.0
		if node.has_meta("glow"):
			var glow: Sprite2D = node.get_meta("glow")
			var pulse := 0.88 + sin(time * 3.2 + float(tower.phase)) * 0.16
			glow.scale = Vector2.ONE * pulse
			glow.modulate.a = 0.32 + sin(time * 3.2 + float(tower.phase)) * 0.12

func _burst(pos: Vector2, color: Color, amount: int, speed_value: float) -> void:
	var particles := CPUParticles2D.new()
	particles.position = pos
	particles.amount = amount
	particles.lifetime = 0.55
	particles.one_shot = true
	particles.explosiveness = 0.92
	particles.direction = Vector2(0, -1)
	particles.spread = 180.0
	particles.initial_velocity_min = speed_value * 0.35
	particles.initial_velocity_max = speed_value
	particles.gravity = Vector2(0, 420)
	particles.damping_min = 60.0
	particles.damping_max = 140.0
	particles.scale_amount_min = 0.035
	particles.scale_amount_max = 0.085
	particles.color = color
	particles.texture = glow_texture
	fx_layer.add_child(particles)
	particles.emitting = true
	var tween := create_tween()
	tween.tween_interval(0.85)
	tween.tween_callback(particles.queue_free)

func _ring(pos: Vector2, radius: float, color: Color) -> void:
	var line := Line2D.new()
	line.points = _circle_points(radius)
	line.closed = true
	line.width = 5.0
	line.default_color = color
	line.antialiased = true
	line.position = pos
	line.scale = Vector2.ONE * 0.25
	fx_layer.add_child(line)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(line, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(line, "modulate:a", 0.0, 0.34)
	tween.chain().tween_callback(line.queue_free)

func _damage_number(pos: Vector2, amount: float) -> void:
	if damage_labels > 22:
		return
	damage_labels += 1
	var label := _make_label(str(int(round(amount))), 24 if amount >= 25.0 else 19,
		Color(1.0, 0.82, 0.35) if amount >= 25.0 else Color.WHITE)
	label.position = pos + Vector2(randf_range(-12, 12), 0)
	label.z_index = 50
	fx_layer.add_child(label)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 46.0, 0.65)
	tween.tween_property(label, "modulate:a", 0.0, 0.65).set_delay(0.18)
	tween.chain().tween_callback(func() -> void:
		damage_labels -= 1
		label.queue_free())

# ------------------------------------------------------------------ sterowanie

func _on_card_input(event: InputEvent, id: String) -> void:
	var pressed: bool = (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
		or (event is InputEventScreenTouch and event.pressed)
	if not pressed or game_over or paused or choosing_perk or choosing_spec:
		return
	if gold < int(Data.TOWERS[id].cost):
		sound.play("error")
		_show_message("Za mało złota na: %s." % Data.TOWERS[id].label)
		return
	selected_tower_id = id
	_close_tower_panel()
	_show_message("%s — wskaż miejsce przy drodze." % Data.TOWERS[id].label)
	_refresh_ghost()
	_update_hud()

func _unhandled_input(event: InputEvent) -> void:
	if in_menu or game_over or paused or choosing_spec or choosing_perk:
		return
	if event is InputEventMouseMotion and selected_tower_id != "":
		ghost_pos = _clamp_to_map(event.position)
		_refresh_ghost()
	elif event is InputEventScreenDrag and selected_tower_id != "":
		ghost_pos = _clamp_to_map(event.position)
		_refresh_ghost()
	elif (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
			or (event is InputEventScreenTouch and event.pressed):
		var pos: Vector2 = event.position
		if pos.y > 596:
			return
		if selected_tower_id != "":
			ghost_pos = _clamp_to_map(pos)
			_refresh_ghost()
		else:
			_inspect_at(pos)

func _clamp_to_map(pos: Vector2) -> Vector2:
	return Vector2(clampf(pos.x, 40, 1520), clampf(pos.y, 84, 592))

func _refresh_ghost() -> void:
	if selected_tower_id == "":
		ghost.visible = false
		confirm_bar.visible = false
		return
	var data: Dictionary = Data.TOWERS[selected_tower_id]
	var error := placement_error(ghost_pos)
	ghost_valid = error == ""
	ghost.visible = true
	ghost.position = ghost_pos
	var range_value := float(data.range) * perk_range_mult()
	ghost_range_fill.polygon = _circle_points(range_value)
	ghost_range_edge.points = _circle_points(range_value)
	ghost_range_fill.color = Color(0.55, 1.0, 0.6, 0.10) if ghost_valid else Color(1.0, 0.35, 0.3, 0.12)
	ghost_range_edge.default_color = Color(0.7, 1.0, 0.7, 0.9) if ghost_valid else Color(1.0, 0.4, 0.35, 0.9)
	ghost_sprite.texture = textures[selected_tower_id]
	var height := float(data.height)
	var ghost_scale := height / float(ghost_sprite.texture.get_height())
	var display_width := float(ghost_sprite.texture.get_width()) * ghost_scale
	var sink := _building_sink(selected_tower_id)
	ghost_footprint.points = _ellipse_points(
		Vector2(display_width * 0.52, maxf(14.0, height * 0.135)), 48)
	ghost_footprint.position = Vector2(0, 4)
	ghost_footprint.default_color = Color(0.75, 1.0, 0.75, 0.95) if ghost_valid else Color(1.0, 0.5, 0.45, 0.95)
	ghost_center.color = ghost_footprint.default_color
	ghost_sprite.scale = Vector2.ONE * ghost_scale
	ghost_sprite.position = Vector2(0, -height * 0.5 + sink)
	ghost_sprite.modulate = Color(1, 1, 1, 0.85) if ghost_valid else Color(1, 0.45, 0.4, 0.8)
	confirm_bar.visible = true
	confirm_label.text = "%s: %s" % [data.label, "miejsce jest dobre" if ghost_valid else error.to_lower()]
	confirm_button.text = "POSTAW ● %d" % int(data.cost)
	confirm_button.disabled = not ghost_valid

func _on_confirm_placement() -> void:
	if choosing_perk or selected_tower_id == "" or not ghost_valid:
		return
	var id := selected_tower_id
	if place_tower(id, ghost_pos):
		sound.play("place")
		_show_message("Postawiono: %s." % Data.TOWERS[id].label)
		if gold >= int(Data.TOWERS[id].cost):
			_refresh_ghost()
		else:
			_cancel_placement()
		_update_hud()

func _cancel_placement() -> void:
	selected_tower_id = ""
	ghost.visible = false
	confirm_bar.visible = false
	_update_hud()

func _inspect_at(pos: Vector2) -> void:
	for tower in towers:
		if pos.distance_to(tower.position + Vector2(0, -40)) < 62.0:
			inspected_tower = tower
			_refresh_tower_panel()
			return
	_close_tower_panel()

func _refresh_tower_panel() -> void:
	if inspected_tower.is_empty():
		tower_panel.visible = false
		if inspected_range:
			inspected_range.visible = false
		return
	var data: Dictionary = Data.TOWERS[inspected_tower.id]
	var level := int(inspected_tower.level)
	var stats := tower_stats(inspected_tower)
	var spec: Dictionary = Data.specialization(
		str(inspected_tower.id), str(inspected_tower.get("specialization", "")))
	tower_panel_label.text = "%s poz. %d%s  •  obrażenia %.0f" % [
		data.label, level,
		" • " + str(spec.name) if not spec.is_empty() else "",
		float(stats.damage)]
	if level >= 3:
		upgrade_button.text = "MAKS. POZIOM"
		upgrade_button.disabled = true
	else:
		var cost := _upgrade_cost(inspected_tower)
		upgrade_button.text = ("SPECJALIZACJA ● %d" if level == 2 else "ULEPSZ ● %d") % cost
		upgrade_button.disabled = gold < cost
	sell_button.text = "SPRZEDAJ ● %d" % int(float(inspected_tower.invested) * 0.6)
	tower_panel.visible = true
	_refresh_inspected_range()

func _on_upgrade_pressed() -> void:
	if choosing_perk or inspected_tower.is_empty() or int(inspected_tower.level) >= 3:
		return
	# Poziom 2 → 3 wymaga wyboru specjalizacji (osobny panel).
	if int(inspected_tower.level) == 2:
		_open_spec_panel()
		return
	var cost := _upgrade_cost(inspected_tower)
	if gold < cost:
		sound.play("error")
		return
	gold -= cost
	inspected_tower.invested = int(inspected_tower.invested) + cost
	inspected_tower.level = int(inspected_tower.level) + 1
	sound.play("upgrade")
	var node: Node2D = inspected_tower.node
	_burst(node.position + Vector2(0, -60), Color(1.0, 0.85, 0.4), 28, 210.0)
	_ring(node.position, 62.0, Color(1.0, 0.85, 0.4, 0.9))
	var sprite: Sprite2D = node.get_meta("sprite")
	var base_scale := float(node.get_meta("base_scale"))
	var tween := create_tween()
	tween.tween_property(sprite, "scale", Vector2.ONE * base_scale * 1.14, 0.14)
	tween.tween_property(sprite, "scale", Vector2.ONE * base_scale, 0.22)
	_refresh_tower_panel()
	_update_hud()

func _on_sell_pressed() -> void:
	if inspected_tower.is_empty():
		return
	sound.play("sell")
	gold += int(float(inspected_tower.invested) * 0.6)
	(inspected_tower.node as Node).queue_free()
	towers.erase(inspected_tower)
	_close_tower_panel()
	_update_hud()

func _on_speed_pressed() -> void:
	speed = 2.0 if speed == 1.0 else (3.0 if speed == 2.0 else 1.0)
	speed_button.text = "x%d" % int(speed)

func _on_pause_pressed() -> void:
	if game_over or choosing_perk:
		return
	paused = not paused
	pause_panel.visible = paused

# ------------------------------------------------------------------ demo do screenshotów

func _setup_demo() -> void:
	var args := OS.get_cmdline_user_args()
	if "demo-menu-progress" in args or "demo-menu-locked" in args:
		# Postęp tylko w pamięci na potrzeby screenshotu (bez zapisu).
		save_game._reset_defaults()
		if "demo-menu-progress" in args:
			save_game.record_victory("laka", 13, 240)
			save_game.record_victory("las", 9, 180)
			save_game.record_victory("pustynia", 8, 210)
		select_map("laka")
		_refresh_menu_cards()
		return
	if "demo-menu" in args:
		select_map("las" if "demo-menu-las" in args else "laka")
		return
	if "demo-perk" in args:
		start_game("laka")
		place_tower("archer", Vector2(590, 405), true)
		place_tower("cannon", Vector2(780, 330), true)
		place_tower("frost", Vector2(920, 470), true)
		place_tower("bolt", Vector2(1120, 380), true)
		perk_counts = {"damage": 1}
		_refresh_perk_label()
		wave = 4
		gold = 214
		spawn_enemy("orc", 470.0)
		spawn_enemy("knight", 610.0)
		open_perk_choice(["bolt", "crit", "treasure"])
		_update_hud()
		return
	if "demo-spec" in args:
		start_game("laka")
		place_tower("archer", Vector2(590, 405), true)
		place_tower("cannon", Vector2(780, 330), true)
		place_tower("frost", Vector2(920, 470), true)
		gold = 320
		inspected_tower = towers[0]
		inspected_tower.level = 2
		_open_spec_panel()
		_update_hud()
		return
	if "demo-specs-grid" in args:
		# Wszystkie wieże z obiema specjalizacjami (kontrola w powiększeniu).
		start_game("laka")
		var spots := [
			Vector2(400, 480), Vector2(590, 405), Vector2(780, 330), Vector2(1180, 300),
			Vector2(680, 500), Vector2(920, 470), Vector2(1120, 380), Vector2(1170, 560),
		]
		var ids := ["archer", "archer", "cannon", "cannon", "frost", "frost", "bolt", "bolt"]
		for i in spots.size():
			if place_tower(ids[i], spots[i], true):
				var tower: Dictionary = towers[towers.size() - 1]
				tower.level = 3
				tower.specialization = "A" if i % 2 == 0 else "B"
				_apply_spec_gem(tower)
		_show_message("Specjalizacje: klejnot nad wieżą (A/B).")
		_update_hud()
		return
	if "demo-pustynia" in args or "demo-lodowa" in args:
		var demo_map := "pustynia" if "demo-pustynia" in args else "lodowa"
		start_game(demo_map)
		if demo_map == "pustynia":
			place_tower("archer", Vector2(700, 420), true)
			place_tower("cannon", Vector2(1140, 175), true)
			place_tower("frost", Vector2(880, 360), true)
			place_tower("bolt", Vector2(1050, 470), true)
			wave = 6
			_show_message("Pustynia — droga w kształcie S przy oazie.")
		else:
			place_tower("archer", Vector2(600, 300), true)
			place_tower("cannon", Vector2(1050, 330), true)
			place_tower("frost", Vector2(760, 440), true)
			place_tower("bolt", Vector2(1150, 240), true)
			wave = 7
			_show_message("Lodowa twierdza — mroźny finał kampanii.")
		wave_running = true
		spawn_enemy("slime", 200.0)
		spawn_enemy("bat", 420.0)
		spawn_enemy("orc", 680.0)
		spawn_enemy("knight", 950.0)
		spawn_enemy("orc", 1150.0)
		spawn_enemy("bat", 1300.0)
		for tower in towers:
			tower.timer = 0.05
		_update_hud()
		return
	if "demo-map2-towers" in args:
		start_game("las")
		place_tower("archer", Vector2(620, 300), true)
		place_tower("cannon", Vector2(760, 320), true)
		place_tower("frost", Vector2(1030, 385), true)
		place_tower("bolt", Vector2(1150, 405), true)
		_show_message("Las — wieże przy drodze w kształcie Z.")
		_update_hud()
		return
	if "demo-map2" in args:
		start_game("las")
		place_tower("archer", Vector2(620, 300), true)
		place_tower("cannon", Vector2(760, 320), true)
		place_tower("frost", Vector2(1030, 385), true)
		place_tower("bolt", Vector2(1150, 405), true)
		wave = 5
		wave_running = true
		spawn_enemy("slime", 240.0)
		spawn_enemy("bat", 430.0)
		spawn_enemy("orc", 700.0)
		spawn_enemy("knight", 980.0)
		spawn_enemy("slime", 1120.0)
		spawn_enemy("orc", 1300.0)
		spawn_enemy("bat", 1450.0)
		spawn_enemy("boss", 1580.0)
		for tower in towers:
			tower.timer = 0.05
		_show_message("Fala 5 nadchodzi!")
		_update_hud()
		return
	start_game("laka")
	if "demo-inspect" in args:
		place_tower("archer", Vector2(590, 405), true)
		place_tower("cannon", Vector2(780, 330), true)
		place_tower("frost", Vector2(920, 470), true)
		place_tower("bolt", Vector2(1120, 380), true)
		_inspect_at(Vector2(1120, 340))
		_show_message("Piorun — zasięg zbudowanej wieży.")
		_update_hud()
		return
	if "demo-place" in args:
		place_tower("archer", Vector2(590, 405), true)
		place_tower("frost", Vector2(920, 470), true)
		selected_tower_id = "bolt"
		ghost_pos = Vector2(780, 330)
		_refresh_ghost()
		_show_message("Piorun — wskaż miejsce przy drodze.")
		_update_hud()
		return
	place_tower("archer", Vector2(590, 405), true)
	place_tower("cannon", Vector2(780, 330), true)
	place_tower("frost", Vector2(920, 470), true)
	place_tower("bolt", Vector2(1120, 380), true)
	for i in towers.size():
		towers[i].level = 3
		towers[i].specialization = "A" if i % 2 == 0 else "B"
		_apply_spec_gem(towers[i])
	wave = 4
	wave_running = true
	spawn_enemy("slime", 210.0)
	spawn_enemy("bat", 330.0)
	spawn_enemy("orc", 470.0)
	spawn_enemy("knight", 610.0)
	spawn_enemy("slime", 700.0)
	spawn_enemy("orc", 820.0)
	spawn_enemy("bat", 930.0)
	spawn_enemy("boss", 1040.0)
	for tower in towers:
		tower.timer = 0.05
	_show_message("Fala 4 nadchodzi!")
	_update_hud()

func _save_demo_screenshot() -> void:
	for i in 34:
		await get_tree().process_frame
	var args := OS.get_cmdline_user_args()
	if not ("demo-place" in args) and not ("demo-inspect" in args) \
			and not ("demo-menu" in args) and not ("demo-map2-towers" in args) \
			and not ("demo-menu-progress" in args) and not ("demo-menu-locked" in args) \
			and not ("demo-spec" in args) and not ("demo-specs-grid" in args) \
			and not ("demo-perk" in args) \
			and not ("demo-pustynia" in args) and not ("demo-lodowa" in args):
		for tower in towers:
			if tower.id == "bolt":
				for enemy in enemies:
					if enemy.kind == "boss" and not bool(enemy.dead):
						_lightning_strike(tower, enemy, tower_stats(tower))
		for i in 3:
			await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := "res://screenshot-painted-prototype.png"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shot="):
			path = arg.trim_prefix("shot=")
	image.save_png(path)
	print("DEMO_SHOT_SAVED ", path, " ", image.get_size())
	sound.stop_all()
	get_tree().quit()
