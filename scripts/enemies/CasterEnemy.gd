class_name CasterEnemy
extends BaseEnemy

## Necromancer Acolyte: keeps mid-range and fires a 3-orb shadow fan volley.

const PROJ_SCENE := preload("res://scenes/combat/Projectile.tscn")

var _cast_cd: float = 2.8

func _ready() -> void:
	base_max_hp = 72.0
	base_damage = 14.0
	base_speed = 62.0
	soul_reward = 16
	super._ready()
	if sprite_poly != null:
		sprite_poly.modulate = Color(0.55, 0.88, 0.92)
	var sheet_tex := "res://assets/sprites/enemies/enemy_caster_sheet.png"
	var custom_tex := "res://assets/sprites/enemies/enemy_caster.png"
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
		spr.scale = Vector2(0.84, 0.84)
		_has_anim_sheet = false
		sprite_poly.modulate = Color.WHITE

func _physics_process(delta: float) -> void:
	if _target != null:
		var dist := global_position.distance_to(_target.global_position)
		_cast_cd -= delta
		if _cast_cd <= 0.0 and dist <= 320.0:
			_cast_cd = 3.1
			_fire_fan()
		if dist < 135.0:
			var away := (global_position - _target.global_position).normalized()
			velocity = away * base_speed * 0.8
			_animate_enemy(delta, -away.x)
			move_and_slide()
			return
	super._physics_process(delta)

func _fire_fan() -> void:
	if _target == null or get_parent() == null:
		return
	var base_dir := (_target.global_position - global_position).normalized()
	AudioManager.play_sfx_path("res://assets/audio/sfx/arcane_zap.ogg", 0.12, -2.5)
	for deg in [-22.0, 0.0, 22.0]:
		var p := PROJ_SCENE.instantiate() as Projectile
		p.is_player_projectile = false
		p.global_position = global_position + base_dir * 18.0
		get_parent().add_child(p)
		var dmg := base_damage * (GameManager.difficulty.enemy_damage_mult if GameManager.difficulty else 1.0)
		p.setup(base_dir.rotated(deg_to_rad(deg)), dmg, 0.0, Color(0.65, 0.35, 1.0), 185.0, 0)
