extends Node2D

## Map 4: The Obsidian Throne — Final confrontation with Malakor.

@onready var hero: BaseHero = $BaseHero
@onready var hud: HUD = $HUD
@onready var boss: BossMalakor = $BossMalakor
@onready var lore_scroll: LoreScroll = $LoreScroll
@onready var portal: PortalGate = $PortalGate

func _ready() -> void:
	hud.bind_hero(hero)
	hud.set_quest("QUEST_MAP4")
	hud.show_banner("MAP4_INTRO", 3.5)
	hud.bind_boss("BOSS_MALAKOR_NAME", boss.health_component)
	boss.boss_defeated.connect(_on_boss_defeated)
	lore_scroll.collected.connect(_on_quest_completed)

	if ResourceLoader.exists("res://assets/audio/ambience/dungeon_catacombs.ogg"):
		AudioManager.play_ambience(load("res://assets/audio/ambience/dungeon_catacombs.ogg"))
	if ResourceLoader.exists("res://assets/audio/music/boss_tension.ogg"):
		AudioManager.play_music(load("res://assets/audio/music/boss_tension.ogg"))
	GameManager.save_checkpoint(scene_file_path, hero.global_position)

func _on_quest_completed() -> void:
	var reward := WeaponData.create_weapon("dawnbreaker", "WPN_GODSLAYER", 26.0, 0.16)
	hud.complete_quest(reward)

func _on_boss_defeated() -> void:
	hud.show_banner("UI_VICTORY_TITLE", 4.0)
	portal.activate()
