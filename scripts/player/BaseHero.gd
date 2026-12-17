class_name BaseHero
extends CharacterBody2D

## Base 2.5D Hack & Slash hero controller with simulated Z-axis jumping,
## 3-hit combo, Skill 1, Dash (i-frames), and Combo-charged Ultimate.

signal skill_cooldown_updated(skill_name: String, remaining: float, total: float)

@export var stats: HeroStats
@export var jump_force: float = 220.0
@export var gravity_z: float = 650.0
@export var dash_speed: float = 360.0
@export var dash_duration: float = 0.18
@export var dash_cooldown: float = 0.85
@export var skill_1_cooldown: float = 4.0

@onready var visual_root: Node2D = $VisualRoot
@onready var body_poly: Polygon2D = $VisualRoot/BodyPlaceholder
@onready var slash_arc: Polygon2D = $VisualRoot/SlashArc
@onready var shadow_poly: Polygon2D = $Shadow
@onready var health_component: HealthComponent = $HealthComponent
@onready var combo_system: ComboSystem = $ComboSystem
@onready var attack_hitbox: HitboxComponent = $VisualRoot/AttackHitbox
@onready var attack_shape: CollisionShape2D = $VisualRoot/AttackHitbox/CollisionShape2D

var facing_dir: Vector2 = Vector2.RIGHT
var z_height: float = 0.0
var z_velocity: float = 0.0

var _combo_step: int = 0
var _combo_reset_timer: float = 0.0
var _attack_timer: float = 0.0
var _dash_timer: float = 0.0
var _dash_cd_timer: float = 0.0
var _skill_1_cd_timer: float = 0.0
var _ultimate_buff_timer: float = 0.0

func _ready() -> void:
	if stats == null and GameManager.selected_hero != null:
		stats = GameManager.selected_hero
	if stats != null:
		health_component.setup(stats.max_hp, stats.defense)
		combo_system.charge_required = stats.ultimate_charge_required
		body_poly.color = stats.accent_color
		attack_hitbox.damage = stats.attack
		attack_hitbox.crit_chance = stats.crit_chance

	attack_shape.disabled = true
	slash_arc.visible = false
	attack_hitbox.hit_landed.connect(_on_attack_hit_landed)
	health_component.died.connect(_on_died)
	GameManager.equipment_changed.connect(_apply_equipment_stats)
	_apply_equipment_stats()

func _physics_process(delta: float) -> void:
	_update_timers(delta)
	_handle_jump_z(delta)
	_handle_actions()
	_handle_movement(delta)

func _update_timers(delta: float) -> void:
	if _combo_reset_timer > 0.0:
		_combo_reset_timer -= delta
		if _combo_reset_timer <= 0.0:
			_combo_step = 0

	if _attack_timer > 0.0:
		_attack_timer -= delta
		if _attack_timer <= 0.0:
			attack_shape.disabled = true
			slash_arc.visible = false

	if _dash_timer > 0.0:
		_dash_timer -= delta
		if _dash_timer <= 0.0:
			health_component.is_invulnerable = false

	if _dash_cd_timer > 0.0:
		_dash_cd_timer = maxf(0.0, _dash_cd_timer - delta)
		skill_cooldown_updated.emit("dash", _dash_cd_timer, dash_cooldown)

	if _skill_1_cd_timer > 0.0:
		_skill_1_cd_timer = maxf(0.0, _skill_1_cd_timer - delta)
		skill_cooldown_updated.emit("skill_1", _skill_1_cd_timer, skill_1_cooldown)

	if _ultimate_buff_timer > 0.0:
		_ultimate_buff_timer -= delta

func _handle_jump_z(delta: float) -> void:
	if Input.is_action_just_pressed("jump") and z_height <= 0.0:
		z_velocity = jump_force

	if z_height > 0.0 or z_velocity > 0.0:
		z_height += z_velocity * delta
		z_velocity -= gravity_z * delta
		if z_height <= 0.0:
			z_height = 0.0
			z_velocity = 0.0

	visual_root.position.y = -z_height
	var shadow_scale := clampf(1.0 - (z_height / 140.0), 0.45, 1.0)
	shadow_poly.scale = Vector2(shadow_scale, shadow_scale)

func _handle_movement(_delta: float) -> void:
	if _dash_timer > 0.0:
		velocity = facing_dir * dash_speed
		move_and_slide()
		return

	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input_dir == Vector2.ZERO and GameManager.touch_move_vector != Vector2.ZERO:
		input_dir = GameManager.touch_move_vector

	if input_dir != Vector2.ZERO:
		facing_dir = input_dir.normalized()
		var speed := _get_total_speed()
		if _attack_timer > 0.0:
			speed *= 0.45
		velocity = facing_dir * speed
		visual_root.scale.x = -1.0 if facing_dir.x < -0.1 else 1.0
	else:
		velocity = Vector2.ZERO

	move_and_slide()

func _handle_actions() -> void:
	if Input.is_action_just_pressed("dash") and _dash_cd_timer <= 0.0:
		_perform_dash()
	elif Input.is_action_just_pressed("attack") and _attack_timer <= 0.08:
		_perform_basic_attack()
	elif Input.is_action_just_pressed("skill_1") and _skill_1_cd_timer <= 0.0:
		_perform_skill_1()
	elif Input.is_action_just_pressed("ultimate") and combo_system.is_ultimate_ready():
		_perform_ultimate()

func _perform_dash() -> void:
	_dash_timer = dash_duration
	_dash_cd_timer = dash_cooldown
	health_component.is_invulnerable = true
	AudioManager.play_sfx_path("res://assets/audio/sfx/dash_whoosh.ogg", 0.10, -2.0)

func _perform_basic_attack() -> void:
	_combo_step = (_combo_step % 3) + 1
	_combo_reset_timer = 0.75
	_attack_timer = 0.16

	var base_atk := _get_total_attack()
	var buff_mult := 1.35 if _ultimate_buff_timer > 0.0 else 1.0
	var combo_mult := 1.0 + (_combo_step - 1) * 0.20
	attack_hitbox.damage = base_atk * combo_mult * buff_mult
	attack_hitbox.crit_chance = _get_total_crit()
	attack_hitbox.is_heavy_attack = (_combo_step == 3)

	slash_arc.color = Color(1.0, 0.55, 0.2, 0.9) if _ultimate_buff_timer > 0.0 else Color(1.0, 1.0, 1.0, 0.85)
	slash_arc.visible = true
	attack_shape.disabled = false
	AudioManager.play_sfx_path("res://assets/audio/sfx/sword_slash.ogg", 0.12, -1.0)

func _apply_equipment_stats() -> void:
	if stats == null:
		return
	var bonus_hp := 0.0
	var bonus_def := 0.0
	if GameManager.equipped_armor:
		bonus_hp += GameManager.equipped_armor.bonus_hp
		bonus_def += GameManager.equipped_armor.bonus_def
	if GameManager.equipped_accessory:
		bonus_hp += GameManager.equipped_accessory.bonus_hp
		bonus_def += GameManager.equipped_accessory.bonus_def
	var prev_ratio := health_component.current_hp / maxf(health_component.max_hp, 1.0)
	health_component.max_hp = stats.max_hp + bonus_hp
	health_component.defense = stats.defense + bonus_def
	health_component.current_hp = clampf(health_component.max_hp * prev_ratio, 1.0, health_component.max_hp)
	health_component.health_changed.emit(health_component.current_hp, health_component.max_hp)

func _get_total_attack() -> float:
	var base_atk := stats.attack if stats else 20.0
	if GameManager.equipped_weapon:
		base_atk += GameManager.equipped_weapon.bonus_attack
	if GameManager.equipped_accessory:
		base_atk += GameManager.equipped_accessory.bonus_atk
	return base_atk

func _get_total_crit() -> float:
	var base_crit := stats.crit_chance if stats else 0.10
	if GameManager.equipped_weapon:
		base_crit += GameManager.equipped_weapon.bonus_crit
	if GameManager.equipped_accessory:
		base_crit += GameManager.equipped_accessory.bonus_crit
	return clampf(base_crit, 0.0, 1.0)

func _get_total_speed() -> float:
	var base_spd := stats.move_speed if stats else 150.0
	if GameManager.equipped_accessory:
		base_spd += GameManager.equipped_accessory.bonus_spd
	return base_spd

func _perform_skill_1() -> void:
	_skill_1_cd_timer = skill_1_cooldown
	_attack_timer = 0.22
	var base_atk := _get_total_attack()
	attack_hitbox.damage = base_atk * 1.85
	attack_hitbox.crit_chance = _get_total_crit()
	attack_hitbox.is_heavy_attack = true
	slash_arc.color = Color(0.95, 0.25, 0.25, 0.95)
	slash_arc.visible = true
	attack_shape.disabled = false
	AudioManager.play_sfx_path("res://assets/audio/sfx/impact_heavy.ogg", 0.08, 0.0)

func _perform_ultimate() -> void:
	if not combo_system.consume_ultimate():
		return
	_ultimate_buff_timer = 6.0
	_attack_timer = 0.28
	var base_atk := _get_total_attack()
	attack_hitbox.damage = base_atk * 3.0
	attack_hitbox.crit_chance = _get_total_crit()
	attack_hitbox.is_heavy_attack = true
	slash_arc.color = Color(1.0, 0.85, 0.15, 1.0)
	slash_arc.visible = true
	attack_shape.disabled = false
	AudioManager.play_sfx_path("res://assets/audio/sfx/explosion_blast.ogg", 0.05, 1.5)

func _on_attack_hit_landed(_target: Node2D, _final_damage: float, _is_crit: bool) -> void:
	combo_system.register_hit()

func _on_died() -> void:
	set_physics_process(false)
	visual_root.modulate = Color(0.4, 0.4, 0.4, 0.6)
