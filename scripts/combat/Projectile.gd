class_name Projectile
extends Area2D

## Versatile 2D projectile used by ranged heroes (Seraphina, Sylvan, Lyra, Kaelen waves)
## and ranged enemies (Skeleton Archers, Cultist Mages).

@export var speed: float = 260.0
@export var damage: float = 16.0
@export var crit_chance: float = 0.10
@export var lifetime: float = 1.8
@export var pierce_count: int = 0
@export var is_player_projectile: bool = true

@onready var visual_poly: Sprite2D = $Polygon2D

var direction: Vector2 = Vector2.RIGHT
var _hits_left: int = 1
var _timer: float = 0.0
var _trail: CPUParticles2D = null

signal hit_target(target: Node2D)

func _ready() -> void:
	_hits_left = 1 + pierce_count
	_timer = lifetime
	if is_player_projectile:
		collision_layer = 8
		collision_mask = 16
		area_entered.connect(_on_area_entered)
	else:
		collision_layer = 16
		collision_mask = 2
		body_entered.connect(_on_body_entered)

func setup(dir: Vector2, dmg: float, crit: float, color: Color, spd: float = 260.0, pierce: int = 0) -> void:
	direction = dir.normalized()
	damage = dmg
	crit_chance = crit
	speed = spd
	pierce_count = pierce
	_hits_left = 1 + pierce_count
	rotation = direction.angle()
	if visual_poly:
		visual_poly.modulate = color.lerp(Color.WHITE, 0.25)
		visual_poly.scale = Vector2(1.18, 1.18) if not is_player_projectile else Vector2(1.05, 1.05)
	if _trail == null:
		_trail = CPUParticles2D.new()
		_trail.z_index = -1
		_trail.amount = 10
		_trail.lifetime = 0.26
		_trail.local_coords = false
		_trail.spread = 24.0
		_trail.direction = Vector2(-1.0, 0.0)
		_trail.initial_velocity_min = 12.0
		_trail.initial_velocity_max = 36.0
		_trail.gravity = Vector2.ZERO
		_trail.scale_amount_min = 2.0
		_trail.scale_amount_max = 4.2
		add_child(_trail)
	_trail.color = Color(color.r, color.g, color.b, 0.85)

func _process(delta: float) -> void:
	position += direction * speed * delta
	_timer -= delta
	if _timer <= 0.0:
		queue_free()

func _on_area_entered(area: Area2D) -> void:
	if area is HurtboxComponent:
		var hurtbox := area as HurtboxComponent
		var is_crit := randf() < crit_chance
		var final_dmg := damage * (1.75 if is_crit else 1.0)
		if hurtbox.health_component:
			hurtbox.health_component.take_damage(final_dmg, is_crit)
		hurtbox.hit_received.emit({
			"damage": final_dmg,
			"is_crit": is_crit,
			"knockback": 80.0,
			"origin": global_position,
			"is_heavy": pierce_count > 0
		})
		hit_target.emit(hurtbox.get_parent())
		_hits_left -= 1
		if _hits_left <= 0:
			queue_free()

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body is BaseHero:
		var hero := body as BaseHero
		if hero.z_height < 14.0:
			hero.health_component.take_damage(damage, false)
			queue_free()
