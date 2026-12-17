extends Node2D

## Map 1: The Ruins of Oakhaven.
## Features forest + eerie flute ambience, side quest for Ashen Fang (+6 ATK),
## 2 destructible hidden walls with a Lore Scroll, and Boss 1: Vorlag.

@onready var hero: BaseHero = $BaseHero
@onready var hud: HUD = $HUD
@onready var boss: BossVorlag = $BossVorlag
@onready var lore_scroll: LoreScroll = $LoreScroll
@onready var portal: PortalGate = $PortalGate

func _ready() -> void:
	hud.bind_hero(hero)
	hud.set_quest("QUEST_MAP1")
	hud.show_banner("MAP1_INTRO", 3.5)
	hud.bind_boss("BOSS_VORLAG_NAME", boss.health_component)
	boss.boss_defeated.connect(_on_boss_defeated)
	lore_scroll.collected.connect(_on_quest_completed)

	if ResourceLoader.exists("res://assets/audio/ambience/forest_oakhaven.mp3"):
		AudioManager.play_ambience(load("res://assets/audio/ambience/forest_oakhaven.mp3"))
	if ResourceLoader.exists("res://assets/audio/music/forest_flute.ogg"):
		AudioManager.play_music(load("res://assets/audio/music/forest_flute.ogg"))
	GameManager.save_checkpoint(scene_file_path, hero.global_position)

func _on_quest_completed() -> void:
	var reward := WeaponData.create_weapon("ashen_fang", "WPN_ASHEN_FANG", 6.0, 0.05)
	hud.complete_quest(reward)

func _on_boss_defeated() -> void:
	hud.show_banner("UI_PORTAL_OPEN", 4.0)
	portal.activate()
	hud.show_boon_choices()
