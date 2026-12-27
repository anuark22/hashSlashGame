class_name DasherEnemy
extends BaseEnemy

## Shadow Stalker: fast flanker that telegraphs and lunges rapidly at the hero.

var _dash_cd: float = 2.6
var _windup: float = 0.0
var _dash_timer: float = 0.0
var _dash_dir: Vector2 = Vector2.RIGHT
var _telegraph_line: Line2D = null

func _ready() -> void:
	base_max_hp = 68.0
	base_damage = 16.0
	base_speed = 92.0
	soul_reward = 14
	super._ready()
	if sprite_poly != null:
		sprite_poly.modulate = Color(0.76, 0.58, 1.0)
	var sheet_tex := "res://assets/sprites/enemies/enemy_dasher_sheet.png"
	var custom_tex := "res://assets/sprites/enemies/enemy_dasher.png"
	if ResourceLoader.exists(sheet_tex) and sprite_poly is Sprite2D:
		var spr := sprite_poly as Sprite2D
		spr.region_enabled = false
		spr.texture = load(sheet_tex) as Texture2D
		spr.hframes = 4
		spr.vframes = 2
		spr.frame = 0
		spr.scale = Vector2(0.66, 0.66)
		_base_sprite_scale = spr.scale
		_has_anim_sheet = true
		sprite_poly.modulate = Color.WHITE
	elif ResourceLoader.exists(custom_tex) and sprite_poly is Sprite2D:
		var spr := sprite_poly as Sprite2D
		spr.texture = load(custom_tex) as Texture2D
		spr.hframes = 1
		spr.vframes = 1
		spr.scale = Vector2(0.85, 0.85)
		_has_anim_sheet = false
		sprite_poly.modulate = Color.WHITE

func _physics_process(delta: float) -> void:
	if _target == null or _knockback_velocity.length() > 8.0:
		super._physics_process(delta)
		return
	var dist := global_position.distance_to(_target.global_position)
	if _dash_timer > 0.0:
		_dash_timer -= delta
		velocity = _dash_dir * 290.0
		if dist <= 30.0 and _target.has_node("HealthComponent"):
			var dmg_mult := GameManager.difficulty.enemy_damage_mult if GameManager.difficulty else 1.0
			(_target.get_node("HealthComponent") as HealthComponent).take_damage(base_damage * dmg_mult)
			_dash_timer = 0.0
		move_and_slide()
		return
	if _windup > 0.0:
		_windup -= delta
		velocity = Vector2.ZERO
		sprite_poly.modulate = Color(1.3, 0.55, 1.3)
		if _telegraph_line == null:
			_telegraph_line = Line2D.new()
			_telegraph_line.width = 4.0
			_telegraph_line.default_color = Color(1.0, 0.22, 0.55, 0.72)
			_telegraph_line.z_index = -1
			add_child(_telegraph_line)
		_telegraph_line.visible = true
		_telegraph_line.points = PackedVector2Array([Vector2.ZERO, _dash_dir * 86.0])
		if _windup <= 0.0:
			if _telegraph_line != null:
				_telegraph_line.visible = false
			_dash_timer = 0.28
			_dash_cd = 3.0
			sprite_poly.modulate = Color.WHITE if not _has_anim_sheet else Color(0.76, 0.58, 1.0)
			AudioManager.play_sfx_path("res://assets/audio/sfx/dash_whoosh.ogg", 0.12, -2.0)
		move_and_slide()
		return
	_dash_cd -= delta
	if _dash_cd <= 0.0 and dist > 75.0 and dist < 240.0:
		_windup = 0.42
		_dash_dir = (_target.global_position - global_position).normalized()
		return
	super._physics_process(delta)
