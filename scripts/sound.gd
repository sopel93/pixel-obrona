class_name SoundManager
extends Node

## Dźwięk gry: proceduralne WAV-y z assets/audio (tools/generate_sounds.py).
## Pula odtwarzaczy + throttle per typ dźwięku, żeby przy wielu wieżach
## naraz nie było trzasków ani zagłuszania: limit jednoczesnych głosów,
## minimalny odstęp między powtórkami tego samego efektu i lekka
## losowa zmiana tonu strzałów (mniej mechanicznego powtarzania).

const MAX_VOICES := 10
const MAX_PER_SOUND := 3

## id -> [plik, głośność dB, minimalny odstęp s]
const SOUNDS := {
	"shoot_archer": ["res://assets/audio/shoot_archer.wav", -4.0, 0.07],
	"shoot_cannon": ["res://assets/audio/shoot_cannon.wav", -2.0, 0.12],
	"explosion": ["res://assets/audio/explosion.wav", -3.0, 0.12],
	"shoot_frost": ["res://assets/audio/shoot_frost.wav", -5.0, 0.09],
	"shoot_bolt": ["res://assets/audio/shoot_bolt.wav", -3.0, 0.12],
	"hit": ["res://assets/audio/hit.wav", -6.0, 0.09],
	"enemy_die": ["res://assets/audio/enemy_die.wav", -4.0, 0.08],
	"boss_die": ["res://assets/audio/boss_die.wav", 0.0, 0.5],
	"leak": ["res://assets/audio/leak.wav", -1.0, 0.3],
	"place": ["res://assets/audio/place.wav", -2.0, 0.08],
	"upgrade": ["res://assets/audio/upgrade.wav", -2.0, 0.15],
	"spec_choose": ["res://assets/audio/spec_choose.wav", -2.0, 0.2],
	"sell": ["res://assets/audio/sell.wav", -3.0, 0.1],
	"wave_start": ["res://assets/audio/wave_start.wav", -2.0, 0.5],
	"victory": ["res://assets/audio/victory.wav", 0.0, 1.0],
	"defeat": ["res://assets/audio/defeat.wav", -1.0, 1.0],
	"ui_click": ["res://assets/audio/ui_click.wav", -4.0, 0.04],
	"error": ["res://assets/audio/error.wav", -3.0, 0.15],
}
const MUSIC_PATH := "res://assets/audio/music_loop.wav"
const MUSIC_VOLUME_DB := -6.0

var muted := false
var music_started := false
var streams: Dictionary = {}
var players: Array[AudioStreamPlayer] = []
var music_player: AudioStreamPlayer
var _last_played: Dictionary = {}
var _active: Dictionary = {}
var _clock := 0.0
## W headless dummy-driver audio nigdy nie zwalnia odtwarzania
## (wycieki przy wyjściu w CI), więc tam tylko logika, bez play().
var _headless := DisplayServer.get_name() == "headless"

func _ready() -> void:
	for id in SOUNDS:
		streams[id] = load(SOUNDS[id][0])
	for i in MAX_VOICES:
		var player := AudioStreamPlayer.new()
		player.set_meta("sound_id", "")
		player.finished.connect(_on_player_finished.bind(player))
		add_child(player)
		players.append(player)
	music_player = AudioStreamPlayer.new()
	var music: AudioStreamWAV = load(MUSIC_PATH)
	if music:
		music.loop_mode = AudioStreamWAV.LOOP_FORWARD
		music.loop_begin = 0
		music.loop_end = int(music.get_length() * music.mix_rate)
	music_player.stream = music
	music_player.volume_db = MUSIC_VOLUME_DB
	add_child(music_player)

func _process(delta: float) -> void:
	_clock += delta

func _exit_tree() -> void:
	for player in players:
		player.stop()
		player.stream = null
	if music_player:
		music_player.stop()
		music_player.stream = null
	streams.clear()

func play(id: String) -> bool:
	if muted or not streams.has(id) or streams[id] == null:
		return false
	var min_gap := float(SOUNDS[id][2])
	if _clock - float(_last_played.get(id, -10.0)) < min_gap:
		return false
	if int(_active.get(id, 0)) >= MAX_PER_SOUND:
		return false
	if _headless:
		_last_played[id] = _clock
		return true
	for player in players:
		if not player.playing:
			player.stream = streams[id]
			# Im więcej głosów naraz, tym ciszej każdy (bez przesterowania).
			var busy := 0
			for other in players:
				if other.playing:
					busy += 1
			player.volume_db = float(SOUNDS[id][1]) - float(busy) * 1.2
			player.pitch_scale = randf_range(0.94, 1.06) if id.begins_with("shoot_") or id == "hit" or id == "enemy_die" else 1.0
			player.set_meta("sound_id", id)
			player.play()
			_last_played[id] = _clock
			_active[id] = int(_active.get(id, 0)) + 1
			return true
	return false

func _on_player_finished(player: AudioStreamPlayer) -> void:
	var id := str(player.get_meta("sound_id", ""))
	if id != "":
		_active[id] = maxi(int(_active.get(id, 1)) - 1, 0)
		player.set_meta("sound_id", "")

func stop_all() -> void:
	for player in players:
		player.stop()
	if music_player:
		music_player.stop()

func start_music() -> void:
	music_started = true
	if not _headless and music_player and not music_player.playing:
		music_player.play()

func set_muted(value: bool) -> void:
	muted = value
	AudioServer.set_bus_mute(0, value)

func active_voice_count() -> int:
	var count := 0
	for player in players:
		if player.playing:
			count += 1
	return count
