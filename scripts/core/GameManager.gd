extends Node

## Global game state manager (Autoload).
## Holds selected hero, difficulty, run currency, and touch input state.

signal hero_changed(hero_stats: HeroStats)
signal difficulty_changed(config: DifficultyConfig)
signal souls_changed(new_amount: int)
signal weapon_equipped(weapon: WeaponData)

var selected_hero: HeroStats
var difficulty: DifficultyConfig
var equipped_weapon: WeaponData = null
var souls: int = 0

## Virtual touch input vector updated by TouchControls on mobile
var touch_move_vector: Vector2 = Vector2.ZERO
var is_mobile_ui_visible: bool = true

func _ready() -> void:
	difficulty = DifficultyConfig.create_preset(DifficultyConfig.Level.WARRIOR)
	selected_hero = _create_default_kaelen()
	# Show touch controls on mobile OS or when testing touch
	is_mobile_ui_visible = OS.has_feature("mobile") or DisplayServer.is_touchscreen_available() or true

func set_difficulty(level: DifficultyConfig.Level) -> void:
	difficulty = DifficultyConfig.create_preset(level)
	difficulty_changed.emit(difficulty)

func set_hero(stats: HeroStats) -> void:
	selected_hero = stats
	hero_changed.emit(selected_hero)

func add_souls(amount: int) -> void:
	souls += int(round(amount * difficulty.reward_mult))
	souls_changed.emit(souls)

func equip_weapon(weapon: WeaponData) -> void:
	equipped_weapon = weapon
	weapon_equipped.emit(weapon)

func reset_run_state() -> void:
	equipped_weapon = null

func _create_default_kaelen() -> HeroStats:
	var stats := HeroStats.new()
	stats.hero_id = "kaelen"
	stats.display_name = "Kaelen"
	stats.title = "HERO_KAELEN_TITLE"
	stats.role = "Vanguardia"
	stats.max_hp = 160.0
	stats.attack = 20.0
	stats.defense = 18.0
	stats.move_speed = 150.0
	stats.crit_chance = 0.10
	stats.ultimate_charge_required = 100.0
	stats.accent_color = Color(0.90, 0.22, 0.27)
	return stats
