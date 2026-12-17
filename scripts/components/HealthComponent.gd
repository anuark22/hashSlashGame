class_name HealthComponent
extends Node

## Manages HP, defense mitigation, shields, and death events.

signal health_changed(current: float, maximum: float)
signal damaged(amount: float, is_crit: bool)
signal died()

@export var max_hp: float = 100.0
@export var defense: float = 0.0

var current_hp: float = 100.0
var is_invulnerable: bool = false

func _ready() -> void:
	current_hp = max_hp
	health_changed.emit(current_hp, max_hp)

func setup(new_max_hp: float, new_defense: float) -> void:
	max_hp = new_max_hp
	defense = new_defense
	current_hp = max_hp
	health_changed.emit(current_hp, max_hp)

func take_damage(raw_amount: float, is_crit: bool = false) -> void:
	if is_invulnerable or current_hp <= 0.0:
		return
	var mitigation: float = 100.0 / (100.0 + maxf(defense, 0.0))
	var final_damage: float = maxf(1.0, raw_amount * mitigation)
	current_hp = maxf(0.0, current_hp - final_damage)
	damaged.emit(final_damage, is_crit)
	health_changed.emit(current_hp, max_hp)
	if current_hp <= 0.0:
		died.emit()

func heal(amount: float) -> void:
	if current_hp <= 0.0:
		return
	current_hp = minf(max_hp, current_hp + amount)
	health_changed.emit(current_hp, max_hp)
