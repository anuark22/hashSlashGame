class_name FantasyBoss
extends BaseEnemy

## Data-driven Fantasy Boss with dormancy until the player enters the Boss Arena,
## 2 phases, radial projectiles, jumpable shockwaves, and Veteran/Abyss extra patterns.

signal boss_awakened()
signal boss_defeated()

const PROJECTILE_SCENE := preload("res://scenes/combat/Projectile.tscn")
const MINION_SCENE := preload("res://scenes/enemies/BaseEnemy.tscn")

@export var boss_name_key: String = "BOSS_VORLAG_NAME"
@export var boss_lore_key: String = "BOSS_VORLAG_LORE"
@export var ring_color: Color = Color(0.95, 0.25, 0.2, 0.35)
@export var proj_color: Color = Color(1.0, 0.45, 0.2)
@export var shockwave_radius: float = 76.0
@export var action_cooldown: float = 2.8
@export var can_summon: bool = false

@onready var telegraph_ring: Polygon2D = $TelegraphRing

var is_awakened: bool = false
var _phase_2: bool = false
var _action_timer: float = 1.4
var _telegraph_timer: float = 0.0

func _ready() -> void:
	is_boss_enemy = true
	super._ready()
	telegraph_ring.color = ring_color
	telegraph_ring.visible = false
	health_component.health_changed.connect(_on_hp_changed)
	if sprite_poly is Sprite2D:
		var spr := sprite_poly as Sprite2D
		var bsheet := ""
		if boss_name_key.contains("VORLAG"):
			bsheet = "res://assets/sprites/enemies/boss_vorlag_sheet.png"
		elif boss_name_key.contains("MALAKOR"):
			bsheet = "res://assets/sprites/enemies/boss_malakor_sheet.png"
		elif boss_name_key.contains("VAELEN"):
			bsheet = "res://assets/sprites/enemies/boss_vaelen_sheet.png"
		elif boss_name_key.contains("IGNIS"):
			bsheet = "res://assets/sprites/enemies/boss_ignis_sheet.png"
		elif boss_name_key.contains("MORWEN"):
			bsheet = "res://assets/sprites/enemies/boss_morwen_sheet.png"
		elif boss_name_key.contains("KORGATH"):
			bsheet = "res://assets/sprites/enemies/boss_korgath_sheet.png"
		elif boss_name_key.contains("THORNMAW"):
			bsheet = "res://assets/sprites/enemies/boss_thornmaw_sheet.png"
		elif boss_name_key.contains("CHRONOS"):
			bsheet = "res://assets/sprites/enemies/boss_chronoshusk_sheet.png"
		elif boss_name_key.contains("GORGAR"):
			bsheet = "res://assets/sprites/enemies/boss_gorgar_sheet.png"
		elif boss_name_key.contains("VESPERA"):
			bsheet = "res://assets/sprites/enemies/boss_vespera_sheet.png"
		if not bsheet.is_empty() and ResourceLoader.exists(bsheet):
			_boss_slug = bsheet.get_file().replace("boss_", "").replace("_sheet.png", "")
			spr.region_enabled = false
			spr.texture = load(bsheet) as Texture2D
			spr.hframes = 4
			spr.vframes = 2
			spr.frame = 0
			spr.scale = Vector2(0.76, 0.76)
			spr.position = Vector2(0.0, -28.0)
			_base_sprite_pos = spr.position
			_base_sprite_scale = spr.scale
			_has_anim_sheet = true

func awaken() -> void:
	if is_awakened:
		return
	is_awakened = true
	AudioManager.play_sfx_path("res://assets/audio/sfx/boss_roar.wav", 0.05, 2.0)
	boss_awakened.emit()

func _physics_process(delta: float) -> void:
	if not is_awakened:
		return
	super._physics_process(delta)
	if _target == null:
		return

	if _telegraph_timer > 0.0:
		_telegraph_timer -= delta
		var pulse := 0.85 + 0.25 * (1.0 - (_telegraph_timer / 0.65))
		telegraph_ring.scale = Vector2(pulse, pulse)
		if _telegraph_timer <= 0.0:
			_detonate_shockwave()
		return

	_action_timer -= delta
	if _action_timer <= 0.0:
		var extra := GameManager.difficulty.boss_extra_patterns if GameManager.difficulty else false
		var r := randf()
		if can_summon and r < 0.35:
			_summon_minion()
		elif (_phase_2 or extra) and r < 0.72:
			_fire_radial(8 if extra else 6)
		else:
			_start_telegraph()
		_action_timer = action_cooldown * (0.65 if extra else (0.78 if _phase_2 else 1.0))

func _fire_radial(count: int) -> void:
	_attack_anim_timer = 0.36
	AudioManager.play_sfx_path("res://assets/audio/sfx/boss_attack.wav", 0.08, 0.5)
	var dmg := base_damage * 0.75 * (GameManager.difficulty.enemy_damage_mult if GameManager.difficulty else 1.0)
	for i in range(count):
		var proj := PROJECTILE_SCENE.instantiate() as Projectile
		proj.is_player_projectile = false
		proj.global_position = global_position + Vector2(0, -10)
		get_parent().add_child(proj)
		proj.setup(Vector2.RIGHT.rotated(i * TAU / float(count)), dmg, 0.0, proj_color, 185.0, 0)

func _summon_minion() -> void:
	var m := MINION_SCENE.instantiate()
	m.global_position = global_position + Vector2(randf_range(-50, 50), randf_range(-50, 50))
	get_parent().add_child(m)

func _start_telegraph() -> void:
	_attack_anim_timer = 0.36
	_telegraph_timer = 0.65
	telegraph_ring.visible = true
	AudioManager.play_sfx_path("res://assets/audio/sfx/boss_roar.wav", 0.12, -2.0)

func _detonate_shockwave() -> void:
	telegraph_ring.visible = false
	AudioManager.play_sfx_path("res://assets/audio/sfx/explosion_blast.ogg", 0.05, 2.0)
	if _target == null:
		return
	var dist := global_position.distance_to(_target.global_position)
	var target_z := (_target as BaseHero).z_height if _target is BaseHero else 0.0
	if dist <= shockwave_radius and target_z < 12.0:
		var dmg_mult := GameManager.difficulty.enemy_damage_mult if GameManager.difficulty else 1.0
		(_target as BaseHero).health_component.take_damage(base_damage * dmg_mult, true)

func _on_hp_changed(current: float, maximum: float) -> void:
	if not _phase_2 and maximum > 0.0 and (current / maximum) <= 0.5:
		_phase_2 = true
		base_speed *= 1.3
		_trigger_boss_phase_transform(2, proj_color)
		_fire_radial(8)

func _on_died() -> void:
	_play_boss_death_and_finish(func(): boss_defeated.emit())
