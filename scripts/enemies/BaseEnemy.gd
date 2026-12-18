class_name BaseEnemy
extends CharacterBody2D

## Base enemy controller with difficulty scaling, knockback, and hit flash.

const LOOT_SCENE := preload("res://scenes/interactables/LootDrop.tscn")

@export var base_max_hp: float = 80.0
@export var base_damage: float = 12.0
@export var base_speed: float = 70.0
@export var soul_reward: int = 10
@export var drop_chance: float = 0.35
@export var is_boss_enemy: bool = false

@onready var health_component: HealthComponent = $HealthComponent
@onready var hurtbox: HurtboxComponent = $HurtboxComponent
@onready var sprite_poly: CanvasItem = $Polygon2D

var _target: Node2D = null
var _knockback_velocity: Vector2 = Vector2.ZERO
var _flash_timer: float = 0.0
var _anim_timer: float = 0.0
var _attack_sfx_cd: float = 0.0
var _base_sprite_pos: Vector2 = Vector2.ZERO
var _base_sprite_scale: Vector2 = Vector2.ONE

func _ready() -> void:
	_base_sprite_pos = sprite_poly.position
	_base_sprite_scale = sprite_poly.scale
	var hp_mult := GameManager.difficulty.enemy_hp_mult if GameManager.difficulty else 1.0
	health_component.setup(base_max_hp * hp_mult, 4.0)
	hurtbox.hit_received.connect(_on_hit_received)
	health_component.died.connect(_on_died)

	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		_target = players[0]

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
		velocity = dir * spd if dist > 22.0 else Vector2.ZERO
		if _attack_sfx_cd > 0.0:
			_attack_sfx_cd -= delta
		elif dist <= 28.0 and not is_boss_enemy:
			AudioManager.play_sfx_path("res://assets/audio/sfx/enemy_attack.wav", 0.14, -4.0)
			_attack_sfx_cd = 1.35
		_animate_enemy(delta, dir.x)
	else:
		velocity = Vector2.ZERO
		_animate_enemy(delta, 0.0)

	move_and_slide()

func _animate_enemy(delta: float, facing_x: float) -> void:
	if sprite_poly is Sprite2D and absf(facing_x) > 0.08:
		(sprite_poly as Sprite2D).flip_h = facing_x < 0.0
	_anim_timer += delta
	if velocity.length() > 8.0:
		sprite_poly.position = _base_sprite_pos + Vector2(0.0, -absf(sin(_anim_timer * 10.0)) * 2.0)
		sprite_poly.scale = _base_sprite_scale
	else:
		sprite_poly.position = _base_sprite_pos
		sprite_poly.scale = Vector2(_base_sprite_scale.x, _base_sprite_scale.y * (1.0 + sin(_anim_timer * 3.5) * 0.025))

func _on_hit_received(attack_data: Dictionary) -> void:
	_flash_timer = 0.10
	sprite_poly.modulate = Color(3.0, 3.0, 3.0)
	var push_dir := (global_position - (attack_data.origin as Vector2)).normalized()
	_knockback_velocity = push_dir * float(attack_data.knockback)

func _on_died() -> void:
	AudioManager.play_sfx_path("res://assets/audio/sfx/death_boss.wav" if is_boss_enemy else "res://assets/audio/sfx/death_enemy.wav", 0.10, 1.5 if is_boss_enemy else -1.5)
	GameManager.add_souls(soul_reward)
	_try_spawn_loot()
	queue_free()

func _try_spawn_loot() -> void:
	var chance := 1.0 if is_boss_enemy else drop_chance
	if randf() <= chance:
		var luck := (GameManager.difficulty.reward_mult if GameManager.difficulty else 1.0) + float(GameManager.perm_upgrades.get("fortune", 0)) * 0.10
		var item := EquipmentData.roll_random_drop(is_boss_enemy, luck)
		var drop := LOOT_SCENE.instantiate() as LootDrop
		drop.global_position = global_position
		drop.setup(item)
		get_parent().call_deferred("add_child", drop)
