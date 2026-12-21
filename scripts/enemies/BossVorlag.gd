class_name BossVorlag
extends BaseEnemy

## Boss 1: Vorlag, Butcher of Ash.
## Phase 1: Chases player + telegraphed Seismic Shockwave (jumpable!).
## Phase 2 (<50% HP): Ash Whirlwind spin + faster cooldowns.

signal boss_defeated()

@export var shockwave_cooldown: float = 4.0
@export var shockwave_radius: float = 68.0

@onready var attack_hitbox: HitboxComponent = $AttackHitbox
@onready var attack_shape: CollisionShape2D = $AttackHitbox/CollisionShape2D
@onready var telegraph_ring: Polygon2D = $TelegraphRing

var _phase_2: bool = false
var is_awakened: bool = false
var _action_timer: float = 2.0
var _is_spinning: bool = false
var _spin_timer: float = 0.0
var _telegraph_timer: float = 0.0
var _whirl_vfx: Line2D = null

func _ready() -> void:
	base_max_hp = 380.0
	base_damage = 22.0
	base_speed = 62.0
	soul_reward = 120
	is_boss_enemy = true
	super._ready()
	_load_boss_sheet("vorlag", 0.78, -28.0)
	attack_shape.disabled = true
	telegraph_ring.visible = false
	health_component.health_changed.connect(_on_boss_health_changed)

func awaken() -> void:
	is_awakened = true

func _physics_process(delta: float) -> void:
	if not is_awakened:
		return
	super._physics_process(delta)
	if _target == null:
		return

	if _is_spinning:
		_spin_timer -= delta
		if _whirl_vfx == null:
			_whirl_vfx = Line2D.new()
			_whirl_vfx.width = 5.0
			_whirl_vfx.default_color = Color(1.0, 0.45, 0.16, 0.85)
			_whirl_vfx.z_index = 2
			var pts := PackedVector2Array()
			for i in range(18):
				var a := float(i) * TAU / 16.0
				pts.append(Vector2(cos(a) * 52.0, sin(a) * 40.0))
			_whirl_vfx.points = pts
			add_child(_whirl_vfx)
		_whirl_vfx.visible = true
		_whirl_vfx.rotation += 16.0 * delta
		if _spin_timer <= 0.0:
			_is_spinning = false
			if _whirl_vfx != null:
				_whirl_vfx.visible = false
			attack_shape.disabled = true
		return

	if _telegraph_timer > 0.0:
		_telegraph_timer -= delta
		if _telegraph_timer <= 0.0:
			_detonate_shockwave()
		return

	_action_timer -= delta
	if _action_timer <= 0.0:
		var extra := GameManager.difficulty.boss_extra_patterns if GameManager.difficulty else false
		if (_phase_2 or extra) and randf() < 0.55:
			_start_whirlwind()
		else:
			_start_shockwave_telegraph()
		_action_timer = shockwave_cooldown * (0.65 if extra else (0.75 if _phase_2 else 1.0))

func _start_shockwave_telegraph() -> void:
	_attack_anim_timer = 0.45
	_telegraph_timer = 0.65
	telegraph_ring.visible = true

func _detonate_shockwave() -> void:
	telegraph_ring.visible = false
	AudioManager.play_sfx_path("res://assets/audio/sfx/explosion_blast.ogg", 0.06, 2.0)
	if _target == null:
		return
	var dist := global_position.distance_to(_target.global_position)
	var target_z := (_target as BaseHero).z_height if _target is BaseHero else 0.0
	# Player can jump over the ground shockwave!
	if dist <= shockwave_radius and target_z < 12.0:
		var dmg_mult := GameManager.difficulty.enemy_damage_mult if GameManager.difficulty else 1.0
		(_target as BaseHero).health_component.take_damage(base_damage * dmg_mult, false)

func _start_whirlwind() -> void:
	_attack_anim_timer = 0.65
	_is_spinning = true
	_spin_timer = 2.0
	attack_hitbox.damage = base_damage * 0.75 * (GameManager.difficulty.enemy_damage_mult if GameManager.difficulty else 1.0)
	attack_shape.disabled = false

func _on_boss_health_changed(current: float, maximum: float) -> void:
	if not _phase_2 and maximum > 0.0 and (current / maximum) <= 0.5:
		_phase_2 = true
		base_speed = 92.0
		_trigger_boss_phase_transform(2, Color(1.0, 0.38, 0.14))

func _on_died() -> void:
	_play_boss_death_and_finish(func(): boss_defeated.emit())
