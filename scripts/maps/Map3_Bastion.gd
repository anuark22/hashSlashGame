extends Node2D

## Map 3: The Iron Bastion (under storm & rain).
## Features storm rain ambience, side quest for Ignisbane (+18 ATK),
## and Boss 3: General Ignis, Hand of Malakor.

@onready var hero: BaseHero = $BaseHero
@onready var hud: HUD = $HUD
@onready var boss: BossIgnis = $BossIgnis
@onready var lore_scroll: LoreScroll = $LoreScroll
@onready var portal: PortalGate = $PortalGate

func _ready() -> void:
	hud.bind_hero(hero)
	hud.set_quest("QUEST_MAP3")
	hud.show_banner("MAP3_INTRO", 3.5)
	hud.bind_boss("BOSS_IGNIS_NAME", boss.health_component)
	boss.boss_defeated.connect(_on_boss_defeated)
	lore_scroll.collected.connect(_on_quest_completed)

	if ResourceLoader.exists("res://assets/audio/ambience/rain_bastion.ogg"):
		AudioManager.play_ambience(load("res://assets/audio/ambience/rain_bastion.ogg"))
	if ResourceLoader.exists("res://assets/audio/music/boss_tension.ogg"):
		AudioManager.play_music(load("res://assets/audio/music/boss_tension.ogg"))
	GameManager.save_checkpoint(scene_file_path, hero.global_position)

func _on_quest_completed() -> void:
	var reward := WeaponData.create_weapon("ignisbane", "WPN_IGNISBANE", 18.0, 0.12)
	hud.complete_quest(reward)

func _on_boss_defeated() -> void:
	hud.show_banner("UI_PORTAL_OPEN", 4.0)
	portal.activate()
	hud.show_boon_choices()
