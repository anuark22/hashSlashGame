class_name HeroStats
extends Resource

## Base configuration Resource for each playable hero in Ashes of Vaeloria.

@export var hero_id: String = "kaelen"
@export var display_name: String = "Kaelen"
@export var title: String = "Caballero de la Ceniza"
@export var role: String = "Vanguardia"

@export_group("Base Stats")
@export var max_hp: float = 160.0
@export var attack: float = 20.0
@export var defense: float = 18.0
@export var move_speed: float = 150.0
@export_range(0.0, 1.0) var crit_chance: float = 0.10
@export var ultimate_charge_required: float = 100.0

@export_group("Visuals & Lore")
@export var accent_color: Color = Color(0.90, 0.22, 0.27)
@export_multiline var backstory: String = ""
