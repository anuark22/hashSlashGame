extends Node2D

## Map 3: The Iron Bastion (under storm & rain).

@onready var hero: BaseHero = $BaseHero
@onready var hud: HUD = $HUD
@onready var boss: BossIgnis = $BossIgnis
@onready var lore_scroll: LoreScroll = $LoreScroll
@onready var portal: PortalGate = $PortalGate

func _ready() -> void:
	hud.bind_hero(hero)
	hud.show_banner("MAP3_INTRO", 3.5)
	hud.bind_boss("BOSS_IGNIS_NAME", boss.health_component)
	boss.boss_defeated.connect(_on_boss_defeated)
	lore_scroll.collected.connect(func(): hud.show_banner("UI_LORE_FOUND", 2.5))

	if ResourceLoader.exists("res://assets/audio/ambience/rain_bastion.ogg"):
		AudioManager.play_ambience(load("res://assets/audio/ambience/rain_bastion.ogg"))
	if ResourceLoader.exists("res://assets/audio/music/boss_tension.ogg"):
		AudioManager.play_music(load("res://assets/audio/music/boss_tension.ogg"))

func _on_boss_defeated() -> void:
	hud.show_banner("UI_DEMO_CLEAR", 5.0)
	portal.activate()
