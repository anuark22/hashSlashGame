extends Node2D

## Map 2: The Echoing Catacombs.

@onready var hero: BaseHero = $BaseHero
@onready var hud: HUD = $HUD
@onready var boss: BossVaelen = $BossVaelen
@onready var lore_scroll: LoreScroll = $LoreScroll
@onready var portal: PortalGate = $PortalGate

func _ready() -> void:
	hud.bind_hero(hero)
	hud.show_banner("MAP2_INTRO", 3.5)
	hud.bind_boss("BOSS_VAELEN_NAME", boss.health_component)
	boss.boss_defeated.connect(_on_boss_defeated)
	lore_scroll.collected.connect(func(): hud.show_banner("UI_LORE_FOUND", 2.5))

	if ResourceLoader.exists("res://assets/audio/ambience/wind_oakhaven.ogg"):
		AudioManager.play_ambience(load("res://assets/audio/ambience/wind_oakhaven.ogg"))
	if ResourceLoader.exists("res://assets/audio/music/boss_tension.ogg"):
		AudioManager.play_music(load("res://assets/audio/music/boss_tension.ogg"))

func _on_boss_defeated() -> void:
	hud.show_banner("UI_PORTAL_OPEN", 4.0)
	portal.activate()
