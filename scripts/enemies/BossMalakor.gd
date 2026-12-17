class_name BossMalakor
extends BaseEnemy

## Final Boss: Malakor, Demon King of Ash.
## 3-phase encounter: Abyssal Fireballs, Summons, and Crimson Eclipse Nova.

signal boss_defeated()

const PROJECTILE_SCENE := preload("res://scenes/combat/Projectile.tscn")
const MINION_SCENE := preload("res://scenes/enemies/BaseEnemy.tscn")

@export var action_cooldown: float = 2.6
@export var nova_radius: float = 88.0

@onready var eclipse_ring: Polygon2D = $EclipseRing

var _phase: int = 1
var is_awakened: bool = false
var _timer: float = 1.6
var _telegraph_timer: float = 0.0

func _ready() -> void:
	base_max_hp = 780.0
	base_damage = 28.0
	base_speed = 76.0
	soul_reward = 500
	is_boss_enemy = true
	super._ready()
	eclipse_ring.visible = false
	sprite_poly.modulate = Color(0.85, 0.12, 0.25)
	health_component.health_changed.connect(_on_malakor_hp)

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
			_detonate_eclipse_nova()
		return

	_timer -= delta
	if _timer <= 0.0:
		var extra := GameManager.difficulty.boss_extra_patterns if GameManager.difficulty else false
		var r := randf()
		if (_phase >= 3 or extra) and r < 0.45:
			_fire_ring(12 if extra else 10)
		elif _phase >= 2 and r < 0.35:
			_summon_guard()
		elif r < 0.65:
			_fire_ring(5 if _phase == 1 else 8)
		else:
			_start_eclipse_telegraph()
		_timer = action_cooldown * (0.60 if extra else (0.65 if _phase == 3 else (0.82 if _phase == 2 else 1.0)))

func _fire_ring(count: int) -> void:
	AudioManager.play_sfx_path("res://assets/audio/sfx/dash_whoosh.ogg", 0.06, 0.0)
	var dmg := base_damage * 0.75 * (GameManager.difficulty.enemy_damage_mult if GameManager.difficulty else 1.0)
	for i in range(count):
		var proj := PROJECTILE_SCENE.instantiate() as Projectile
		proj.is_player_projectile = false
		proj.global_position = global_position + Vector2(0, -10)
		get_parent().add_child(proj)
		proj.setup(Vector2.RIGHT.rotated(i * TAU / float(count)), dmg, 0.0, Color(1.0, 0.25, 0.2), 190.0, 0)

func _summon_guard() -> void:
	var m := MINION_SCENE.instantiate()
	m.global_position = global_position + Vector2(randf_range(-55, 55), randf_range(-55, 55))
	get_parent().add_child(m)

func _start_eclipse_telegraph() -> void:
	_telegraph_timer = 0.65
	eclipse_ring.visible = true

func _detonate_eclipse_nova() -> void:
	eclipse_ring.visible = false
	AudioManager.play_sfx_path("res://assets/audio/sfx/explosion_blast.ogg", 0.04, 2.5)
	if _target == null:
		return
	var dist := global_position.distance_to(_target.global_position)
	var target_z := (_target as BaseHero).z_height if _target is BaseHero else 0.0
	if dist <= nova_radius and target_z < 14.0:
		var dmg_mult := GameManager.difficulty.enemy_damage_mult if GameManager.difficulty else 1.0
		(_target as BaseHero).health_component.take_damage(base_damage * 1.25 * dmg_mult, true)

func _on_malakor_hp(current: float, maximum: float) -> void:
	if maximum <= 0.0:
		return
	var ratio := current / maximum
	if ratio <= 0.30 and _phase < 3:
		_phase = 3
		base_speed = 115.0
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector2(1.55, 1.55), 0.4)
		sprite_poly.modulate = Color(1.5, 0.25, 0.15)
		_fire_ring(12)
	elif ratio <= 0.65 and _phase < 2:
		_phase = 2
		base_speed = 95.0
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector2(1.25, 1.25), 0.35)
		sprite_poly.modulate = Color(1.25, 0.2, 0.45)

func _on_died() -> void:
	boss_defeated.emit()
	super._on_died()
