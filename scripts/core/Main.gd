extends Node2D

## Main playable test arena (Phase 1 sandbox) binding the Hero, HUD, and TouchControls.

@onready var hero: BaseHero = $BaseHero
@onready var hud: HUD = $HUD

func _ready() -> void:
	hud.bind_hero(hero)
