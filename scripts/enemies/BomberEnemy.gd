class_name BomberEnemy
extends BaseEnemy

## Volatile Ember Imp: rushes the hero and detonates in an AoE fire blast.

var _exploded: bool = false
var _fuse: float = -1.0
var _fuse_ring: Polygon2D = null

func _ready() -> void:
	base_max_hp = 52.0
	base_damage = 22.0
	base_speed = 108.0
	soul_reward = 13
	super._ready()
	if sprite_poly != null:
		sprite_poly.modulate = Color(1.0, 0.58, 0.28)
	var sheet_tex := "res://assets/sprites/enemies/enemy_bomber_sheet.png"
	var custom_tex := "res://assets/sprites/enemies/enemy_bomber.png"
	if ResourceLoader.exists(sheet_tex) and sprite_poly is Sprite2D:
		var spr := sprite_poly as Sprite2D
		spr.region_enabled = false
		spr.texture = load(sheet_tex) as Texture2D
		spr.hframes = 4
		spr.vframes = 2
		spr.frame = 0
		spr.scale = Vector2(0.64, 0.64)
		_base_sprite_scale = spr.scale
		_has_anim_sheet = true
		sprite_poly.modulate = Color.WHITE
	elif ResourceLoader.exists(custom_tex) and sprite_poly is Sprite2D:
		var spr := sprite_poly as Sprite2D
		spr.texture = load(custom_tex) as Texture2D
		spr.hframes = 1
		spr.vframes = 1
		spr.scale = Vector2(0.82, 0.82)
		_has_anim_sheet = false
		sprite_poly.modulate = Color.WHITE

func _physics_process(delta: float) -> void:
	if _exploded:
		return
	if _target != null:
		var dist := global_position.distance_to(_target.global_position)
		if dist <= 46.0 and _fuse < 0.0:
			_fuse = 0.48
		if _fuse >= 0.0:
			_fuse -= delta
			velocity = Vector2.ZERO
			var blink := sin(_fuse * 42.0) > 0.0
			sprite_poly.modulate = Color(1.6, 0.9, 0.3) if blink else Color(1.0, 0.35, 0.15)
			if _fuse_ring == null:
				_fuse_ring = Polygon2D.new()
				_fuse_ring.z_index = -2
				var pts := PackedVector2Array()
				for i in range(20):
					var a := float(i) * TAU / 20.0
					pts.append(Vector2(cos(a) * 82.0, sin(a) * 82.0))
				_fuse_ring.polygon = pts
				add_child(_fuse_ring)
			_fuse_ring.visible = true
			_fuse_ring.color = Color(1.0, 0.32, 0.12, 0.32 if blink else 0.14)
			var p := clampf(1.0 - (_fuse / 0.48), 0.2, 1.0)
			_fuse_ring.scale = Vector2(p, p)
			if _fuse <= 0.0:
				_fuse_ring.visible = false
				_detonate()
			return
	super._physics_process(delta)

func _on_died() -> void:
	if not _exploded:
		_detonate()
	else:
		super._on_died()

func _detonate() -> void:
	if _exploded:
		return
	_exploded = true
	AudioManager.play_sfx_path("res://assets/audio/sfx/explosion_blast.ogg", 0.1, -1.5)
	if _target != null and global_position.distance_to(_target.global_position) <= 82.0:
		if _target.has_node("HealthComponent"):
			var dmg_mult := GameManager.difficulty.enemy_damage_mult if GameManager.difficulty else 1.0
			(_target.get_node("HealthComponent") as HealthComponent).take_damage(base_damage * dmg_mult)
	var vfx_path := "res://assets/sprites/vfx/skill_vfx_fire.png"
	if ResourceLoader.exists(vfx_path) and get_parent() != null:
		var spr := Sprite2D.new()
		spr.texture = load(vfx_path) as Texture2D
		spr.global_position = global_position
		spr.z_index = 24
		spr.scale = Vector2(0.35, 0.35)
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		spr.material = mat
		get_parent().add_child(spr)
		var tw := spr.create_tween().set_parallel(true)
		tw.tween_property(spr, "scale", Vector2(1.15, 1.15), 0.35)
		tw.tween_property(spr, "modulate:a", 0.0, 0.35)
		tw.chain().tween_callback(spr.queue_free)
	AudioManager.play_sfx_path("res://assets/audio/sfx/death_enemy.wav", 0.12, -2.0)
	GameManager.add_souls(soul_reward)
	_try_spawn_loot()
	queue_free()
