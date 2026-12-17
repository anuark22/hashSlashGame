extends Node2D

## Map 2: The Echoing Catacombs.
## Features eerie dungeon ambience, side quest for Soulreaver Edge (+12 ATK),
## and Boss 2: Necromancer Vaelen.

@onready var hero: BaseHero = $BaseHero
@onready var hud: HUD = $HUD
@onready var boss: BossVaelen = $BossVaelen
@onready var lore_scroll: LoreScroll = $LoreScroll
@onready var portal: PortalGate = $PortalGate

func _ready() -> void:
	hud.bind_hero(hero)
	hud.set_quest("QUEST_MAP2")
	hud.show_banner("MAP2_INTRO", 3.5)
	hud.bind_boss("BOSS_VAELEN_NAME", boss.health_component)
	boss.boss_defeated.connect(_on_boss_defeated)
	lore_scroll.collected.connect(_on_quest_completed)

	if ResourceLoader.exists("res://assets/audio/ambience/dungeon_catacombs.ogg"):
		AudioManager.play_ambience(load("res://assets/audio/ambience/dungeon_catacombs.ogg"))
	if ResourceLoader.exists("res://assets/audio/music/boss_tension.ogg"):
		AudioManager.play_music(load("res://assets/audio/music/boss_tension.ogg"))
	GameManager.save_checkpoint(scene_file_path, hero.global_position)

func _on_quest_completed() -> void:
	var reward := WeaponData.create_weapon("soulreaver", "WPN_SOULREAVER", 12.0, 0.08)
	hud.complete_quest(reward)

func _on_boss_defeated() -> void:
	hud.show_banner("UI_PORTAL_OPEN", 4.0)
	portal.activate()
	hud.show_boon_choices()
