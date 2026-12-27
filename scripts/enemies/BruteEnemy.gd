class_name BruteEnemy
extends BaseEnemy

## Bone Crusher: heavy armored brute that triggers a telegraphed AoE ground slam.

var _slam_cd: float = 3.2
var _slam_windup: float = 0.0
var _slam_ring: Polygon2D = null

func _ready() -> void:
	base_max_hp = 165.0
	base_damage = 24.0
	base_speed = 50.0
	soul_reward = 22
	drop_chance = 0.55
	super._ready()
	scale = Vector2(1.25, 1.25)
	if sprite_poly != null:
		sprite_poly.modulate = Color(0.95, 0.80, 0.72)
	var sheet_tex := "res://assets/sprites/enemies/enemy_brute_sheet.png"
	var custom_tex := "res://assets/sprites/enemies/enemy_brute.png"
	if ResourceLoader.exists(sheet_tex) and sprite_poly is Sprite2D:
		var spr := sprite_poly as Sprite2D
		spr.region_enabled = false
		spr.texture = load(sheet_tex) as Texture2D
		spr.hframes = 4
		spr.vframes = 2
		spr.frame = 0
		spr.scale = Vector2(0.68, 0.68)
		_base_sprite_scale = spr.scale
		_has_anim_sheet = true
		sprite_poly.modulate = Color.WHITE
	elif ResourceLoader.exists(custom_tex) and sprite_poly is Sprite2D:
		var spr := sprite_poly as Sprite2D
		spr.texture = load(custom_tex) as Texture2D
		spr.hframes = 1
		spr.vframes = 1
		spr.scale = Vector2(0.88, 0.88)
		_has_anim_sheet = false
		sprite_poly.modulate = Color.WHITE

func _physics_process(delta: float) -> void:
	if _target != null:
		var dist := global_position.distance_to(_target.global_position)
		if _slam_windup > 0.0:
			_slam_windup -= delta
			velocity = Vector2.ZERO
			sprite_poly.modulate = Color(1.4, 0.7, 0.35)
			if _slam_ring == null:
				_slam_ring = Polygon2D.new()
				_slam_ring.z_index = -2
				var pts := PackedVector2Array()
				for i in range(20):
					var a := float(i) * TAU / 20.0
					pts.append(Vector2(cos(a) * 74.0, sin(a) * 74.0))
				_slam_ring.polygon = pts
				_slam_ring.color = Color(1.0, 0.42, 0.14, 0.28)
				add_child(_slam_ring)
			_slam_ring.visible = true
			var prog := clampf(1.0 - (_slam_windup / 0.58), 0.25, 1.0)
			_slam_ring.scale = Vector2(prog, prog)
			if _slam_windup <= 0.0:
				_slam_ring.visible = false
				sprite_poly.modulate = Color.WHITE
				_do_slam()
			return
		_slam_cd -= delta
		if _slam_cd <= 0.0 and dist <= 88.0:
			_slam_windup = 0.58
			_slam_cd = 3.8
			return
	super._physics_process(delta)

func _do_slam() -> void:
	AudioManager.play_sfx_path("res://assets/audio/sfx/impact_heavy.ogg", 0.08, 1.0)
	if _target != null and global_position.distance_to(_target.global_position) <= 92.0:
		var target_z := (_target as BaseHero).z_height if _target is BaseHero else 0.0
		if target_z < 12.0 and _target.has_node("HealthComponent"):
			var dmg_mult := GameManager.difficulty.enemy_damage_mult if GameManager.difficulty else 1.0
			(_target.get_node("HealthComponent") as HealthComponent).take_damage(base_damage * dmg_mult)
	var vfx_path := "res://assets/sprites/vfx/ult_vfx_thrain.png"
	if ResourceLoader.exists(vfx_path) and get_parent() != null:
		var spr := Sprite2D.new()
		spr.texture = load(vfx_path) as Texture2D
		spr.global_position = global_position
		spr.z_index = 20
		spr.scale = Vector2(0.32, 0.32)
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		spr.material = mat
		get_parent().add_child(spr)
		var tw := spr.create_tween().set_parallel(true)
		tw.tween_property(spr, "scale", Vector2(1.2, 1.2), 0.38)
		tw.tween_property(spr, "modulate:a", 0.0, 0.38)
		tw.chain().tween_callback(spr.queue_free)
