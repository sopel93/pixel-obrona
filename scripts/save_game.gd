class_name SaveGame
extends RefCounted

## Zapis postępu i ustawień w user://progress.cfg (ConfigFile).
## Ten sam package i keystore = zapis przeżywa aktualizację APK.
## Uszkodzony plik lub złe typy wartości nie wywalają gry:
## wszystko wraca do wartości domyślnych.

const Data := preload("res://scripts/data.gd")
const DEFAULT_PATH := "user://progress.cfg"

var path := DEFAULT_PATH
## map_id -> {"completed": bool, "stars": int, "best_score": int}
var maps: Dictionary = {}
var muted := false
var start_speed := 1.0

func _init(save_path: String = DEFAULT_PATH) -> void:
	path = save_path
	_reset_defaults()

func _reset_defaults() -> void:
	maps.clear()
	for map_id in Data.map_ids():
		maps[map_id] = {"completed": false, "stars": 0, "best_score": 0}
	muted = false
	start_speed = 1.0

func load_progress() -> void:
	_reset_defaults()
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return  # brak pliku albo uszkodzony: gramy od zera
	for map_id in Data.map_ids():
		var section: String = "map_" + str(map_id)
		maps[map_id] = {
			"completed": _as_bool(config.get_value(section, "completed", false)),
			"stars": clampi(_as_int(config.get_value(section, "stars", 0)), 0, 3),
			"best_score": maxi(_as_int(config.get_value(section, "best_score", 0)), 0),
		}
	muted = _as_bool(config.get_value("settings", "muted", false))
	var speed_value := _as_float(config.get_value("settings", "start_speed", 1.0))
	start_speed = speed_value if speed_value in [1.0, 2.0, 3.0] else 1.0

func save_progress() -> Error:
	var config := ConfigFile.new()
	for map_id in Data.map_ids():
		var section: String = "map_" + str(map_id)
		config.set_value(section, "completed", bool(maps[map_id].completed))
		config.set_value(section, "stars", int(maps[map_id].stars))
		config.set_value(section, "best_score", int(maps[map_id].best_score))
	config.set_value("settings", "muted", muted)
	config.set_value("settings", "start_speed", start_speed)
	return config.save(path)

## Gwiazdki za zwycięstwo wg pozostałych żyć (start: 15).
static func stars_for_lives(lives_left: int) -> int:
	if lives_left >= 12:
		return 3
	if lives_left >= 7:
		return 2
	if lives_left >= 1:
		return 1
	return 0

static func score_for(lives_left: int, gold_left: int) -> int:
	return maxi(lives_left, 0) * 100 + maxi(gold_left, 0)

## Zapisuje wynik zwycięstwa; zwraca true, jeśli odblokowano nową mapę.
func record_victory(map_id: String, lives_left: int, gold_left: int) -> Dictionary:
	var was_unlocked := {}
	for id in Data.map_ids():
		was_unlocked[id] = is_unlocked(id)
	var entry: Dictionary = maps.get(map_id, {"completed": false, "stars": 0, "best_score": 0})
	var stars := stars_for_lives(lives_left)
	var score := score_for(lives_left, gold_left)
	entry.completed = true
	entry.stars = maxi(int(entry.stars), stars)
	entry.best_score = maxi(int(entry.best_score), score)
	maps[map_id] = entry
	var newly_unlocked: Array = []
	for id in Data.map_ids():
		if is_unlocked(id) and not bool(was_unlocked[id]):
			newly_unlocked.append(id)
	return {"stars": stars, "score": score, "newly_unlocked": newly_unlocked}

func is_completed(map_id: String) -> bool:
	return bool(maps.get(map_id, {}).get("completed", false))

func stars(map_id: String) -> int:
	return int(maps.get(map_id, {}).get("stars", 0))

func best_score(map_id: String) -> int:
	return int(maps.get(map_id, {}).get("best_score", 0))

## Mapy odblokowują się po kolei w kolejności z Data.MAPS:
## pierwsza zawsze dostępna, każda następna po ukończeniu poprzedniej
## (cel i nagroda, a trudniejsza mapa nie przytłacza na początku).
func is_unlocked(map_id: String) -> bool:
	var ids := Data.map_ids()
	var index := ids.find(map_id)
	if index < 0:
		return false
	if index == 0:
		return true
	return is_completed(str(ids[index - 1]))

func unlock_hint(map_id: String) -> String:
	if is_unlocked(map_id):
		return ""
	return str(Data.MAPS.get(map_id, {}).get("unlock_hint", ""))

static func _as_bool(value: Variant) -> bool:
	return value if value is bool else false

static func _as_int(value: Variant) -> int:
	if value is int:
		return value
	if value is float:
		return int(value)
	return 0

static func _as_float(value: Variant) -> float:
	if value is float or value is int:
		return float(value)
	return 1.0
