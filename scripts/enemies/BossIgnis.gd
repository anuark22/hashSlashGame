class_name BossIgnis
extends BaseEnemy

## Boss 3: General Ignis, Hand of Malakor.
## Fast demonic knight with dash charges and fiery explosions in Phase 2.

signal boss_defeated()

@export var dash_cooldown: float = 2.8
@export var blast_radius: float = 74.0

@onready var attack_hitbox: HitboxComponent = $AttackHitbox
@onready var attack_shape: CollisionShape2D = $AttackHitbox/CollisionShape2D
@onready var flame_ring: Polygon2D = $FlameRing

var _phase_2: bool = false
var is_awakened: bool = false
var _action_timer: float = 1.6
var _dash_timer: float = 0.0
var _dash_dir: Vector2 = Vector2.ZERO
var _blast_timer: float = 0.0

func _ready() -> void:
	base_max_hp = 520.0
	base_damage = 25.0
	base_speed = 92.0
	soul_reward = 250
	is_boss_enemy = true
	super._ready()
	_load_boss_sheet("ignis", 0.80, -28.0)
	attack_shape.disabled = true
	flame_ring.visible = false
	health_component.health_changed.connect(_on_ignis_hp)

func awaken() -> void:
	is_awakened = true

func _physics_process(delta: float) -> void:
	if not is_awakened:
		return
	if _dash_timer > 0.0:
		_dash_timer -= delta
		velocity = _dash_dir * 290.0
		move_and_slide()
		if _dash_timer <= 0.0:
			attack_shape.disabled = true
		return

	super._physics_process(delta)
	if _target == null:
		return

	if _blast_timer > 0.0:
		_blast_timer -= delta
		if _blast_timer <= 0.0:
			_detonate_flame_nova()
		return

	_action_timer -= delta
	if _action_timer <= 0.0:
		var extra := GameManager.difficulty.boss_extra_patterns if GameManager.difficulty else false
		if (_phase_2 or extra) and randf() < 0.5:
			_start_flame_telegraph()
		else:
			_start_dash_charge()
		_action_timer = dash_cooldown * (0.65 if extra else (0.75 if _phase_2 else 1.0))

func _start_dash_charge() -> void:
	if _target == null:
		return
	_attack_anim_timer = 0.40
	_dash_dir = (_target.global_position - global_position).normalized()
	_dash_timer = 0.28
	attack_hitbox.damage = base_damage * (GameManager.difficulty.enemy_damage_mult if GameManager.difficulty else 1.0)
	attack_shape.disabled = false
	AudioManager.play_sfx_path("res://assets/audio/sfx/dash_whoosh.ogg", 0.08, 0.0)

func _start_flame_telegraph() -> void:
	_attack_anim_timer = 0.45
	_blast_timer = 0.6
	flame_ring.visible = true

func _detonate_flame_nova() -> void:
	flame_ring.visible = false
	AudioManager.play_sfx_path("res://assets/audio/sfx/explosion_blast.ogg", 0.06, 2.0)
	if _target == null:
		return
	var dist := global_position.distance_to(_target.global_position)
	var target_z := (_target as BaseHero).z_height if _target is BaseHero else 0.0
	if dist <= blast_radius and target_z < 14.0:
		var dmg_mult := GameManager.difficulty.enemy_damage_mult if GameManager.difficulty else 1.0
		(_target as BaseHero).health_component.take_damage(base_damage * 1.2 * dmg_mult, true)

func _on_ignis_hp(current: float, maximum: float) -> void:
	if not _phase_2 and maximum > 0.0 and (current / maximum) <= 0.5:
		_phase_2 = true
		base_speed = 115.0
		_trigger_boss_phase_transform(2, Color(1.0, 0.58, 0.14))

func _on_died() -> void:
	_play_boss_death_and_finish(func(): boss_defeated.emit())
