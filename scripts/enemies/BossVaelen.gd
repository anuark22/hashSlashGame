class_name BossVaelen
extends BaseEnemy

## Boss 2: Necromancer Vaelen.
## Keeps distance, summons catacomb minions, and unleashes dark soul pulses.

signal boss_defeated()

const MINION_SCENE := preload("res://scenes/enemies/BaseEnemy.tscn")

@export var pulse_cooldown: float = 3.5
@export var pulse_radius: float = 82.0

@onready var pulse_ring: Polygon2D = $PulseRing

var _action_timer: float = 2.0
var _telegraph_timer: float = 0.0
var is_awakened: bool = false
var _phase_2: bool = false

func _ready() -> void:
	base_max_hp = 440.0
	base_damage = 20.0
	base_speed = 48.0
	soul_reward = 160
	is_boss_enemy = true
	super._ready()
	pulse_ring.visible = false
	sprite_poly.modulate = Color(0.65, 0.45, 0.95)
	health_component.health_changed.connect(_on_vaelen_hp)

func awaken() -> void:
	is_awakened = true

func _physics_process(delta: float) -> void:
	if not is_awakened:
		return
	super._physics_process(delta)
	if _target == null:
		return

	if _telegraph_timer > 0.0:
		_telegraph_timer -= delta
		if _telegraph_timer <= 0.0:
			_release_soul_pulse()
		return

	_action_timer -= delta
	if _action_timer <= 0.0:
		var extra := GameManager.difficulty.boss_extra_patterns if GameManager.difficulty else false
		if randf() < (0.55 if extra else 0.45):
			_summon_minion()
		else:
			_start_pulse_telegraph()
		_action_timer = pulse_cooldown * (0.68 if extra else (0.75 if _phase_2 else 1.0))

func _start_pulse_telegraph() -> void:
	_telegraph_timer = 0.7
	pulse_ring.visible = true

func _release_soul_pulse() -> void:
	pulse_ring.visible = false
	AudioManager.play_sfx_path("res://assets/audio/sfx/impact_heavy.ogg", 0.08, 1.0)
	if _target == null:
		return
	var dist := global_position.distance_to(_target.global_position)
	var target_z := (_target as BaseHero).z_height if _target is BaseHero else 0.0
	if dist <= pulse_radius and target_z < 12.0:
		var dmg_mult := GameManager.difficulty.enemy_damage_mult if GameManager.difficulty else 1.0
		(_target as BaseHero).health_component.take_damage(base_damage * dmg_mult, false)

func _summon_minion() -> void:
	var minion := MINION_SCENE.instantiate()
	minion.global_position = global_position + Vector2(randf_range(-45, 45), randf_range(-45, 45))
	get_parent().add_child(minion)

func _on_vaelen_hp(current: float, maximum: float) -> void:
	if not _phase_2 and maximum > 0.0 and (current / maximum) <= 0.5:
		_phase_2 = true
		sprite_poly.modulate = Color(0.85, 0.35, 1.0)

func _on_died() -> void:
	boss_defeated.emit()
	super._on_died()
