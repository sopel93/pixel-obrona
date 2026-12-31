class_name GameData
extends RefCounted

## Dane balansu prototypu „malowane fantasy” (mapa Łąka).
## Trzymane osobno od logiki, żeby symulator i gra używały tych samych liczb.
##
## Wnioski z symulacji Łąki (2026-12-28) zastosowane tutaj:
## - brak ściany HP na falach 3–4: mnożnik HP rośnie gładko o 16% na falę,
##   a Ork i Rycerz debiutują osobno;
## - Piorun wzmocniony z 14 do 18 obrażeń;
## - sami Łucznicy nie są optymalni: Rycerz i Boss mają pancerz tnący
##   obrażenia Łucznika o połowę, a Armata nie trafia latających Nietoperzy,
##   więc skład wież ma znaczenie.

const START_GOLD := 160
const START_LIVES := 15
const SPAWN_INTERVAL := 0.85
const WAVE_HP_GROWTH := 0.16

const TOWERS := {
	"archer": {
		"label": "Łucznik", "role": "szybki, daleki zasięg", "cost": 45,
		"damage": 9.0, "cooldown": 0.6, "range": 165.0,
		"splash": 0.0, "chain": 0, "slow": 0.0, "slow_time": 0.0,
		"can_hit_flying": true, "height": 122.0,
		"texture": "res://assets/painted/tower_archer.png",
		"projectile_color": Color(1.0, 0.92, 0.65),
	},
	"cannon": {
		"label": "Armata", "role": "obrażenia obszarowe", "cost": 85,
		"damage": 30.0, "cooldown": 1.5, "range": 145.0,
		"splash": 68.0, "chain": 0, "slow": 0.0, "slow_time": 0.0,
		"can_hit_flying": false, "height": 104.0,
		"texture": "res://assets/painted/tower_cannon.png",
		"projectile_color": Color(0.16, 0.16, 0.18),
	},
	"frost": {
		"label": "Mróz", "role": "spowalnia wrogów", "cost": 65,
		"damage": 6.0, "cooldown": 0.8, "range": 150.0,
		"splash": 0.0, "chain": 0, "slow": 0.45, "slow_time": 1.6,
		"can_hit_flying": true, "height": 116.0,
		"texture": "res://assets/painted/tower_frost.png",
		"projectile_color": Color(0.55, 0.9, 1.0),
	},
	"bolt": {
		"label": "Piorun", "role": "łańcuch błyskawic", "cost": 105,
		"damage": 18.0, "cooldown": 1.1, "range": 155.0,
		"splash": 0.0, "chain": 3, "slow": 0.0, "slow_time": 0.0,
		"can_hit_flying": true, "height": 116.0,
		"texture": "res://assets/painted/tower_bolt.png",
		"projectile_color": Color(0.85, 0.6, 1.0),
	},
}

const ENEMIES := {
	"slime": {
		"label": "Szlam", "hp": 34.0, "speed": 47.0, "reward": 6,
		"height": 56.0, "flying": false, "armored": false, "lives": 1,
		"texture": "res://assets/painted/enemy_slime.png",
	},
	"bat": {
		"label": "Nietoperz", "hp": 24.0, "speed": 70.0, "reward": 7,
		"height": 52.0, "flying": true, "armored": false, "lives": 1,
		"texture": "res://assets/painted/enemy_bat.png",
	},
	"orc": {
		"label": "Ork", "hp": 105.0, "speed": 35.0, "reward": 12,
		"height": 88.0, "flying": false, "armored": false, "lives": 1,
		"texture": "res://assets/painted/enemy_orc.png",
	},
	"knight": {
		"label": "Rycerz", "hp": 185.0, "speed": 37.0, "reward": 16,
		"height": 94.0, "flying": false, "armored": true, "lives": 2,
		"texture": "res://assets/painted/enemy_knight.png",
	},
	"boss": {
		"label": "Król Ogrów", "hp": 950.0, "speed": 25.0, "reward": 140,
		"height": 152.0, "flying": false, "armored": true, "lives": 5,
		"texture": "res://assets/painted/enemy_boss.png",
	},
}

## Skład fal: lista par [rodzaj, liczba] w kolejności pojawiania się.
const WAVES := [
	[["slime", 7]],
	[["slime", 8], ["bat", 4]],
	[["slime", 8], ["bat", 3], ["orc", 2]],
	[["slime", 6], ["bat", 5], ["orc", 4]],
	[["bat", 8], ["orc", 5], ["knight", 1]],
	[["slime", 10], ["orc", 6], ["knight", 2]],
	[["bat", 8], ["orc", 7], ["knight", 3]],
	[["orc", 6], ["bat", 6], ["knight", 3], ["boss", 1]],
]

static func wave_hp_multiplier(wave_number: int) -> float:
	return 1.0 + float(maxi(wave_number - 1, 0)) * WAVE_HP_GROWTH

static func wave_queue(wave_number: int) -> Array:
	var queue: Array = []
	if wave_number < 1 or wave_number > WAVES.size():
		return queue
	for group in WAVES[wave_number - 1]:
		for i in int(group[1]):
			queue.append(str(group[0]))
	return queue

static func wave_total_hp(wave_number: int) -> float:
	var total := 0.0
	for kind in wave_queue(wave_number):
		total += float(ENEMIES[kind].hp)
	return total * wave_hp_multiplier(wave_number)
