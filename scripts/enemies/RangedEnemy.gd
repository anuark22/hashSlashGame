class_name RangedEnemy
extends BaseEnemy

## Ranged enemy (Skeleton Archer / Cultist Mage) that keeps distance
## and fires projectiles jumpable by the player.

const PROJECTILE_SCENE := preload("res://scenes/combat/Projectile.tscn")

@export var fire_cooldown: float = 2.2
@export var preferred_range: float = 140.0

var _fire_timer: float = 1.2

func _ready() -> void:
	base_max_hp = 60.0
	base_damage = 14.0
	base_speed = 55.0
	soul_reward = 14
	super._ready()

func _physics_process(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			sprite_poly.modulate = Color(1.0, 1.0, 1.0)

	if _knockback_velocity.length() > 5.0:
		velocity = _knockback_velocity
		_knockback_velocity = _knockback_velocity.move_toward(Vector2.ZERO, 500.0 * delta)
	elif _target != null:
		var dist := global_position.distance_to(_target.global_position)
		var dir := (_target.global_position - global_position).normalized()
		var spd := base_speed * (GameManager.difficulty.enemy_speed_mult if GameManager.difficulty else 1.0)
		if dist > preferred_range + 20.0:
			velocity = dir * spd
		elif dist < preferred_range - 35.0:
			velocity = -dir * spd * 0.75
		else:
			velocity = Vector2.ZERO
			_fire_timer -= delta
			if _fire_timer <= 0.0:
				_fire_at_target(dir)
				_fire_timer = fire_cooldown
		_animate_enemy(delta, dir.x)
	else:
		velocity = Vector2.ZERO
		_animate_enemy(delta, 0.0)

	move_and_slide()

func _fire_at_target(dir: Vector2) -> void:
	_attack_anim_timer = 0.36
	AudioManager.play_sfx_path("res://assets/audio/sfx/ranged_attack.ogg", 0.12, -2.5)
	var proj := PROJECTILE_SCENE.instantiate() as Projectile
	proj.is_player_projectile = false
	proj.global_position = global_position + Vector2(0, -8)
	get_parent().add_child(proj)
	var dmg := base_damage * (GameManager.difficulty.enemy_damage_mult if GameManager.difficulty else 1.0)
	proj.setup(dir, dmg, 0.0, Color(0.95, 0.35, 0.35), 175.0, 0)
