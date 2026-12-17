class_name HurtboxComponent
extends Area2D

## Receives attacks from HitboxComponent and forwards them to HealthComponent.

const DMG_NUMBER_SCENE := preload("res://scenes/ui/DamageNumber.tscn")

@export var health_component: HealthComponent
@export var invincibility_time: float = 0.25

signal hit_received(attack_data: Dictionary)

var _cooldown_timer: float = 0.0

func _ready() -> void:
	area_entered.connect(_on_area_entered)

func _process(delta: float) -> void:
	if _cooldown_timer > 0.0:
		_cooldown_timer -= delta

func _on_area_entered(area: Area2D) -> void:
	if _cooldown_timer > 0.0:
		return
	if area is HitboxComponent:
		var hitbox := area as HitboxComponent
		var data := hitbox.get_attack_data(hitbox.global_position)
		if health_component:
			health_component.take_damage(data.damage, data.is_crit)
			_spawn_damage_number(data.damage, data.is_crit)
		hitbox.hit_landed.emit(get_parent(), data.damage, data.is_crit)
		hit_received.emit(data)
		_cooldown_timer = invincibility_time

func _spawn_damage_number(amount: float, is_crit: bool) -> void:
	var root := get_tree().current_scene
	if root == null:
		return
	var num := DMG_NUMBER_SCENE.instantiate() as DamageNumber
	num.global_position = global_position + Vector2(randf_range(-8, 8), -18)
	root.add_child(num)
	num.setup(amount, is_crit)
