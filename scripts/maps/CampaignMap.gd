class_name CampaignMap
extends Node2D

## Generic 10-Map Campaign controller with real 2400px traversal progression.
## The Boss stays dormant until the player crosses into the Boss Arena (x >= boss_trigger_x).

@export var intro_key: String = "MAP1_INTRO"
@export var quest_key: String = "QUEST_MAP1"
@export var weapon_id: String = "ashen_fang"
@export var weapon_key: String = "WPN_ASHEN_FANG"
@export var weapon_atk: float = 6.0
@export var weapon_crit: float = 0.05
@export var boss_name_key: String = "BOSS_VORLAG_NAME"
@export var boss_lore_key: String = "BOSS_VORLAG_LORE"
@export var boss_trigger_x: float = 1660.0
@export var is_final_map: bool = false
@export var ambience_path: String = "res://assets/audio/ambience/forest_oakhaven.mp3"
@export var music_path: String = "res://assets/audio/music/forest_flute.ogg"

@onready var hero: BaseHero = $BaseHero
@onready var hud: HUD = $HUD
@onready var boss: Node2D = $Boss
@onready var lore_scroll: LoreScroll = $LoreScroll
@onready var portal: PortalGate = $PortalGate

var _boss_triggered: bool = false

func _ready() -> void:
	hud.bind_hero(hero)
	hud.set_quest(quest_key)
	hud.show_banner(intro_key, 3.8)
	boss.boss_defeated.connect(_on_boss_defeated)
	lore_scroll.collected.connect(_on_quest_completed)

	if ResourceLoader.exists(ambience_path):
		AudioManager.play_ambience(load(ambience_path))
	if ResourceLoader.exists(music_path):
		AudioManager.play_music(load(music_path))
	GameManager.save_checkpoint(scene_file_path, hero.global_position)

func _process(_delta: float) -> void:
	if not _boss_triggered and hero != null and boss != null:
		if hero.global_position.x >= boss_trigger_x:
			_boss_triggered = true
			if boss.has_method("awaken"):
				boss.awaken()
			hud.bind_boss(boss_name_key, boss.health_component)
			hud.show_raw_banner("%s\n%s" % [tr(boss_name_key), tr(boss_lore_key)], 4.5)

func _on_quest_completed() -> void:
	var reward := WeaponData.create_weapon(weapon_id, weapon_key, weapon_atk, weapon_crit)
	hud.complete_quest(reward)

func _on_boss_defeated() -> void:
	if is_final_map:
		hud.show_banner("UI_VICTORY_TITLE", 4.5)
	else:
		hud.show_banner("UI_PORTAL_OPEN", 4.0)
		hud.show_boon_choices()
	portal.activate()
