extends Node

## Centralized AudioManager for real/cinematic audio:
## - Music bus (tension/suspense & boss themes with smooth fade)
## - Ambience bus (continuous wind/cavern loops with subtle dungeon reverb)
## - SFX bus (pooled players for sword slashes, impacts, explosions, footsteps)

const SETTINGS_PATH := "user://settings.cfg"
const SFX_POOL_SIZE := 12

var _music_player: AudioStreamPlayer
var _ambience_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_index: int = 0

var music_volume: float = 0.85
var sfx_volume: float = 1.0

func _ready() -> void:
	_setup_players()
	_load_volumes()

func _setup_players() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = &"Music"
	_music_player.finished.connect(func(): _music_player.play())
	add_child(_music_player)

	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.bus = &"Ambience"
	_ambience_player.finished.connect(func(): _ambience_player.play())
	add_child(_ambience_player)

	for i in range(SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_sfx_pool.append(p)

func play_music(stream: AudioStream, fade_sec: float = 1.0) -> void:
	if stream == null:
		return
	if _music_player.stream == stream and _music_player.playing:
		return
	_music_player.stream = stream
	_music_player.volume_db = -30.0
	_music_player.play()
	var tw := create_tween()
	tw.tween_property(_music_player, "volume_db", linear_to_db(maxf(music_volume, 0.001)), fade_sec)

func play_ambience(stream: AudioStream, fade_sec: float = 1.5) -> void:
	if stream == null:
		return
	if _ambience_player.stream == stream and _ambience_player.playing:
		return
	_ambience_player.stream = stream
	_ambience_player.volume_db = -32.0
	_ambience_player.play()
	var tw := create_tween()
	tw.tween_property(_ambience_player, "volume_db", -6.0, fade_sec)

func play_sfx(stream: AudioStream, pitch_jitter: float = 0.08, volume_db: float = 0.0) -> void:
	if stream == null:
		return
	var p := _sfx_pool[_sfx_index]
	_sfx_index = (_sfx_index + 1) % SFX_POOL_SIZE
	p.stream = stream
	p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	p.volume_db = volume_db
	p.play()

func play_sfx_path(res_path: String, pitch_jitter: float = 0.08, volume_db: float = 0.0) -> void:
	if ResourceLoader.exists(res_path):
		play_sfx(load(res_path) as AudioStream, pitch_jitter, volume_db)

func set_music_volume(linear: float) -> void:
	music_volume = clampf(linear, 0.0, 1.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(&"Music"), linear_to_db(maxf(music_volume, 0.0001)))
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Music"), music_volume <= 0.01)
	_save_volumes()

func set_sfx_volume(linear: float) -> void:
	sfx_volume = clampf(linear, 0.0, 1.0)
	var db := linear_to_db(maxf(sfx_volume, 0.0001))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(&"SFX"), db)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(&"Ambience"), db - 4.0)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"SFX"), sfx_volume <= 0.01)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Ambience"), sfx_volume <= 0.01)
	_save_volumes()

func _load_volumes() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		music_volume = float(cfg.get_value("audio", "music", 0.85))
		sfx_volume = float(cfg.get_value("audio", "sfx", 1.0))
	set_music_volume(music_volume)
	set_sfx_volume(sfx_volume)

func _save_volumes() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.save(SETTINGS_PATH)
