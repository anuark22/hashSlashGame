class_name BossRush
extends Node2D

## 10-Boss Gauntlet Mode: battle every boss back-to-back with Boon choices & heals between fights.

const BOSS_SCENES := [
	["res://scenes/enemies/BossVorlag.tscn", "BOSS_VORLAG_NAME", "vorlag"],
	["res://scenes/enemies/FantasyBoss.tscn", "BOSS_MORWEN_NAME", "morwen"],
	["res://scenes/enemies/BossVaelen.tscn", "BOSS_VAELEN_NAME", "vaelen"],
	["res://scenes/enemies/FantasyBoss.tscn", "BOSS_KORGATH_NAME", "korgath"],
	["res://scenes/enemies/FantasyBoss.tscn", "BOSS_THORNMAW_NAME", "thornmaw"],
	["res://scenes/enemies/FantasyBoss.tscn", "BOSS_CHRONOSHUSK_NAME", "chronoshusk"],
	["res://scenes/enemies/FantasyBoss.tscn", "BOSS_GORGAR_NAME", "gorgar"],
	["res://scenes/enemies/BossIgnis.tscn", "BOSS_IGNIS_NAME", "ignis"],
	["res://scenes/enemies/FantasyBoss.tscn", "BOSS_VESPERA_NAME", "vespera"],
	["res://scenes/enemies/BossMalakor.tscn", "BOSS_MALAKOR_NAME", "malakor"]
]

@onready var hero: BaseHero = $BaseHero
@onready var hud: HUD = $HUD

var _index: int = 0
var _current_boss: Node2D = null

func _ready() -> void:
	GameManager.game_mode = "boss_rush"
	GameManager.reset_run_stats()
	hud.bind_hero(hero)
	var is_es := TranslationServer.get_locale().begins_with("es")
	hud.show_raw_banner("BOSS RUSH — 1/%d" % BOSS_SCENES.size(), 2.5)
	if ResourceLoader.exists("res://assets/audio/music/boss_battle_a.ogg"):
		AudioManager.play_music(load("res://assets/audio/music/boss_battle_a.ogg"), 1.0)
	elif ResourceLoader.exists("res://assets/audio/music/boss_tension.ogg"):
		AudioManager.play_music(load("res://assets/audio/music/boss_tension.ogg"), 1.0)
	if hero != null:
		var cam := hero.get_node_or_null("Camera2D") as Camera2D
		if cam != null:
			cam.limit_left = -420
			cam.limit_right = 420
			cam.limit_top = -280
			cam.limit_bottom = 280
	get_tree().create_timer(1.4).timeout.connect(_spawn_next_boss)

func _spawn_next_boss() -> void:
	if not is_inside_tree():
		return
	if _index >= BOSS_SCENES.size():
		var elapsed := GameManager.get_run_elapsed_sec()
		if GameManager.best_boss_rush_sec == 0 or elapsed < GameManager.best_boss_rush_sec:
			GameManager.best_boss_rush_sec = elapsed
			GameManager._save_data()
		get_tree().change_scene_to_file("res://scenes/ui/VictoryScreen.tscn")
		return

	var entry: Array = BOSS_SCENES[_index]
	var packed := load(String(entry[0])) as PackedScene
	if packed == null:
		_index += 1
		_spawn_next_boss()
		return
	var b := packed.instantiate() as Node2D
	b.position = Vector2(210.0, 0.0)
	if b is FantasyBoss:
		(b as FantasyBoss).boss_name_key = String(entry[1])
		(b as FantasyBoss).base_max_hp = 380.0 + float(_index) * 85.0
	add_child(b)
	_current_boss = b
	if b.has_method("awaken"):
		b.awaken()
	if _index == 6 and ResourceLoader.exists("res://assets/audio/music/boss_epic_colossal.ogg"):
		AudioManager.play_music(load("res://assets/audio/music/boss_epic_colossal.ogg"), 1.2)
	AudioManager.play_sfx_path("res://assets/audio/sfx/boss_roar.wav", 0.05, 1.5)
	hud.bind_boss(String(entry[1]), b.get_node("HealthComponent") as HealthComponent)
	hud.show_raw_banner("BOSS RUSH — %d/%d" % [_index + 1, BOSS_SCENES.size()], 2.2)
	b.connect("boss_defeated", _on_boss_slain)

func _on_boss_slain() -> void:
	_index += 1
	if _index < BOSS_SCENES.size():
		if hero != null:
			hero.health_component.heal(hero.health_component.max_hp * 0.40)
		hud.show_boon_choices()
		get_tree().create_timer(1.8).timeout.connect(_spawn_next_boss)
	else:
		get_tree().create_timer(1.4).timeout.connect(_spawn_next_boss)
