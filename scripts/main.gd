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

const TARGET_MODES := ["pierwszy", "ostatni", "silny", "słaby"]
const SPECIALIZATIONS := {
	"archer": {"A": {"name": "Krytyk", "desc": "zasięg +, obrażenia x1.5, 25% szans na krytyk x2.5"}, "B": {"name": "Jad", "desc": "szybkość ataku +, trucizna 25% obrażeń/s przez 3 s"}},
	"cannon": {"A": {"name": "Ogłusz", "desc": "większy splash, ogłuszenie 0.5 s"}, "B": {"name": "Podpal", "desc": "szybkość ataku +, podpalenie 30% obrażeń/s przez 3 s"}},
	"frost": {"A": {"name": "Zamróź", "desc": "obrażenia x3, dłuższe spowolnienie, 20% szans na zamrożenie 1.2 s"}, "B": {"name": "Piętno", "desc": "zasięg +, obrażenia x2, oznaczenie +25% otrzymywanych obrażeń przez 4 s"}},
	"bolt": {"A": {"name": "Szok", "desc": "łańcuch +3 cele, ogłuszenie 0.35 s"}, "B": {"name": "Zaraza", "desc": "obrażenia x1.8, trucizna 35% obrażeń/s przez 3 s"}}
}
const PERKS := [
	{"id": "power", "name": "Moc", "desc": "obrażenia wszystkich wież +8%"},
	{"id": "range", "name": "Zasięg", "desc": "zasięg wszystkich wież +6%"},
	{"id": "rapid", "name": "Szybkostrzał", "desc": "wieże strzelają o 6% szybciej"},
	{"id": "archers", "name": "Łucznicy", "desc": "łucznicy +18% obrażeń"},
	{"id": "cannons", "name": "Armaty", "desc": "armaty +18% obrażeń"},
	{"id": "frosts", "name": "Mrozy", "desc": "wieże mrozu +25% obrażeń"},
	{"id": "bolts", "name": "Pioruny", "desc": "pioruny +18% obrażeń"},
	{"id": "gold", "name": "Złoto", "desc": "+50 złota od razu"},
	{"id": "heart", "name": "Serce", "desc": "+1 życie"}
]
const FREEZE_DURATION := 2.5
const FREEZE_COOLDOWN := 45.0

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
var save_path := "user://pixel_obrona_save.cfg"
var unlocked_maps := 1
var best_wave := 0
var muted := false
var freeze_cooldown := 0.0
var boss_escaped := false
var perk_active := false
var perk_choices: Array[Dictionary] = []
var buff_damage := 1.0
var buff_range := 1.0
var buff_cooldown := 1.0
var buff_tower: Dictionary = {}
var audio_players: Array[AudioStreamPlayer] = []
var _tone_cache: Dictionary = {}
var hud: CanvasLayer
var top_panel: PanelContainer
var bottom_bar: HBoxContainer
var map_button: Button
var freeze_button: Button
var speed_button: Button
var mute_button: Button
var targeting_button: Button
var spec_a_button: Button
var spec_b_button: Button
var perk_panel: PanelContainer
var perk_buttons: Array[Button] = []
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
	_load_progress()
	if map_index >= unlocked_maps:
		map_index = 0
	_build_audio()
	_build_hud()
	_reset_level()
	get_viewport().size_changed.connect(_layout_hud)
	_layout_hud()
	queue_redraw()

func _exit_tree() -> void:
	for player in audio_players:
		player.stop()
		player.stream = null
		player.free()
	audio_players.clear()
	_tone_cache.clear()

func _process(delta: float) -> void:
	if paused or game_over or perk_active:
		return
	var dt := minf(delta, 0.05) * speed
	_update_abilities(dt)
	_update_spawning(dt)
	_update_enemies(dt)
	_update_healer_support(dt)
	_update_towers(dt)
	_update_projectiles(dt)
	_process_enemy_deaths()
	_update_effects(dt)
	_check_wave_end()
	_update_status()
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
	if selected_tower_index >= 0 and selected_tower_index < placed_towers.size():
		var placed: Dictionary = placed_towers[selected_tower_index]
		var placed_range: float = float(_tower_stats(placed).range)
		draw_circle(placed.position, placed_range, Color(0.95,0.85,0.45,0.06))
		draw_arc(placed.position, placed_range, 0, TAU, 64, Color(0.95,0.85,0.45,0.55), 2.0)
	if not selected_tower.is_empty():
		var p := get_global_mouse_position()
		var preview_range: float = float(selected_tower.range) * buff_range
		draw_circle(p, preview_range, Color(0.5,0.9,0.65,0.07))
		draw_arc(p, preview_range, 0, TAU, 64, Color(0.7,1.0,0.75,0.65), 2.0)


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
	if float(enemy.get("stun_timer", 0.0)) > 0.0:
		draw_arc(p, radius + 6.0, 0.0, TAU, 28, Color("#80e8ff", 0.9), 3.0)
	if float(enemy.get("mark_timer", 0.0)) > 0.0:
		draw_arc(p, radius + 12.0, 0.0, TAU, 28, Color("#c78bd8", 0.9), 3.0)
	var bar_width := radius * 2.2
	var bar := Rect2(p + Vector2(-bar_width * 0.5, -radius * 1.65), Vector2(bar_width, 5))
	draw_rect(bar, Color("#202020"))
	var bar_color := Color("#d65c4e")
	if float(enemy.get("poison_timer", 0.0)) > 0.0:
		bar_color = Color("#f08a3c") if str(enemy.get("poison_kind", "")) == "burn" else Color("#7de35c")
	elif float(enemy.get("stun_timer", 0.0)) > 0.0 or float(enemy.get("slow_timer", 0.0)) > 0.0:
		bar_color = Color("#80e8ff")
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(float(enemy.hp) / maxf(float(enemy.max_hp), 1.0), 0.0, 1.0), bar.size.y)), bar_color)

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

func _load_progress() -> void:
	unlocked_maps = 1
	best_wave = 0
	var config := ConfigFile.new()
	if config.load(save_path) == OK:
		unlocked_maps = clampi(int(config.get_value("progress", "unlocked_maps", 1)), 1, MAPS.size())
		best_wave = maxi(0, int(config.get_value("progress", "best_wave", 0)))

func _save_progress() -> void:
	var config := ConfigFile.new()
	config.set_value("progress", "unlocked_maps", unlocked_maps)
	config.set_value("progress", "best_wave", best_wave)
	config.save(save_path)

func _unlock_next_map() -> void:
	var unlocked_before := unlocked_maps
	unlocked_maps = mini(MAPS.size(), maxi(unlocked_maps, map_index + 2))
	if unlocked_maps != unlocked_before:
		_save_progress()

func _record_best_wave() -> void:
	if wave > best_wave:
		best_wave = wave
		_save_progress()

func _build_audio() -> void:
	for i in range(8):
		var player := AudioStreamPlayer.new()
		player.bus = "Master"
		add_child(player)
		audio_players.append(player)

func _tone_stream(frequency: float, duration: float) -> AudioStreamWAV:
	var key := "%d_%.2f" % [int(frequency), duration]
	if _tone_cache.has(key):
		return _tone_cache[key]
	var sample_rate := 22050
	var frames := int(sample_rate * duration)
	var data := PackedByteArray()
	data.resize(frames)
	for i in range(frames):
		var t := float(i) / sample_rate
		var envelope := 1.0 - float(i) / maxf(float(frames), 1.0)
		var sample := signf(sin(TAU * frequency * t)) * 0.55 + sin(TAU * frequency * t) * 0.45
		data[i] = int(clampf(128.0 + sample * envelope * 90.0, 0.0, 255.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = data
	_tone_cache[key] = stream
	return stream

func _play_tone(frequency: float, duration: float = 0.08, volume_db: float = -16.0) -> void:
	# W trybie headless (CI/testy) dummy driver audio zostawia wiszące
	# obiekty odtwarzania przy zamykaniu, więc tam nie gramy dźwięku.
	if muted or DisplayServer.get_name() == "headless":
		return
	for player in audio_players:
		if not player.playing:
			player.stream = _tone_stream(frequency, duration)
			player.volume_db = volume_db
			player.play()
			return

func _toggle_mute() -> void:
	muted = not muted
	_update_status()
	if not muted:
		_play_tone(660.0, 0.08)

func _cycle_speed() -> void:
	speed = 2.0 if speed == 1.0 else 3.0 if speed == 2.0 else 1.0
	_update_status()
	_play_tone(600.0, 0.05, -20.0)

func _update_abilities(delta: float) -> void:
	freeze_cooldown = maxf(0.0, freeze_cooldown - delta)

func _activate_freeze() -> bool:
	if freeze_cooldown > 0.0 or not wave_running or paused or game_over or perk_active:
		return false
	for i in range(enemies.size()):
		var enemy: Dictionary = enemies[i]
		enemy["stun_timer"] = maxf(float(enemy.get("stun_timer", 0.0)), FREEZE_DURATION)
		enemies[i] = enemy
		effects.append({"position": _path_position(float(enemy.distance), get_viewport_rect().size), "life": 0.35, "max_life": 0.35, "radius": 24.0, "color": Color("#80e8ff")})
	freeze_cooldown = FREEZE_COOLDOWN
	hint_label.text = "Lód! Wrogowie zamrożeni na %.1f s." % FREEZE_DURATION
	_play_tone(200.0, 0.3, -12.0)
	_update_status()
	queue_redraw()
	return true

func _tower_stats(tower: Dictionary) -> Dictionary:
	var tower_id := str(tower.get("id", "archer"))
	return {
		"range": float(tower.get("range", 0.0)) * buff_range,
		"damage": float(tower.get("damage", 0.0)) * buff_damage * float(buff_tower.get(tower_id, 1.0)),
		"cooldown": float(tower.get("cooldown", 1.0)) * buff_cooldown,
		"splash": 58.0 + float(tower.get("splash_bonus", 0.0)),
		"chain_extra": 1 + int(tower.get("chain_bonus", 0)),
		"slow_duration": float(tower.get("slow_duration", 1.8))
	}

func _reset_buffs() -> void:
	buff_damage = 1.0
	buff_range = 1.0
	buff_cooldown = 1.0
	buff_tower = {}

func _apply_perk(perk_id: String) -> void:
	match perk_id:
		"power":
			buff_damage *= 1.08
		"range":
			buff_range *= 1.06
		"rapid":
			buff_cooldown *= 0.94
		"archers":
			buff_tower["archer"] = float(buff_tower.get("archer", 1.0)) * 1.18
		"cannons":
			buff_tower["cannon"] = float(buff_tower.get("cannon", 1.0)) * 1.18
		"frosts":
			buff_tower["frost"] = float(buff_tower.get("frost", 1.0)) * 1.25
		"bolts":
			buff_tower["bolt"] = float(buff_tower.get("bolt", 1.0)) * 1.18
		"gold":
			gold += 50
		"heart":
			lives += 1
	_update_status()

func _offer_perks() -> void:
	var pool: Array = PERKS.duplicate()
	pool.shuffle()
	perk_choices.clear()
	for i in range(mini(3, pool.size())):
		perk_choices.append(pool[i])
	perk_active = true
	for i in range(perk_buttons.size()):
		if i < perk_choices.size():
			perk_buttons[i].text = "%s\n%s" % [perk_choices[i].name, perk_choices[i].desc]
			perk_buttons[i].visible = true
		else:
			perk_buttons[i].visible = false
	if perk_panel:
		perk_panel.visible = true
		_layout_hud()
	_play_tone(660.0, 0.12)

func _choose_perk(index: int) -> bool:
	if not perk_active or index < 0 or index >= perk_choices.size():
		return false
	var perk: Dictionary = perk_choices[index]
	_apply_perk(str(perk.id))
	perk_active = false
	perk_choices.clear()
	if perk_panel:
		perk_panel.visible = false
	hint_label.text = "Wzmocnienie: %s." % perk.name
	_play_tone(760.0, 0.1)
	_update_status()
	if selected_tower_index >= 0:
		_refresh_tower_action_panel()
	queue_redraw()
	return true

func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	hud.add_child(root)

	top_panel = PanelContainer.new()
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
	map_button = _make_float_button("MAPA",Vector2(90,44))
	map_button.pressed.connect(_next_map)
	root.add_child(map_button)
	freeze_button = _make_float_button("LÓD",Vector2(90,44))
	freeze_button.pressed.connect(_activate_freeze)
	root.add_child(freeze_button)
	speed_button = _make_float_button("x1",Vector2(58,44))
	speed_button.pressed.connect(_cycle_speed)
	root.add_child(speed_button)
	mute_button = _make_float_button("DŹWIĘK",Vector2(96,44))
	mute_button.pressed.connect(_toggle_mute)
	root.add_child(mute_button)
	map_label = Label.new()
	map_label.add_theme_font_size_override("font_size",15)
	map_label.add_theme_color_override("font_color",Color("#fff3d6"))
	root.add_child(map_label)

	bottom_bar = HBoxContainer.new()
	var bottom := bottom_bar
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
	tower_action_panel.custom_minimum_size = Vector2(300, 0)
	tower_action_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	tower_action_panel.add_theme_stylebox_override("panel", _glass_style())
	root.add_child(tower_action_panel)
	var tower_actions := VBoxContainer.new()
	tower_actions.add_theme_constant_override("separation", 7)
	tower_action_panel.add_child(tower_actions)
	tower_info_label = Label.new()
	tower_info_label.custom_minimum_size = Vector2(268, 0)
	tower_info_label.add_theme_font_size_override("font_size", 14)
	tower_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tower_info_label.add_theme_color_override("font_color", Color("#fff3d6"))
	tower_actions.add_child(tower_info_label)
	targeting_button = _make_float_button("CEL: PIERWSZY", Vector2(268, 40))
	targeting_button.pressed.connect(_on_cycle_targeting)
	tower_actions.add_child(targeting_button)
	upgrade_button = _make_float_button("ULEPSZ", Vector2(268, 44))
	upgrade_button.pressed.connect(_on_upgrade_selected_tower)
	tower_actions.add_child(upgrade_button)
	spec_a_button = _make_float_button("A", Vector2(268, 52))
	spec_a_button.pressed.connect(_on_specialize.bind("A"))
	tower_actions.add_child(spec_a_button)
	spec_b_button = _make_float_button("B", Vector2(268, 52))
	spec_b_button.pressed.connect(_on_specialize.bind("B"))
	tower_actions.add_child(spec_b_button)
	sell_button = _make_float_button("SPRZEDAJ", Vector2(268, 44))
	sell_button.pressed.connect(_on_sell_selected_tower)
	tower_actions.add_child(sell_button)

	perk_panel = PanelContainer.new()
	perk_panel.visible = false
	perk_panel.custom_minimum_size = Vector2(420, 0)
	perk_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	perk_panel.add_theme_stylebox_override("panel", _glass_style())
	root.add_child(perk_panel)
	var perk_content := VBoxContainer.new()
	perk_content.add_theme_constant_override("separation", 10)
	perk_panel.add_child(perk_content)
	var perk_title := Label.new()
	perk_title.text = "WYBIERZ WZMOCNIENIE WIEŻ"
	perk_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	perk_title.add_theme_font_size_override("font_size", 20)
	perk_title.add_theme_color_override("font_color", Color("#fff0c8"))
	perk_content.add_child(perk_title)
	for i in range(3):
		var perk_button := _make_float_button("", Vector2(388, 72))
		perk_button.pressed.connect(_choose_perk.bind(i))
		perk_content.add_child(perk_button)
		perk_buttons.append(perk_button)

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
	button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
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
	var size := get_viewport_rect().size
	top_panel.position = Vector2(16,12)
	pause_button.position = Vector2(size.x-70,12)
	mute_button.position = Vector2(size.x-176,14)
	speed_button.position = Vector2(size.x-244,14)
	freeze_button.position = Vector2(size.x-344,14)
	map_button.position = Vector2(size.x-444,14)
	map_label.position = Vector2(maxf(440.0, size.x-600.0),25)
	bottom_bar.position = Vector2(0,size.y-78)
	bottom_bar.size = Vector2(size.x,66)
	hint_label.position = Vector2(20,size.y-112)
	if end_panel:
		end_panel.position = (size - end_panel.size) * 0.5
	if perk_panel:
		perk_panel.reset_size()
		perk_panel.position = (size - perk_panel.get_combined_minimum_size()) * 0.5
	if tower_action_panel and tower_action_panel.visible:
		_position_tower_action_panel()

func _early_call_bonus() -> int:
	return 6 + int(floor(float(wave) * 1.5))

func _update_status() -> void:
	if status_label:
		status_label.text = "♥ %d   ◈ %d zł   FALA %d/%d   REKORD %d" % [lives,gold,wave,_wave_limit(),best_wave]
	if map_label:
		map_label.text = "%s (%d/%d)" % [MAPS[map_index].name, map_index + 1, unlocked_maps]
	if wave_button:
		if not wave_running:
			wave_button.text = "FALA %d" % (wave+1)
			wave_button.disabled = game_over or wave >= _wave_limit()
		elif spawn_queue.is_empty() and wave < _wave_limit():
			wave_button.text = "WEZWIJ +%d" % _early_call_bonus()
			wave_button.disabled = game_over
		else:
			wave_button.text = "W TRAKCIE"
			wave_button.disabled = true
	if freeze_button:
		freeze_button.text = "LÓD %d" % int(ceil(freeze_cooldown)) if freeze_cooldown > 0.0 else "LÓD"
		freeze_button.disabled = freeze_cooldown > 0.0 or not wave_running or game_over
	if speed_button:
		speed_button.text = "x%d" % int(speed)
	if mute_button:
		mute_button.text = "CISZA" if muted else "DŹWIĘK"

func _select_tower(data: Dictionary) -> void:
	if game_over or paused or perk_active:
		return
	selected_tower = data
	_hide_tower_action_panel()
	hint_label.text = "Wybrano %s — dotknij wolnego miejsca poza drogą" % data.label
	for i in range(tower_buttons.size()):
		tower_buttons[i].modulate = Color("#f1d48b") if TOWER_TYPES[i].id == data.id else Color.WHITE
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if paused or game_over or perk_active:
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
				if i == selected_tower_index and tower_action_panel.visible:
					_cycle_target_mode(i)
				else:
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
	placed_towers.append({"position":point,"color":selected_tower.color,"id":selected_tower.id,"range":selected_tower.range,"damage":selected_tower.damage,"cooldown":selected_tower.cooldown,"timer":0.2,"level":1,"invested":selected_tower.cost,"target_mode":0,"specialization":""})
	hint_label.text = "%s postawiony." % selected_tower.label
	_play_tone(440.0, 0.08)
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
	var tower_id := str(tower.get("id", "archer"))
	var tower_names := {"archer":"ŁUCZNIK", "cannon":"ARMATA", "frost":"MRÓZ", "bolt":"PIORUN"}
	var title: String = tower_names.get(tower_id, "WIEŻA")
	var specialization := str(tower.get("specialization", ""))
	if specialization != "" and SPECIALIZATIONS.has(tower_id):
		title += " • " + str(SPECIALIZATIONS[tower_id][specialization].name)
	var stats := _tower_stats(tower)
	var mode := int(tower.get("target_mode", 0)) % TARGET_MODES.size()
	tower_info_label.text = "%s  •  POZIOM %d/3\nObrażenia: %.1f   |   Zasięg: %.0f\nCel: %s" % [title, level, float(stats.damage), float(stats.range), TARGET_MODES[mode]]
	if targeting_button:
		targeting_button.text = "CEL: %s" % TARGET_MODES[mode].to_upper()
	if level == 2 and SPECIALIZATIONS.has(tower_id):
		upgrade_button.visible = false
		spec_a_button.visible = true
		spec_b_button.visible = true
		spec_a_button.text = "A: %s • %d zł\n%s" % [SPECIALIZATIONS[tower_id]["A"].name, upgrade_cost, SPECIALIZATIONS[tower_id]["A"].desc]
		spec_b_button.text = "B: %s • %d zł\n%s" % [SPECIALIZATIONS[tower_id]["B"].name, upgrade_cost, SPECIALIZATIONS[tower_id]["B"].desc]
		spec_a_button.disabled = gold < upgrade_cost
		spec_b_button.disabled = gold < upgrade_cost
	else:
		upgrade_button.visible = true
		spec_a_button.visible = false
		spec_b_button.visible = false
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

func _on_specialize(branch: String) -> void:
	if _upgrade_tower_at(selected_tower_index, branch):
		_refresh_tower_action_panel()
		_position_tower_action_panel()
		var tower: Dictionary = placed_towers[selected_tower_index]
		hint_label.text = "Specjalizacja: %s." % SPECIALIZATIONS[str(tower.id)][branch].name
	else:
		_refresh_tower_action_panel()

func _cycle_target_mode(index: int) -> int:
	if index < 0 or index >= placed_towers.size():
		return 0
	var tower: Dictionary = placed_towers[index]
	tower["target_mode"] = (int(tower.get("target_mode", 0)) + 1) % TARGET_MODES.size()
	placed_towers[index] = tower
	if selected_tower_index == index and tower_action_panel and tower_action_panel.visible:
		_refresh_tower_action_panel()
	hint_label.text = "Tryb celowania: %s." % TARGET_MODES[int(tower.target_mode)]
	_play_tone(600.0, 0.04, -20.0)
	return int(tower.target_mode)

func _on_cycle_targeting() -> void:
	_cycle_target_mode(selected_tower_index)

func _on_sell_selected_tower() -> void:
	var refund := _sell_tower_at(selected_tower_index)
	_hide_tower_action_panel()
	hint_label.text = "Sprzedano wieżę. Zwrot: %d zł." % refund
	_play_tone(500.0, 0.07)

func _upgrade_tower_at(index: int, specialization: String = "") -> bool:
	if index < 0 or index >= placed_towers.size():
		return false
	var tower: Dictionary = placed_towers[index]
	var level: int = int(tower.get("level", 1))
	if level >= 3:
		return false
	if level == 2 and specialization != "A" and specialization != "B":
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
	if level == 2:
		tower["specialization"] = specialization
		_apply_specialization(tower, specialization)
	placed_towers[index] = tower
	_play_tone(660.0, 0.1)
	_update_status()
	if selected_tower_index == index and tower_action_panel and tower_action_panel.visible:
		_refresh_tower_action_panel()
	queue_redraw()
	return true

func _apply_specialization(tower: Dictionary, branch: String) -> void:
	# Wartości przeliczone ze skali HTML (zasięgi ~40 px) na skalę Godota (~140 jedn.).
	match str(tower.get("id", "")):
		"archer":
			if branch == "A":
				tower["range"] = float(tower.range) + 28.0
				tower["damage"] = float(tower.damage) * 1.5
			else:
				tower["cooldown"] = float(tower.cooldown) * 0.6
		"cannon":
			if branch == "A":
				tower["splash_bonus"] = 35.0
			else:
				tower["cooldown"] = float(tower.cooldown) * 0.65
		"frost":
			if branch == "A":
				tower["damage"] = float(tower.damage) * 3.0
				tower["slow_duration"] = 3.3
			else:
				tower["range"] = float(tower.range) + 42.0
				tower["damage"] = float(tower.damage) * 2.0
		"bolt":
			if branch == "A":
				tower["chain_bonus"] = 3
			else:
				tower["damage"] = float(tower.damage) * 1.8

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
	if game_over or paused or perk_active or wave >= _wave_limit():
		return
	if wave_running and not spawn_queue.is_empty():
		return
	var early := wave_running
	if early:
		var bonus := _early_call_bonus()
		gold += bonus
		hint_label.text = "Wczesne wezwanie fali! Bonus: %d zł" % bonus
		_play_tone(700.0, 0.1)
	wave += 1
	_record_best_wave()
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
	if not early:
		hint_label.text = "Nadciąga fala %d!" % wave
		_play_tone(520.0, 0.09)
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
	enemies.append({"kind":kind,"hp":hp,"max_hp":hp,"distance":0.0,"speed":move_speed,"slow_timer":0.0,"stun_timer":0.0,"poison_timer":0.0,"poison_dps":0.0,"poison_kind":"","mark_timer":0.0,"reward":reward,"color":color,"radius":radius})
	spawn_timer = 0.78 if kind != "orc" else 1.05
	_update_status()

func _update_enemies(delta: float) -> void:
	var size := get_viewport_rect().size
	var total := _path_total(size)
	for i in range(enemies.size()-1,-1,-1):
		var enemy: Dictionary = enemies[i]
		enemy.slow_timer = maxf(float(enemy.get("slow_timer",0.0))-delta,0.0)
		enemy["stun_timer"] = maxf(float(enemy.get("stun_timer",0.0))-delta,0.0)
		enemy["mark_timer"] = maxf(float(enemy.get("mark_timer",0.0))-delta,0.0)
		if float(enemy.get("poison_timer",0.0)) > 0.0:
			enemy["poison_timer"] = maxf(float(enemy.poison_timer)-delta,0.0)
			enemy.hp = float(enemy.hp) - float(enemy.get("poison_dps",0.0)) * delta
		var speed_factor := 0.0 if float(enemy.stun_timer) > 0.0 else 0.48 if enemy.slow_timer > 0.0 else 1.0
		if float(enemy.hp) > 0.0:
			enemy.distance += enemy.speed * speed_factor * delta
		if float(enemy.hp) > 0.0 and enemy.distance >= total:
			enemies.remove_at(i)
			if enemy.kind == "boss":
				boss_escaped = true
				lives -= 3
				hint_label.text = "Boss uciekł! Mapa nie jest ukończona."
			else:
				lives -= 1
				hint_label.text = "Przeciwnik przedarł się przez obronę!"
			_play_tone(90.0, 0.2, -10.0)
			if lives <= 0:
				lives = 0
				game_over = true
				_record_best_wave()
				_show_end(false)
			_update_status()
		else:
			enemies[i] = enemy

func _is_better_target(candidate: Dictionary, current: Dictionary, mode: int) -> bool:
	match mode:
		1:
			return float(candidate.distance) < float(current.distance)
		2:
			return float(candidate.hp) > float(current.hp)
		3:
			return float(candidate.hp) < float(current.hp)
		_:
			return float(candidate.distance) > float(current.distance)

func _pick_target(tower: Dictionary, size: Vector2) -> int:
	var stats := _tower_stats(tower)
	var mode := int(tower.get("target_mode", 0)) % TARGET_MODES.size()
	var target_index := -1
	for j in range(enemies.size()):
		var enemy: Dictionary = enemies[j]
		if float(enemy.hp) <= 0.0:
			continue
		var p := _path_position(enemy.distance, size)
		if p.distance_to(tower.position) > float(stats.range):
			continue
		if target_index < 0 or _is_better_target(enemy, enemies[target_index], mode):
			target_index = j
	return target_index

func _update_towers(delta: float) -> void:
	var size := get_viewport_rect().size
	for i in range(placed_towers.size()):
		var tower: Dictionary = placed_towers[i]
		tower.timer -= delta
		if tower.timer <= 0:
			var target_index := _pick_target(tower, size)
			if target_index >= 0:
				var target: Dictionary = enemies[target_index]
				var stats := _tower_stats(tower)
				projectiles.append({"position":tower.position,"target":target,"speed":390.0,"damage":float(stats.damage),"color":tower.color,"radius":5.0,"tower_id":tower.id,"specialization":str(tower.get("specialization","")),"splash":float(stats.splash),"chain_extra":int(stats.chain_extra),"slow_duration":float(stats.slow_duration)})
				tower.timer = float(stats.cooldown)
				var frequencies := {"archer": 700.0, "cannon": 130.0, "frost": 950.0, "bolt": 320.0}
				_play_tone(float(frequencies.get(str(tower.id), 500.0)), 0.05, -24.0)
		placed_towers[i] = tower

func _damage_enemy(enemy: Dictionary, amount: float) -> float:
	var dealt := amount * (1.25 if float(enemy.get("mark_timer", 0.0)) > 0.0 else 1.0)
	enemy.hp = float(enemy.hp) - dealt
	return dealt

func _apply_poison(enemy: Dictionary, dps: float, kind: String) -> void:
	enemy["poison_timer"] = 3.0
	enemy["poison_dps"] = maxf(float(enemy.get("poison_dps", 0.0)), dps)
	enemy["poison_kind"] = kind

func _apply_stun(enemy: Dictionary, duration: float) -> void:
	enemy["stun_timer"] = maxf(float(enemy.get("stun_timer", 0.0)), duration)

func _apply_hit_effects(enemy: Dictionary, shot: Dictionary, dealt_damage: float) -> void:
	var tower_id := str(shot.get("tower_id", ""))
	var branch := str(shot.get("specialization", ""))
	if tower_id == "archer" and branch == "B":
		_apply_poison(enemy, dealt_damage * 0.25, "poison")
	elif tower_id == "cannon" and branch == "A":
		_apply_stun(enemy, 0.5)
	elif tower_id == "cannon" and branch == "B":
		_apply_poison(enemy, dealt_damage * 0.30, "burn")
	elif tower_id == "frost":
		enemy.slow_timer = maxf(float(enemy.get("slow_timer", 0.0)), float(shot.get("slow_duration", 1.8)))
		if branch == "A" and randf() < 0.20:
			_apply_stun(enemy, 1.2)
		elif branch == "B":
			enemy["mark_timer"] = 4.0
	elif tower_id == "bolt" and branch == "A":
		_apply_stun(enemy, 0.35)
	elif tower_id == "bolt" and branch == "B":
		_apply_poison(enemy, dealt_damage * 0.35, "poison")

func _hit_enemy(enemy: Dictionary, shot: Dictionary, amount: float) -> void:
	var dealt := _damage_enemy(enemy, amount)
	_apply_hit_effects(enemy, shot, dealt)

func _apply_projectile_hit(shot: Dictionary, target: Dictionary, target_pos: Vector2) -> void:
	var damage := float(shot.damage)
	if str(shot.get("tower_id", "")) == "archer" and str(shot.get("specialization", "")) == "A" and randf() < 0.25:
		damage *= 2.5
		effects.append({"position": target_pos, "life": 0.3, "max_life": 0.3, "radius": 20.0, "color": Color("#f4c542")})
	_hit_enemy(target, shot, damage)
	var size := get_viewport_rect().size
	if str(shot.get("tower_id", "")) == "cannon":
		for nearby in enemies:
			if nearby != target and float(nearby.hp) > 0.0 and _path_position(nearby.distance, size).distance_to(target_pos) <= float(shot.get("splash", 58.0)):
				_hit_enemy(nearby, shot, damage * 0.55)
	elif str(shot.get("tower_id", "")) == "bolt":
		var hit: Array[Dictionary] = [target]
		var current_pos := target_pos
		var chain_damage := damage
		for step_index in range(int(shot.get("chain_extra", 1))):
			var next_enemy: Dictionary = {}
			var best_distance := 82.0
			for nearby in enemies:
				if hit.has(nearby) or float(nearby.hp) <= 0.0:
					continue
				var distance := _path_position(nearby.distance, size).distance_to(current_pos)
				if distance <= best_distance:
					best_distance = distance
					next_enemy = nearby
			if next_enemy.is_empty():
				break
			chain_damage *= 0.65
			_hit_enemy(next_enemy, shot, chain_damage)
			hit.append(next_enemy)
			current_pos = _path_position(next_enemy.distance, size)
			effects.append({"position": current_pos, "life": 0.2, "max_life": 0.2, "radius": 12.0, "color": Color("#ffd54f")})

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
			_apply_projectile_hit(shot, target, target_pos)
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
					"stun_timer":0.0,
					"poison_timer":0.0,
					"poison_dps":0.0,
					"poison_kind":"",
					"mark_timer":0.0,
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
	if wave_running and spawn_queue.is_empty() and enemies.is_empty() and not game_over:
		wave_running = false
		var bonus := 12 + wave*2
		gold += bonus
		_record_best_wave()
		hint_label.text = "Fala odparta! Bonus: %d zł" % bonus
		_play_tone(660.0, 0.12)
		_update_status()
		if wave >= _wave_limit():
			game_over = true
			_show_end(not boss_escaped and lives > 0)
		elif wave % 2 == 0:
			_offer_perks()

func _wave_limit() -> int:
	return 8 + map_index * 2

func _show_end(victory: bool) -> void:
	if victory:
		_unlock_next_map()
		_play_tone(880.0, 0.4, -12.0)
	else:
		_play_tone(80.0, 0.5, -10.0)
	_record_best_wave()
	end_label.text = "ZWYCIĘSTWO!" if victory else "KONIEC GRY"
	end_button.text = "NASTĘPNA MAPA" if victory and map_index + 1 < unlocked_maps else "ZAGRAJ PONOWNIE"
	end_panel.visible = true
	end_panel.size = Vector2(360,190)
	end_panel.position = (get_viewport_rect().size-end_panel.size)*0.5
	if victory:
		hint_label.text = "Udało się obronić krainę! Rekord fali: %d" % best_wave
	elif boss_escaped:
		hint_label.text = "Boss uciekł — mapa nie została ukończona. Rekord fali: %d" % best_wave
	else:
		hint_label.text = "Twoja baza została zdobyta. Rekord fali: %d" % best_wave
	_update_status()

func _on_end_button() -> void:
	end_panel.visible = false
	if end_label.text == "ZWYCIĘSTWO!" and map_index + 1 < unlocked_maps:
		map_index += 1
	_reset_level()

func _toggle_pause() -> void:
	paused = not paused
	pause_button.text = "▶" if paused else "Ⅱ"
	hint_label.text = "Gra wstrzymana." if paused else "Obrona trwa."
	get_tree().paused = false

func _next_map() -> void:
	if unlocked_maps <= 1:
		hint_label.text = "Kolejna mapa jest zablokowana — ukończ najpierw %s." % MAPS[map_index].name
		_play_tone(160.0, 0.1, -16.0)
		return
	map_index = (map_index + 1) % unlocked_maps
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
	paused = false
	if pause_button:
		pause_button.text = "Ⅱ"
	freeze_cooldown = 0.0
	boss_escaped = false
	perk_active = false
	perk_choices.clear()
	if perk_panel:
		perk_panel.visible = false
	_reset_buffs()
	end_panel.visible = false
	selected_tower = {}
	for button in tower_buttons:
		button.modulate = Color.WHITE
	_update_status()
	hint_label.text = "Mapa: %s. Wybierz wieżę i rozpocznij falę." % MAPS[map_index].name
	queue_redraw()
