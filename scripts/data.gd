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

## Fale drugiej mapy „Las”: 10 fal, trudniejsze typy wcześniej
## (Ork już w fali 2, Rycerz w fali 4), więcej wrogów na falę.
## Droga w kształcie Z jest dłuższa niż na Łące, więc wieże mają
## więcej czasu na strzał — kompensuje to szybszy wzrost HP (18%).
const WAVES_LAS := [
	[["slime", 9], ["bat", 2]],
	[["slime", 8], ["bat", 6], ["orc", 1]],
	[["slime", 8], ["bat", 5], ["orc", 4]],
	[["bat", 8], ["orc", 5], ["knight", 1]],
	[["slime", 12], ["orc", 6], ["knight", 2]],
	[["bat", 10], ["orc", 7], ["knight", 3]],
	[["slime", 10], ["bat", 6], ["orc", 8], ["knight", 3]],
	[["orc", 10], ["knight", 6], ["bat", 6]],
	[["bat", 14], ["knight", 7], ["orc", 9]],
	[["orc", 10], ["bat", 10], ["knight", 6], ["boss", 1]],
]

## Dane map: tło, trasa wrogów (punkty środkowe namalowanej drogi),
## pozycja zamku, przeszkody (elipsy: środek, promienie, komunikat),
## ekonomia startowa i fale. Logika gry czyta tylko te dane,
## bez warunków per mapa.
const MAPS := {
	"laka": {
		"label": "Łąka",
		"difficulty": "Łatwa",
		"description": "Słoneczna polana i kręta droga do zamku. Dobra na początek.",
		"texture": "res://assets/painted/map_laka.png",
		"castle_pos": Vector2(1356, 352),
		"path": [
			Vector2(-40, 405), Vector2(290, 405), Vector2(415, 382), Vector2(520, 315),
			Vector2(625, 238), Vector2(750, 196), Vector2(875, 202), Vector2(965, 272),
			Vector2(1018, 375), Vector2(1065, 462), Vector2(1185, 490), Vector2(1265, 448),
			Vector2(1292, 362), Vector2(1318, 322),
		],
		"obstacles": [
			{"center": Vector2(398, 140), "radii": Vector2(150, 92), "error": "Tu jest staw"},
		],
		"start_gold": START_GOLD,
		"start_lives": START_LIVES,
		"hp_growth": WAVE_HP_GROWTH,
		"waves": WAVES,
	},
	"las": {
		"label": "Las",
		"difficulty": "Trudna",
		"description": "Mroczny las o zmierzchu. Droga w kształcie Z i silniejsze fale.",
		"texture": "res://assets/painted/map_las.png",
		"castle_pos": Vector2(1410, 452),
		"path": [
			Vector2(-40, 172), Vector2(220, 170), Vector2(450, 178), Vector2(680, 170),
			Vector2(830, 178), Vector2(905, 200), Vector2(975, 240), Vector2(975, 280),
			Vector2(937, 320), Vector2(895, 365), Vector2(850, 420), Vector2(840, 472),
			Vector2(905, 500), Vector2(1050, 505), Vector2(1200, 500), Vector2(1290, 482),
			Vector2(1348, 466),
		],
		"obstacles": [
			{"center": Vector2(150, 505), "radii": Vector2(175, 145), "error": "Tu jest gęsty las"},
			{"center": Vector2(1455, 135), "radii": Vector2(185, 165), "error": "Tu jest gęsty las"},
			{"center": Vector2(1340, 635), "radii": Vector2(230, 95), "error": "Tu są gęste krzaki"},
		],
		"start_gold": 190,
		"start_lives": START_LIVES,
		"hp_growth": 0.18,
		"waves": WAVES_LAS,
	},
}

## Specjalizacje wież: wybór 1 z 2 przy ulepszeniu na poziom 3.
## Mnożniki/dodatki stosowane w tower_stats() na bazowych statystykach
## poziomu 3. "pierce" = obrażenia ignorują pancerz, "stun" = ogłuszenie
## w sekundach (wróg stoi w miejscu), "gem" = kolor znacznika nad wieżą.
const SPECIALIZATIONS := {
	"archer": {
		"A": {
			"name": "Szybki Łuk",
			"desc": "Strzela o 55% szybciej.\nŚwietny przeciw rojom słabych wrogów.",
			"damage_mult": 1.0, "cooldown_mult": 0.65, "range_add": 0.0,
			"splash_mult": 1.0, "chain_add": 0, "slow_add": 0.0,
			"slow_time_add": 0.0, "pierce": false, "stun": 0.0,
			"gem": Color(0.45, 0.95, 0.45),
		},
		"B": {
			"name": "Przebijający Strzał",
			"desc": "Zasięg +35, obrażenia +35% i przebija\npancerz Rycerzy oraz Króla Ogrów.",
			"damage_mult": 1.35, "cooldown_mult": 1.0, "range_add": 35.0,
			"splash_mult": 1.0, "chain_add": 0, "slow_add": 0.0,
			"slow_time_add": 0.0, "pierce": true, "stun": 0.0,
			"gem": Color(1.0, 0.75, 0.3),
		},
	},
	"cannon": {
		"A": {
			"name": "Wielki Wybuch",
			"desc": "Wybuch o 45% większy,\nobrażenia +10%. Kosi zbite grupy.",
			"damage_mult": 1.1, "cooldown_mult": 1.0, "range_add": 0.0,
			"splash_mult": 1.45, "chain_add": 0, "slow_add": 0.0,
			"slow_time_add": 0.0, "pierce": false, "stun": 0.0,
			"gem": Color(1.0, 0.5, 0.25),
		},
		"B": {
			"name": "Ciężkie Pociski",
			"desc": "Obrażenia +70%, ale strzela\nnieco wolniej. Na twardych wrogów.",
			"damage_mult": 1.7, "cooldown_mult": 1.15, "range_add": 0.0,
			"splash_mult": 1.0, "chain_add": 0, "slow_add": 0.0,
			"slow_time_add": 0.0, "pierce": false, "stun": 0.0,
			"gem": Color(0.95, 0.3, 0.3),
		},
	},
	"frost": {
		"A": {
			"name": "Głęboki Mróz",
			"desc": "Spowolnienie 45% → 65%\ni trwa dłużej (1,6 s → 2,6 s).",
			"damage_mult": 1.0, "cooldown_mult": 1.0, "range_add": 0.0,
			"splash_mult": 1.0, "chain_add": 0, "slow_add": 0.20,
			"slow_time_add": 1.0, "pierce": false, "stun": 0.0,
			"gem": Color(0.4, 0.75, 1.0),
		},
		"B": {
			"name": "Lodowe Odłamki",
			"desc": "Obrażenia x2,6 i zasięg +30.\nMróz zaczyna naprawdę ranić.",
			"damage_mult": 2.6, "cooldown_mult": 1.0, "range_add": 30.0,
			"splash_mult": 1.0, "chain_add": 0, "slow_add": 0.0,
			"slow_time_add": 0.4, "pierce": false, "stun": 0.0,
			"gem": Color(0.75, 0.95, 1.0),
		},
	},
	"bolt": {
		"A": {
			"name": "Burza",
			"desc": "Błyskawica przeskakuje na 6 celów\nzamiast 3. Idealna na roje.",
			"damage_mult": 1.0, "cooldown_mult": 1.0, "range_add": 0.0,
			"splash_mult": 1.0, "chain_add": 3, "slow_add": 0.0,
			"slow_time_add": 0.0, "pierce": false, "stun": 0.0,
			"gem": Color(0.8, 0.55, 1.0),
		},
		"B": {
			"name": "Ogłuszający Grom",
			"desc": "Obrażenia +45%, a trafieni wrogowie\nstoją ogłuszeni przez 0,45 s.",
			"damage_mult": 1.45, "cooldown_mult": 1.0, "range_add": 0.0,
			"splash_mult": 1.0, "chain_add": 0, "slow_add": 0.0,
			"slow_time_add": 0.0, "pierce": false, "stun": 0.45,
			"gem": Color(1.0, 0.9, 0.4),
		},
	},
}

static func specialization(tower_id: String, branch: String) -> Dictionary:
	if SPECIALIZATIONS.has(tower_id) and SPECIALIZATIONS[tower_id].has(branch):
		return SPECIALIZATIONS[tower_id][branch]
	return {}

static func map_ids() -> Array:
	return MAPS.keys()

static func wave_count(map_id: String = "laka") -> int:
	return (MAPS[map_id].waves as Array).size()

static func wave_hp_multiplier(wave_number: int, map_id: String = "laka") -> float:
	var growth := float(MAPS[map_id].hp_growth)
	return 1.0 + float(maxi(wave_number - 1, 0)) * growth

static func wave_queue(wave_number: int, map_id: String = "laka") -> Array:
	var queue: Array = []
	var waves: Array = MAPS[map_id].waves
	if wave_number < 1 or wave_number > waves.size():
		return queue
	for group in waves[wave_number - 1]:
		for i in int(group[1]):
			queue.append(str(group[0]))
	return queue

static func wave_total_hp(wave_number: int, map_id: String = "laka") -> float:
	var total := 0.0
	for kind in wave_queue(wave_number, map_id):
		total += float(ENEMIES[kind].hp)
	return total * wave_hp_multiplier(wave_number, map_id)
