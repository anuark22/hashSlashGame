class_name SpikeHazard
extends Area2D

## Floor spike/lava trap that damages heroes unless they Jump over it (z_height >= 10).

@export var damage: float = 14.0
@export var tick_cooldown: float = 0.75

var _cooldown: float = 0.0

func _process(delta: float) -> void:
	if _cooldown > 0.0:
		_cooldown -= delta
		return
	for body in get_overlapping_bodies():
		if body is BaseHero:
			var hero := body as BaseHero
			if hero.z_height < 10.0:
				var mult := GameManager.difficulty.enemy_damage_mult if GameManager.difficulty else 1.0
				hero.health_component.take_damage(damage * mult, false)
				_cooldown = tick_cooldown
				break
