class_name HitboxComponent
extends Area2D

## Deals damage, knockback, and crit rolls to overlapping HurtboxComponents.

@export var damage: float = 20.0
@export var knockback_force: float = 140.0
@export var crit_chance: float = 0.10
@export var crit_multiplier: float = 1.75
@export var is_heavy_attack: bool = false

signal hit_landed(target: Node2D, final_damage: float, is_crit: bool)

func get_attack_data(origin: Vector2) -> Dictionary:
	var is_crit := randf() < crit_chance
	var final_dmg := damage * (crit_multiplier if is_crit else 1.0)
	return {
		"damage": final_dmg,
		"is_crit": is_crit,
		"knockback": knockback_force,
		"origin": origin,
		"is_heavy": is_heavy_attack
	}
