class_name DifficultyConfig
extends Resource

## Defines scaling multipliers for the 4 game difficulty levels.

enum Level {
	APPRENTICE, # Historia
	WARRIOR,    # Estándar
	VETERAN,    # Pesadilla
	ABYSS       # Malakor
}

@export var level: Level = Level.WARRIOR
@export var display_name: String = "Guerrero"
@export var enemy_hp_mult: float = 1.0
@export var enemy_damage_mult: float = 1.0
@export var enemy_speed_mult: float = 1.0
@export var reward_mult: float = 1.25
@export var boss_extra_patterns: bool = false

static func create_preset(target_level: Level) -> DifficultyConfig:
	var cfg := DifficultyConfig.new()
	cfg.level = target_level
	match target_level:
		Level.APPRENTICE:
			cfg.display_name = "Aprendiz"
			cfg.enemy_hp_mult = 0.80
			cfg.enemy_damage_mult = 0.75
			cfg.enemy_speed_mult = 0.90
			cfg.reward_mult = 1.0
			cfg.boss_extra_patterns = false
		Level.WARRIOR:
			cfg.display_name = "Guerrero"
			cfg.enemy_hp_mult = 1.0
			cfg.enemy_damage_mult = 1.0
			cfg.enemy_speed_mult = 1.0
			cfg.reward_mult = 1.25
			cfg.boss_extra_patterns = false
		Level.VETERAN:
			cfg.display_name = "Veterano"
			cfg.enemy_hp_mult = 1.40
			cfg.enemy_damage_mult = 1.35
			cfg.enemy_speed_mult = 1.15
			cfg.reward_mult = 1.60
			cfg.boss_extra_patterns = true
		Level.ABYSS:
			cfg.display_name = "Abismo"
			cfg.enemy_hp_mult = 2.0
			cfg.enemy_damage_mult = 1.75
			cfg.enemy_speed_mult = 1.25
			cfg.reward_mult = 2.20
			cfg.boss_extra_patterns = true
	return cfg
