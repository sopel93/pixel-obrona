class_name GameData
extends RefCounted

## Dane balansu prototypu „malowane fantasy” (mapa Łąka).
## Trzymane osobno od logiki, żeby symulator i gra używały tych samych liczb.
##
## Balans 0.9.0 (przebudowa po teście Wojtka: „za łatwe, wrogowie
## nie dochodzą nawet do połowy”):
## - zmierzono symulatorem 3 strategie x 4 mapy (tests/sim_balance.gd
##   strategy=good|archers|weak): przed zmianą dobra strategia zabijała
##   wrogów średnio na 39–49% trasy, słaba wygrywała Łąkę 15/15,
##   a sami Łucznicy wygrywali wszystkie mapy;
## - wrogowie szybsi, HP fal wyższe (mnożniki map 1,12/1,24/1,20/1,20
##   i wzrost 17–22% na falę), późne fale Łąki liczniejsze w Rycerzy
##   i Nietoperze; nagrody, bonus fali i Skarb Króla obniżone,
##   ulepszenia droższe (x1,15 kosztu na poziom);
## - Łucznik słabszy (8,5 obrażeń, zasięg 150), Armata/Mróz/Piorun
##   mocniejsze — skład mieszany wygrywa, sami Łucznicy przegrywają;
## - po zmianie: dobra strategia wygrywa mapy z 6/8/6/5 życiami,
##   wrogowie giną średnio na ok. 50% trasy i regularnie przekraczają
##   połowę, słaba strategia przegrywa każdą mapę.
##
const START_GOLD := 170
const START_LIVES := 15
const SPAWN_INTERVAL := 0.85
const WAVE_HP_GROWTH := 0.17

const TOWERS := {
	"archer": {
		"label": "Łucznik", "role": "szybki, daleki zasięg", "cost": 45,
		"damage": 8.5, "cooldown": 0.6, "range": 150.0,
		"splash": 0.0, "chain": 0, "slow": 0.0, "slow_time": 0.0,
		"can_hit_flying": true, "height": 122.0,
		"texture": "res://assets/painted/tower_archer.png",
		"projectile_color": Color(1.0, 0.92, 0.65),
	},
	"cannon": {
		"label": "Armata", "role": "obrażenia obszarowe", "cost": 90,
		"damage": 40.0, "cooldown": 1.5, "range": 150.0,
		"splash": 75.0, "chain": 0, "slow": 0.0, "slow_time": 0.0,
		"can_hit_flying": false, "height": 104.0,
		"texture": "res://assets/painted/tower_cannon.png",
		"projectile_color": Color(0.16, 0.16, 0.18),
	},
	"frost": {
		"label": "Mróz", "role": "spowalnia wrogów", "cost": 65,
		"damage": 9.0, "cooldown": 0.8, "range": 150.0,
		"splash": 0.0, "chain": 0, "slow": 0.45, "slow_time": 1.6,
		"can_hit_flying": true, "height": 116.0,
		"texture": "res://assets/painted/tower_frost.png",
		"projectile_color": Color(0.55, 0.9, 1.0),
	},
	"bolt": {
		"label": "Piorun", "role": "łańcuch błyskawic", "cost": 100,
		"damage": 28.0, "cooldown": 1.0, "range": 155.0,
		"splash": 0.0, "chain": 3, "slow": 0.0, "slow_time": 0.0,
		"can_hit_flying": true, "height": 116.0,
		"texture": "res://assets/painted/tower_bolt.png",
		"projectile_color": Color(0.85, 0.6, 1.0),
	},
}

const ENEMIES := {
	"slime": {
		"label": "Szlam", "hp": 34.0, "speed": 49.0, "reward": 4,
		"height": 56.0, "flying": false, "armored": false, "lives": 1,
		"texture": "res://assets/painted/enemy_slime.png",
	},
	"bat": {
		"label": "Nietoperz", "hp": 24.0, "speed": 74.0, "reward": 5,
		"height": 52.0, "flying": true, "armored": false, "lives": 1,
		"texture": "res://assets/painted/enemy_bat.png",
	},
	"orc": {
		"label": "Ork", "hp": 110.0, "speed": 37.0, "reward": 8,
		"height": 88.0, "flying": false, "armored": false, "lives": 1,
		"texture": "res://assets/painted/enemy_orc.png",
	},
	"knight": {
		"label": "Rycerz", "hp": 190.0, "speed": 39.0, "reward": 10,
		"height": 94.0, "flying": false, "armored": true, "lives": 2,
		"texture": "res://assets/painted/enemy_knight.png",
	},
	"boss": {
		"label": "Król Ogrów", "hp": 975.0, "speed": 25.0, "reward": 130,
		"height": 152.0, "flying": false, "armored": true, "lives": 5,
		"texture": "res://assets/painted/enemy_boss.png",
	},
}

## Skład fal: lista par [rodzaj, liczba] w kolejności pojawiania się.
const WAVES := [
	[["slime", 7]],
	[["slime", 8], ["bat", 4]],
	[["slime", 6], ["bat", 3], ["orc", 2]],
	[["slime", 6], ["bat", 5], ["orc", 3]],
	[["bat", 8], ["orc", 5], ["knight", 1]],
	[["slime", 10], ["orc", 6], ["knight", 2]],
	[["bat", 12], ["orc", 8], ["knight", 5]],
	[["orc", 6], ["bat", 8], ["knight", 4], ["boss", 1]],
]

## Fale drugiej mapy „Las”: 10 fal, trudniejsze typy wcześniej
## (Ork już w fali 2, Rycerz w fali 4), więcej wrogów na falę.
## Droga w kształcie Z jest dłuższa niż na Łące, więc wieże mają
## więcej czasu na strzał — kompensuje to szybszy wzrost HP (18%).
const WAVES_LAS := [
	[["slime", 9], ["bat", 2]],
	[["slime", 8], ["bat", 6], ["orc", 1]],
	[["slime", 8], ["bat", 5], ["orc", 3]],
	[["bat", 8], ["orc", 6], ["knight", 1]],
	[["slime", 12], ["orc", 6], ["knight", 2]],
	[["bat", 10], ["orc", 8], ["knight", 3]],
	[["slime", 10], ["bat", 6], ["orc", 8], ["knight", 3]],
	[["orc", 10], ["knight", 6], ["bat", 6]],
	[["bat", 14], ["knight", 7], ["orc", 10]],
	[["orc", 8], ["bat", 8], ["knight", 5], ["boss", 1]],
]

## Fale trzeciej mapy „Pustynia”: 12 fal. Droga w kształcie S jest
## krótsza niż w Lesie, więc fale są liczniejsze, a HP rośnie o 18,5%
## na falę. Startowe złoto wyższe (220), bo gracz ma już wprawę.
const WAVES_PUSTYNIA := [
	[["slime", 9], ["bat", 2]],
	[["slime", 8], ["bat", 5], ["orc", 1]],
	[["bat", 7], ["orc", 4]],
	[["slime", 8], ["orc", 4], ["knight", 1]],
	[["bat", 9], ["knight", 2], ["orc", 5]],
	[["orc", 7], ["knight", 3], ["slime", 8]],
	[["bat", 12], ["orc", 8], ["knight", 3]],
	[["knight", 7], ["orc", 8], ["bat", 6]],
	[["slime", 14], ["bat", 8], ["knight", 6], ["orc", 6]],
	[["orc", 12], ["knight", 8], ["bat", 8]],
	[["bat", 16], ["knight", 8], ["orc", 10]],
	[["orc", 8], ["bat", 8], ["knight", 6], ["boss", 1]],
]

## Fale czwartej mapy „Lodowa twierdza”: 14 fal, finał kampanii.
## HP rośnie o 19% na falę, Rycerze pojawiają się gęsto od fali 6,
## a boss ma najsilniejszą obstawę. Startowe złoto 250.
const WAVES_LODOWA := [
	[["slime", 8], ["bat", 3]],
	[["slime", 10], ["orc", 1], ["bat", 3]],
	[["bat", 8], ["orc", 4]],
	[["orc", 5], ["knight", 1], ["slime", 8]],
	[["bat", 10], ["knight", 2], ["orc", 5]],
	[["orc", 8], ["knight", 3], ["bat", 6]],
	[["slime", 12], ["knight", 4], ["orc", 7]],
	[["bat", 12], ["orc", 9], ["knight", 4]],
	[["knight", 6], ["orc", 9], ["bat", 6]],
	[["slime", 14], ["bat", 8], ["knight", 6], ["orc", 6]],
	[["orc", 12], ["knight", 7], ["bat", 8]],
	[["bat", 16], ["knight", 8], ["orc", 10]],
	[["knight", 9], ["orc", 12], ["bat", 10]],
	[["orc", 10], ["bat", 10], ["knight", 7], ["boss", 1]],
]

## Dane map: tło, trasa wrogów (punkty środkowe namalowanej drogi),
## pozycja zamku, przeszkody (elipsy: środek, promienie, komunikat),
## ekonomia startowa i fale. Logika gry czyta tylko te dane,
## bez warunków per mapa.
const MAPS := {
	"laka": {
		"label": "Łąka",
		"difficulty": "Łatwa",
		"description": "Słoneczna polana i kręta droga do zamku.",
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
		"hp_mult": 1.12,
		"waves": WAVES,
	},
	"las": {
		"label": "Las",
		"difficulty": "Średnia",
		"description": "Mroczny las o zmierzchu, droga w kształcie Z.",
		"unlock_hint": "Ukończ Łąkę, aby odblokować Las",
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
		"start_gold": 205,
		"start_lives": START_LIVES,
		"hp_growth": 0.22,
		"hp_mult": 1.24,
		"waves": WAVES_LAS,
	},
	"pustynia": {
		"label": "Pustynia",
		"difficulty": "Trudna",
		"description": "Gorące piaski, oaza i droga w kształcie S.",
		"unlock_hint": "Ukończ Las, aby odblokować Pustynię",
		"texture": "res://assets/painted/map_pustynia.png",
		"castle_pos": Vector2(1390, 360),
		"path": [
			Vector2(-40, 452), Vector2(150, 448), Vector2(300, 440), Vector2(400, 425),
			Vector2(480, 385), Vector2(560, 320), Vector2(630, 262), Vector2(720, 228),
			Vector2(820, 212), Vector2(900, 218), Vector2(980, 245), Vector2(1060, 295),
			Vector2(1130, 340), Vector2(1200, 368), Vector2(1280, 370), Vector2(1330, 366),
		],
		"obstacles": [
			{"center": Vector2(300, 185), "radii": Vector2(190, 120), "error": "Tu jest oaza"},
			{"center": Vector2(120, 640), "radii": Vector2(170, 90), "error": "Tu są ruiny"},
			{"center": Vector2(1420, 640), "radii": Vector2(200, 90), "error": "Tu są skały"},
		],
		"start_gold": 270,
		"start_lives": START_LIVES,
		"hp_growth": 0.175,
		"hp_mult": 1.20,
		"waves": WAVES_PUSTYNIA,
	},
	"lodowa": {
		"label": "Lodowa twierdza",
		"difficulty": "Bardzo trudna",
		"description": "Śnieg, zamarznięte jezioro i mroźny finał.",
		"unlock_hint": "Ukończ Pustynię, aby odblokować Lodową twierdzę",
		"texture": "res://assets/painted/map_lodowa.png",
		"castle_pos": Vector2(1380, 400),
		"path": [
			Vector2(-40, 168), Vector2(180, 166), Vector2(350, 164), Vector2(550, 160),
			Vector2(720, 158), Vector2(850, 168), Vector2(950, 195), Vector2(1000, 245),
			Vector2(985, 320), Vector2(930, 395), Vector2(870, 450), Vector2(855, 495),
			Vector2(950, 512), Vector2(1100, 512), Vector2(1220, 500), Vector2(1285, 468),
			Vector2(1320, 438),
		],
		"obstacles": [
			{"center": Vector2(320, 565), "radii": Vector2(260, 140), "error": "Tu jest zamarznięte jezioro"},
			{"center": Vector2(150, 300), "radii": Vector2(160, 110), "error": "Tu są gęste krzaki"},
			{"center": Vector2(1400, 110), "radii": Vector2(220, 130), "error": "Tu jest gęsty las"},
			{"center": Vector2(1330, 625), "radii": Vector2(280, 95), "error": "Tu są gęste krzaki"},
		],
		"start_gold": 265,
		"start_lives": START_LIVES,
		"hp_growth": 0.22,
		"hp_mult": 1.20,
		"waves": WAVES_LODOWA,
	},
}

## Perki: co 2 ukończone fale (nie po ostatniej) gracz wybiera 1 z 3
## losowych wzmocnień. Kumulują się w obrębie mapy, resetują przy
## zmianie mapy i restarcie. Pula bez martwych opcji: każda opcja ma
## realną wartość przez całą grę (procenty, skalowane złoto, krytyki),
## a perki pod typ wieży losują się tylko, gdy gracz ma taką wieżę.
## "requires_tower" = typ wieży wymagany w składzie ("" = zawsze).
## Opis perku "treasure" uzupełnia gra o kwotę zależną od fali.
const PERKS := {
	"damage": {
		"name": "Ostre Groty", "icon": "⚔",
		"desc": "Wszystkie wieże zadają\no 12% więcej obrażeń.",
		"requires_tower": "",
	},
	"rate": {
		"name": "Szybkie Ręce", "icon": "»",
		"desc": "Wszystkie wieże strzelają\no 10% szybciej.",
		"requires_tower": "",
	},
	"range": {
		"name": "Sokole Oko", "icon": "◎",
		"desc": "Zasięg wszystkich wież\nrośnie o 8%.",
		"requires_tower": "",
	},
	"crit": {
		"name": "Szczęśliwy Traf", "icon": "★",
		"desc": "Wieże mają 12% szansy na trafienie\nkrytyczne: obrażenia x2,5.",
		"requires_tower": "",
	},
	"armored": {
		"name": "Łamacz Pancerzy", "icon": "✦",
		"desc": "Obrażenia przeciw Rycerzom\ni Królowi Ogrów +35%.",
		"requires_tower": "",
	},
	"slow_enemies": {
		"name": "Błotniste Drogi", "icon": "≈",
		"desc": "Wrogowie idą o 6% wolniej\nprzez całą resztę mapy.",
		"requires_tower": "",
	},
	"treasure": {
		"name": "Skarb Króla", "icon": "●",
		"desc": "Natychmiastowe złoto oraz\n+10% nagród za wrogów.",
		"requires_tower": "",
	},
	"archer": {
		"name": "Mistrzowie Łuku", "icon": "➶",
		"desc": "Łucznicy zadają\no 30% więcej obrażeń.",
		"requires_tower": "archer",
	},
	"cannon": {
		"name": "Ciężka Artyleria", "icon": "✹",
		"desc": "Armaty: obrażenia +30%,\nwybuch o 25% większy.",
		"requires_tower": "cannon",
	},
	"frost": {
		"name": "Wieczna Zima", "icon": "❄",
		"desc": "Mróz: spowolnienie +12 p.p.\ni obrażenia +30%.",
		"requires_tower": "frost",
	},
	"bolt": {
		"name": "Rozgałęziona Błyskawica", "icon": "ϟ",
		"desc": "Piorun trafia o 1 cel więcej\ni zadaje o 15% więcej obrażeń.",
		"requires_tower": "bolt",
	},
}

## Złoto z perku Skarb Króla rośnie z numerem fali, żeby opcja
## nie traciła wartości w końcówce gry.
static func treasure_gold(wave_number: int) -> int:
	return 15 + 5 * wave_number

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
	var base := float(MAPS[map_id].get("hp_mult", 1.0))
	return base * (1.0 + float(maxi(wave_number - 1, 0)) * growth)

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
