class_name BaseHero
extends CharacterBody2D

## Base 2.5D Hack & Slash hero controller with simulated Z-axis jumping,
## dash afterimages, and hero-specific 4-ability kits + Combo-charged Ultimate.

signal skill_cooldown_updated(skill_name: String, remaining: float, total: float)
signal flask_changed(charges: int, max_charges: int)

const PROJECTILE_SCENE := preload("res://scenes/combat/Projectile.tscn")

@export var stats: HeroStats
@export var jump_force: float = 220.0
@export var gravity_z: float = 650.0
@export var dash_speed: float = 360.0
@export var dash_duration: float = 0.18
@export var dash_cooldown: float = 0.85
@export var skill_1_cooldown: float = 3.5

@onready var visual_root: Node2D = $VisualRoot
@onready var body_poly: Sprite2D = $VisualRoot/BodyPlaceholder
@onready var weapon_pivot: Node2D = $VisualRoot/WeaponPivot
@onready var weapon_sprite: Sprite2D = $VisualRoot/WeaponPivot/WeaponSprite
@onready var slash_arc: Sprite2D = $VisualRoot/SlashArc
@onready var shadow_poly: Polygon2D = $Shadow
@onready var health_component: HealthComponent = $HealthComponent
@onready var combo_system: ComboSystem = $ComboSystem
@onready var attack_hitbox: HitboxComponent = $VisualRoot/AttackHitbox
@onready var attack_shape: CollisionShape2D = $VisualRoot/AttackHitbox/CollisionShape2D
@onready var cam: Camera2D = $Camera2D

var facing_dir: Vector2 = Vector2.RIGHT
var z_height: float = 0.0
var z_velocity: float = 0.0

var _combo_step: int = 0
var _combo_reset_timer: float = 0.0
var _attack_timer: float = 0.0
var _dash_timer: float = 0.0
var _dash_cd_timer: float = 0.0
var _skill_1_cd_timer: float = 0.0
var _ultimate_buff_timer: float = 0.0
var _lifesteal_timer: float = 0.0
var _afterimage_timer: float = 0.0
var _shake_strength: float = 0.0
var _anim_timer: float = 0.0
var _has_anim_sheet: bool = false
var _attack_duration: float = 0.18
var _idle_texture: Texture2D = null
var _anim_texture: Texture2D = null
var _buffered_action: String = ""
var _buffer_timer: float = 0.0
var _is_air_slamming: bool = false
var _perfect_dodge_cd: float = 0.0
var _last_enemy_dodge_check: float = 0.0
var _footstep_timer: float = 0.0
var _ult_aura_ring: Line2D = null
var flask_charges: int = 3
var max_flask_charges: int = 3

func try_use_flask() -> bool:
	if flask_charges <= 0 or health_component == null:
		return false
	if health_component.current_hp >= health_component.max_hp - 1.0:
		return false
	flask_charges -= 1
	flask_changed.emit(flask_charges, max_flask_charges)
	var heal_amt := health_component.max_hp * 0.40
	health_component.heal(heal_amt)
	AudioManager.play_sfx_path("res://assets/audio/sfx/coins_reward.ogg", 0.08, 1.5)
	body_poly.modulate = Color(0.45, 1.45, 0.72)
	get_tree().create_timer(0.22).timeout.connect(func():
		if is_instance_valid(body_poly):
			body_poly.modulate = Color.WHITE
	)
	_spawn_floating_text("+%d HP" % int(round(heal_amt)), Color(0.38, 0.96, 0.56), 13)
	return true

func refill_flasks() -> void:
	flask_charges = max_flask_charges
	flask_changed.emit(flask_charges, max_flask_charges)

func _ready() -> void:
	if GameManager.use_pending_spawn:
		global_position = GameManager.pending_spawn_pos
		GameManager.use_pending_spawn = false
	if stats == null and GameManager.selected_hero != null:
		stats = GameManager.selected_hero
	if stats != null:
		health_component.setup(stats.max_hp, stats.defense)
		combo_system.charge_required = stats.ultimate_charge_required
		var anim_sheet_path := "res://assets/sprites/heroes/hero_%s_sheet.png" % stats.hero_id
		var sheet_path := "res://assets/sprites/heroes/hero_%s.png" % stats.hero_id
		if ResourceLoader.exists(sheet_path):
			_idle_texture = load(sheet_path) as Texture2D
		if ResourceLoader.exists(anim_sheet_path):
			_anim_texture = load(anim_sheet_path) as Texture2D
			_has_anim_sheet = true
		var slash_map := {
			"kaelen": "res://assets/sprites/vfx/slash_fire.png",
			"lyra": "res://assets/sprites/vfx/slash_shadow.png",
			"seraphina": "res://assets/sprites/vfx/slash_frost.png",
			"thrain": "res://assets/sprites/vfx/slash_gold.png",
			"sylvan": "res://assets/sprites/vfx/slash_emerald.png",
			"valeria": "res://assets/sprites/vfx/slash_blood.png",
			"eldrin": "res://assets/sprites/vfx/slash_chrono.png"
		}
		var sl_path := String(slash_map.get(stats.hero_id, "res://assets/sprites/vfx/slash_crimson.png"))
		if ResourceLoader.exists(sl_path):
			slash_arc.texture = load(sl_path) as Texture2D

		if _idle_texture != null:
			body_poly.texture = _idle_texture
			body_poly.hframes = 1
			body_poly.vframes = 1
			body_poly.frame = 0
		elif _anim_texture != null:
			body_poly.texture = _anim_texture
			body_poly.hframes = 4
			body_poly.vframes = 2
			body_poly.frame = 4
		var wpn_path := "res://assets/sprites/weapons/wpn_%s.png" % stats.hero_id
		if ResourceLoader.exists(wpn_path):
			weapon_sprite.texture = load(wpn_path) as Texture2D
		attack_hitbox.damage = stats.attack
		attack_hitbox.crit_chance = stats.crit_chance

	attack_shape.disabled = true
	slash_arc.visible = false
	attack_hitbox.hit_landed.connect(_on_attack_hit_landed)
	combo_system.ultimate_ready.connect(_on_ultimate_ready)
	health_component.damaged.connect(_on_hero_damaged)
	health_component.died.connect(_on_died)
	GameManager.equipment_changed.connect(_apply_equipment_stats)
	_apply_equipment_stats()

func _physics_process(delta: float) -> void:
	_update_timers(delta)
	_handle_jump_z(delta)
	_handle_actions()
	_handle_movement(delta)
	_update_sprite_animation(delta)

func _update_sprite_animation(delta: float) -> void:
	_anim_timer += delta
	body_poly.rotation = 0.0
	if _has_anim_sheet:
		body_poly.position = Vector2(0.0, -14.0)
		if _attack_timer > 0.0:
			if body_poly.texture != _anim_texture:
				body_poly.texture = _anim_texture
				body_poly.hframes = 4
				body_poly.vframes = 2
			var prog: float = clampf(1.0 - (_attack_timer / maxf(_attack_duration, 0.01)), 0.0, 0.99)
			var atk_idx: int = clampi(int(prog * 4.0), 0, 3)
			body_poly.frame = 4 + atk_idx
			body_poly.scale = Vector2(0.56, 0.56)
		elif velocity.length() > 10.0:
			if body_poly.texture != _anim_texture:
				body_poly.texture = _anim_texture
				body_poly.hframes = 4
				body_poly.vframes = 2
			body_poly.frame = int(_anim_timer * 10.0) % 4
			body_poly.scale = Vector2(0.56, 0.56)
		else:
			if _idle_texture != null:
				if body_poly.texture != _idle_texture:
					body_poly.texture = _idle_texture
					body_poly.hframes = 1
					body_poly.vframes = 1
				body_poly.frame = 0
			elif _anim_texture != null:
				if body_poly.texture != _anim_texture:
					body_poly.texture = _anim_texture
					body_poly.hframes = 4
					body_poly.vframes = 2
				body_poly.frame = 4
			body_poly.scale = Vector2(0.56, 0.56 + sin(_anim_timer * 3.0) * 0.015)
		return
	if _attack_timer > 0.0:
		body_poly.position = Vector2(4.0, -14.0)
		body_poly.scale = Vector2(0.58, 0.54)
	elif velocity.length() > 10.0:
		body_poly.position = Vector2(0.0, -14.0 - absf(sin(_anim_timer * 14.0)) * 2.5)
		body_poly.scale = Vector2(0.56, 0.56)
	else:
		body_poly.position = Vector2(0.0, -14.0)
		body_poly.scale = Vector2(0.56, 0.56 + sin(_anim_timer * 3.0) * 0.015)

func _update_timers(delta: float) -> void:
	if _combo_reset_timer > 0.0:
		_combo_reset_timer -= delta
		if _combo_reset_timer <= 0.0:
			_combo_step = 0

	if _attack_timer > 0.0:
		_attack_timer -= delta
		if _attack_timer <= 0.0:
			attack_shape.disabled = true
			slash_arc.visible = false

	if _dash_timer > 0.0:
		_dash_timer -= delta
		_afterimage_timer -= delta
		if _afterimage_timer <= 0.0:
			_spawn_afterimage()
			_afterimage_timer = 0.05
		if _dash_timer <= 0.0:
			health_component.is_invulnerable = false

	if _dash_cd_timer > 0.0:
		_dash_cd_timer = maxf(0.0, _dash_cd_timer - delta)
		skill_cooldown_updated.emit("dash", _dash_cd_timer, dash_cooldown)

	if _skill_1_cd_timer > 0.0:
		_skill_1_cd_timer = maxf(0.0, _skill_1_cd_timer - delta)
		skill_cooldown_updated.emit("skill_1", _skill_1_cd_timer, skill_1_cooldown)

	if _ultimate_buff_timer > 0.0:
		_ultimate_buff_timer -= delta

	if _lifesteal_timer > 0.0:
		_lifesteal_timer -= delta

	# Rotating elemental aura ring during Ultimate / Blood Pact buff
	var buff_active := (_ultimate_buff_timer > 0.0 or _lifesteal_timer > 0.0)
	if buff_active:
		if _ult_aura_ring == null:
			_ult_aura_ring = Line2D.new()
			_ult_aura_ring.z_index = -1
			_ult_aura_ring.width = 2.6
			var pts := PackedVector2Array()
			for i in range(19):
				var a := float(i) * TAU / 18.0
				pts.append(Vector2(cos(a) * 24.0, sin(a) * 11.0))
			_ult_aura_ring.points = pts
			add_child(_ult_aura_ring)
		_ult_aura_ring.visible = true
		_ult_aura_ring.rotation += 4.5 * delta
		_ult_aura_ring.default_color = Color(1.0, 0.20, 0.30, 0.78) if _lifesteal_timer > 0.0 else Color(1.0, 0.80, 0.22, 0.82)
	elif _ult_aura_ring != null:
		_ult_aura_ring.visible = false

	if _shake_strength > 0.1:
		cam.offset = Vector2(randf_range(-_shake_strength, _shake_strength), randf_range(-_shake_strength, _shake_strength))
		_shake_strength = lerpf(_shake_strength, 0.0, 14.0 * delta)
	elif cam.offset != Vector2.ZERO:
		cam.offset = Vector2.ZERO

	if _buffer_timer > 0.0:
		_buffer_timer = maxf(0.0, _buffer_timer - delta)
		if _buffer_timer <= 0.0:
			_buffered_action = ""

	if _perfect_dodge_cd > 0.0:
		_perfect_dodge_cd = maxf(0.0, _perfect_dodge_cd - delta)

func _handle_jump_z(delta: float) -> void:
	if Input.is_action_just_pressed("jump") and z_height <= 0.0:
		z_velocity = jump_force
		AudioManager.play_sfx_path("res://assets/audio/sfx/dash_whoosh.ogg", 0.14, -6.5)

	if z_height > 0.0 or z_velocity > 0.0:
		z_height += z_velocity * delta
		z_velocity -= gravity_z * delta
		if z_height <= 0.0:
			z_height = 0.0
			z_velocity = 0.0
			if _is_air_slamming:
				_is_air_slamming = false
				_detonate_air_slam()
			else:
				AudioManager.play_sfx_path("res://assets/audio/sfx/impact_heavy.ogg", 0.10, -11.0)

	visual_root.position.y = -z_height
	var shadow_scale := clampf(1.0 - (z_height / 140.0), 0.45, 1.0)
	shadow_poly.scale = Vector2(shadow_scale, shadow_scale)

func _handle_movement(_delta: float) -> void:
	if _dash_timer > 0.0:
		velocity = facing_dir * dash_speed
		move_and_slide()
		_check_perfect_dodge()
		return

	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input_dir == Vector2.ZERO and GameManager.touch_move_vector != Vector2.ZERO:
		input_dir = GameManager.touch_move_vector

	if input_dir != Vector2.ZERO:
		facing_dir = input_dir.normalized()
		var speed := _get_total_speed()
		if _attack_timer > 0.0:
			speed *= 0.45
		velocity = facing_dir * speed
		visual_root.scale.x = -1.0 if facing_dir.x < -0.1 else 1.0
		if z_height <= 0.0:
			_footstep_timer -= _delta
			if _footstep_timer <= 0.0:
				_footstep_timer = 0.30
				var cur_scene := get_tree().current_scene
				var sn := String(cur_scene.name) if cur_scene else ""
				var step_pool: Array[String] = ["res://assets/audio/sfx/step_stone_1.ogg", "res://assets/audio/sfx/step_stone_2.ogg", "res://assets/audio/sfx/step_stone_3.ogg"]
				if sn.begins_with("Map1") or sn.begins_with("Map2") or sn.begins_with("Map5"):
					step_pool = ["res://assets/audio/sfx/step_grass_1.ogg", "res://assets/audio/sfx/step_grass_2.ogg"]
				elif sn.begins_with("Map7") or sn.begins_with("Map9"):
					step_pool = ["res://assets/audio/sfx/step_ash_1.ogg", "res://assets/audio/sfx/step_ash_2.ogg"]
				AudioManager.play_sfx_path(step_pool[randi() % step_pool.size()], 0.14, -13.0)
				_spawn_dust_puff(global_position + Vector2(0.0, 4.0), 3)
	else:
		velocity = Vector2.ZERO
		_footstep_timer = 0.08

	move_and_slide()

func _handle_actions() -> void:
	if Input.is_action_just_pressed("use_flask") if InputMap.has_action("use_flask") else false:
		try_use_flask()
	# Input buffering so rapid mobile taps execute as soon as recovery ends
	if Input.is_action_just_pressed("dash"):
		_buffered_action = "dash"
		_buffer_timer = 0.12
	elif Input.is_action_just_pressed("attack"):
		_buffered_action = "attack"
		_buffer_timer = 0.12
	elif Input.is_action_just_pressed("skill_1"):
		_buffered_action = "skill_1"
		_buffer_timer = 0.12
	elif Input.is_action_just_pressed("ultimate"):
		_buffered_action = "ultimate"
		_buffer_timer = 0.12

	if _buffered_action == "dash" and _dash_cd_timer <= 0.0:
		_buffered_action = ""
		_buffer_timer = 0.0
		_perform_dash()
	elif _buffered_action == "attack":
		if z_height > 10.0 and not _is_air_slamming:
			_buffered_action = ""
			_buffer_timer = 0.0
			_is_air_slamming = true
			z_velocity = -420.0
			AudioManager.play_sfx_path("res://assets/audio/sfx/dash_whoosh.ogg", 0.12, -1.0)
		elif _attack_timer <= 0.08:
			_buffered_action = ""
			_buffer_timer = 0.0
			_perform_basic_attack()
	elif _buffered_action == "skill_1" and _skill_1_cd_timer <= 0.0:
		_buffered_action = ""
		_buffer_timer = 0.0
		_perform_skill_1()
	elif _buffered_action == "ultimate" and combo_system.is_ultimate_ready():
		_buffered_action = ""
		_buffer_timer = 0.0
		_perform_ultimate()

func _apply_soft_auto_aim(max_range: float = 175.0) -> void:
	var best_enemy: Node2D = null
	var best_dist := max_range
	for n in get_parent().get_children():
		if n is BaseEnemy and is_instance_valid(n):
			var d := global_position.distance_to((n as Node2D).global_position)
			if d < best_dist:
				best_dist = d
				best_enemy = n as Node2D
	if best_enemy != null:
		var dir := (best_enemy.global_position - global_position).normalized()
		if dir.length_squared() > 0.01:
			facing_dir = dir
			visual_root.scale.x = -1.0 if facing_dir.x < -0.1 else 1.0

func _check_perfect_dodge() -> void:
	if _perfect_dodge_cd > 0.0 or get_parent() == null:
		return
	for n in get_parent().get_children():
		if n is Projectile and not (n as Projectile).is_player_projectile:
			if global_position.distance_to((n as Node2D).global_position) <= 28.0:
				_trigger_perfect_dodge()
				return
		elif n is BaseEnemy:
			var e := n as BaseEnemy
			if not e.is_boss_enemy and e._attack_anim_timer > 0.0 and global_position.distance_to(e.global_position) <= 36.0:
				_trigger_perfect_dodge()
				return

func _trigger_perfect_dodge() -> void:
	_perfect_dodge_cd = 0.75
	GameManager.run_perfect_dodges += 1
	if GameManager.run_perfect_dodges >= 3:
		GameManager.unlock_achievement("dodge_master")
	combo_system.add_bonus_charge(15.0)
	GameManager.trigger_hitstop(0.32, 0.09)
	AudioManager.play_sfx_path("res://assets/audio/sfx/perfect_dodge.ogg", 0.08, 1.0)
	_shake_strength = maxf(_shake_strength, 2.5)
	body_poly.modulate = Color(0.45, 1.35, 1.55)
	get_tree().create_timer(0.18).timeout.connect(func():
		if is_instance_valid(body_poly):
			body_poly.modulate = Color.WHITE
	)
	var is_es := TranslationServer.get_locale().begins_with("es")
	_spawn_floating_text("¡ESQUIVA!" if is_es else "DODGE!", Color(0.38, 0.94, 1.0), 13)

func _detonate_air_slam() -> void:
	_shake_strength = maxf(_shake_strength, 5.2)
	AudioManager.play_sfx_path("res://assets/audio/sfx/impact_heavy.ogg", 0.08, 1.0)
	# Persistent fading scorch crater on the ground
	if get_parent() != null:
		var cr := Polygon2D.new()
		cr.global_position = global_position + Vector2(0.0, 4.0)
		cr.z_index = -8
		var cpts := PackedVector2Array()
		for i in range(12):
			var a := float(i) * TAU / 12.0
			cpts.append(Vector2(cos(a) * 34.0, sin(a) * 15.0))
		cr.polygon = cpts
		cr.color = Color(0.08, 0.06, 0.05, 0.55)
		get_parent().add_child(cr)
		var ctw := cr.create_tween()
		ctw.tween_interval(8.0)
		ctw.tween_property(cr, "modulate:a", 0.0, 4.0)
		ctw.chain().tween_callback(cr.queue_free)
	var sp := CPUParticles2D.new()
	sp.global_position = global_position
	sp.z_index = 22
	sp.one_shot = true
	sp.explosiveness = 1.0
	sp.amount = 16
	sp.lifetime = 0.38
	sp.spread = 180.0
	sp.initial_velocity_min = 45.0
	sp.initial_velocity_max = 120.0
	sp.gravity = Vector2(0.0, 140.0)
	sp.scale_amount_min = 2.5
	sp.scale_amount_max = 5.0
	sp.color = Color(0.95, 0.85, 0.55, 0.92)
	get_parent().add_child(sp)
	sp.emitting = true
	get_tree().create_timer(0.55).timeout.connect(sp.queue_free)

	var slam_dmg := _get_total_attack() * 1.65
	var crit_ch := _get_total_crit()
	for n in get_parent().get_children():
		if n is BaseEnemy and global_position.distance_to((n as Node2D).global_position) <= 80.0:
			var e := n as BaseEnemy
			var is_crit := randf() <= crit_ch
			var dmg := slam_dmg * (1.8 if is_crit else 1.0)
			e.health_component.take_damage(dmg, is_crit)
			e._on_hit_received({"damage": dmg, "is_crit": is_crit, "origin": global_position, "knockback": 190.0})
			combo_system.register_hit(4.0)

func _spawn_floating_text(txt: String, col: Color, font_sz: int = 12) -> void:
	var lbl := Label.new()
	lbl.text = txt
	lbl.z_index = 58
	lbl.global_position = global_position + Vector2(-18.0, -44.0)
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06))
	lbl.add_theme_constant_override("outline_size", 2)
	get_parent().add_child(lbl)
	var tw := lbl.create_tween().set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 26.0, 0.65)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.65)
	tw.chain().tween_callback(lbl.queue_free)

func _hero_id() -> String:
	return stats.hero_id if stats else "kaelen"

func _perform_dash() -> void:
	_dash_timer = dash_duration
	_dash_cd_timer = dash_cooldown
	_afterimage_timer = 0.0
	health_component.is_invulnerable = true
	AudioManager.play_sfx_path("res://assets/audio/sfx/dash_whoosh.ogg", 0.10, -2.0)

	if _hero_id() == "sylvan":
		_spawn_projectile(facing_dir * -1.0 if false else facing_dir, _get_total_attack() * 0.7, Color(0.4, 0.95, 0.45), 310.0, 0)

func _perform_basic_attack() -> void:
	_apply_soft_auto_aim(175.0)
	_combo_step = (_combo_step % 3) + 1
	_combo_reset_timer = 0.75
	_attack_duration = 0.18
	_attack_timer = _attack_duration

	var hid := _hero_id()
	var base_atk := _get_total_attack()
	var buff_mult := 1.35 if _ultimate_buff_timer > 0.0 else 1.0
	var combo_mult := 1.0 + (_combo_step - 1) * 0.20
	var final_atk := base_atk * combo_mult * buff_mult

	var atk_sfx := {
		"kaelen": "res://assets/audio/sfx/sword_slash.ogg",
		"lyra": "res://assets/audio/sfx/dagger_swing.wav",
		"seraphina": "res://assets/audio/sfx/fire_cast.ogg",
		"thrain": "res://assets/audio/sfx/hammer_swing.wav",
		"sylvan": "res://assets/audio/sfx/bow_shot.ogg",
		"valeria": "res://assets/audio/sfx/whip_slash.wav",
		"eldrin": "res://assets/audio/sfx/arcane_zap.ogg"
	}
	AudioManager.play_sfx_path(String(atk_sfx.get(hid, "res://assets/audio/sfx/sword_slash.ogg")), 0.12, -1.0)
	_swing_weapon()

	# Ranged basic attackers: Seraphina & Sylvan
	if hid == "seraphina":
		_spawn_projectile(facing_dir, final_atk, Color(0.25, 0.85, 1.0), 250.0, 0)
		return
	elif hid == "sylvan":
		var pierce := 2 if _combo_step == 3 else 0
		_spawn_projectile(facing_dir, final_atk, Color(0.45, 0.95, 0.45), 320.0, pierce)
		return

	# Melee heroes + Ultimate projectile waves for Kaelen/Thrain
	attack_hitbox.damage = final_atk
	attack_hitbox.crit_chance = _get_total_crit()
	attack_hitbox.is_heavy_attack = (_combo_step == 3)
	slash_arc.modulate = Color(1.0, 0.65, 0.25, 0.95) if _ultimate_buff_timer > 0.0 else Color(1.0, 1.0, 1.0, 0.95)
	slash_arc.visible = true
	attack_shape.disabled = false

	if _ultimate_buff_timer > 0.0 and (hid == "kaelen" or hid == "thrain"):
		_spawn_projectile(facing_dir, final_atk * 0.65, Color(1.0, 0.5, 0.15), 240.0, 1)

func _spawn_skill_vfx(hid: String, is_ult: bool) -> void:
	var skill_map := {
		"kaelen": "res://assets/sprites/vfx/skill_vfx_fire.png",
		"lyra": "res://assets/sprites/vfx/skill_vfx_shadow.png",
		"seraphina": "res://assets/sprites/vfx/skill_vfx_frost.png",
		"thrain": "res://assets/sprites/vfx/skill_vfx_radiant.png",
		"sylvan": "res://assets/sprites/vfx/skill_vfx_emerald.png",
		"valeria": "res://assets/sprites/vfx/skill_vfx_blood.png",
		"eldrin": "res://assets/sprites/vfx/skill_vfx_chrono.png"
	}
	var ult_map := {
		"kaelen": "res://assets/sprites/vfx/ult_vfx_kaelen.png",
		"lyra": "res://assets/sprites/vfx/ult_vfx_lyra.png",
		"seraphina": "res://assets/sprites/vfx/ult_vfx_seraphina.png",
		"thrain": "res://assets/sprites/vfx/ult_vfx_thrain.png",
		"sylvan": "res://assets/sprites/vfx/ult_vfx_sylvan.png",
		"valeria": "res://assets/sprites/vfx/ult_vfx_valeria.png",
		"eldrin": "res://assets/sprites/vfx/ult_vfx_eldrin.png"
	}
	var table := ult_map if is_ult else skill_map
	var path := String(table.get(hid, "res://assets/sprites/vfx/skill_vfx_fire.png"))
	if not ResourceLoader.exists(path):
		return
	var spr := Sprite2D.new()
	spr.texture = load(path) as Texture2D
	spr.z_index = 25
	spr.global_position = global_position + (facing_dir * 26.0 if not is_ult else Vector2.ZERO)
	spr.modulate = Color(1.0, 1.0, 1.0, 0.94)
	var start_s := 0.38 if not is_ult else 0.45
	var end_s := 1.10 if not is_ult else 1.85
	spr.scale = Vector2(start_s, start_s)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	spr.material = mat
	get_parent().add_child(spr)

	var dur := 0.38 if not is_ult else 0.56
	var tw := spr.create_tween().set_parallel(true)
	tw.tween_property(spr, "scale", Vector2(end_s, end_s), dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(spr, "rotation", spr.rotation + (PI * 0.72 if is_ult else PI * 0.3), dur)
	tw.tween_property(spr, "modulate:a", 0.0, dur).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(spr.queue_free)

	# Secondary crisp SDXL burst layer for richer skill & ultimate animation
	var burst_map := {
		"seraphina": "res://assets/sprites/vfx/vfx_impact_frost.png",
		"thrain": "res://assets/sprites/vfx/vfx_slash_holy.png",
		"eldrin": "res://assets/sprites/vfx/vfx_shockwave_arcane.png"
	}
	var burst_path := String(burst_map.get(hid, "res://assets/sprites/vfx/vfx_shockwave_arcane.png" if is_ult else ""))
	if not burst_path.is_empty() and ResourceLoader.exists(burst_path):
		var bspr := Sprite2D.new()
		bspr.texture = load(burst_path) as Texture2D
		bspr.z_index = 26
		bspr.global_position = global_position + (facing_dir * 20.0 if not is_ult else Vector2.ZERO)
		bspr.scale = Vector2(0.28, 0.28)
		bspr.modulate = Color(1.0, 1.0, 1.0, 0.90)
		var bmat := CanvasItemMaterial.new()
		bmat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		bspr.material = bmat
		get_parent().add_child(bspr)
		var b_dur := 0.44 if is_ult else 0.32
		var b_end := 1.55 if is_ult else 0.95
		var btw := bspr.create_tween().set_parallel(true)
		btw.tween_property(bspr, "scale", Vector2(b_end, b_end), b_dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		btw.tween_property(bspr, "rotation", bspr.rotation - (0.85 if is_ult else 0.40), b_dur)
		btw.tween_property(bspr, "modulate:a", 0.0, b_dur).set_ease(Tween.EASE_IN)
		btw.chain().tween_callback(bspr.queue_free)

func _perform_skill_1() -> void:
	_apply_soft_auto_aim(220.0)
	_skill_1_cd_timer = skill_1_cooldown
	_attack_duration = 0.22
	_attack_timer = _attack_duration
	var hid := _hero_id()
	var base_atk := _get_total_attack()
	var sk_sfx := "res://assets/audio/sfx/skill_%s.ogg" % hid
	AudioManager.play_sfx_path(sk_sfx if ResourceLoader.exists(sk_sfx) else "res://assets/audio/sfx/impact_heavy.ogg", 0.08, 0.0)
	_spawn_skill_vfx(hid, false)

	match hid:
		"lyra":
			# 5-dagger fan
			for angle_deg in [-24.0, -12.0, 0.0, 12.0, 24.0]:
				_spawn_projectile(facing_dir.rotated(deg_to_rad(angle_deg)), base_atk * 0.75, Color(0.75, 0.45, 1.0), 300.0, 0)
		"seraphina":
			# 8-way Frost Nova
			for i in range(8):
				_spawn_projectile(Vector2.RIGHT.rotated(i * TAU / 8.0), base_atk * 1.1, Color(0.35, 0.9, 1.0), 210.0, 1)
		"sylvan":
			# Piercing root volley
			_spawn_projectile(facing_dir, base_atk * 1.6, Color(0.25, 0.85, 0.35), 290.0, 4)
		"thrain":
			# Stone Skin heal + heavy slam
			health_component.heal(health_component.max_hp * 0.20)
			_trigger_melee_burst(base_atk * 1.8, Color(0.95, 0.65, 0.2, 0.95))
		"valeria":
			# Blood Pact: spend 10% HP for 4s lifesteal
			health_component.current_hp = maxf(1.0, health_component.current_hp * 0.90)
			health_component.health_changed.emit(health_component.current_hp, health_component.max_hp)
			_lifesteal_timer = 4.0
			_trigger_melee_burst(base_atk * 1.75, Color(0.9, 0.15, 0.25, 0.95))
		_:
			# Kaelen / Eldrin heavy slam
			_trigger_melee_burst(base_atk * 1.85, Color(0.95, 0.25, 0.25, 0.95))

func _perform_ultimate() -> void:
	if not combo_system.consume_ultimate():
		return
	var hid := _hero_id()
	var base_atk := _get_total_attack()
	var ult_sfx := "res://assets/audio/sfx/ult_%s.ogg" % hid
	AudioManager.play_sfx_path(ult_sfx if ResourceLoader.exists(ult_sfx) else "res://assets/audio/sfx/explosion_blast.ogg", 0.05, 1.5)
	_spawn_skill_vfx(hid, true)
	_shake_strength = 6.5

	match hid:
		"lyra":
			_attack_duration = 0.24
			_attack_timer = _attack_duration
			for i in range(12):
				_spawn_projectile(Vector2.RIGHT.rotated(i * TAU / 12.0), base_atk * 1.5, Color(0.8, 0.4, 1.0), 340.0, 1)
		"seraphina":
			_attack_duration = 0.24
			_attack_timer = _attack_duration
			for i in range(14):
				_spawn_projectile(Vector2.RIGHT.rotated(i * TAU / 14.0), base_atk * 1.6, Color(0.3, 0.95, 1.0), 230.0, 2)
		"sylvan":
			_attack_duration = 0.24
			_attack_timer = _attack_duration
			_spawn_projectile(facing_dir, base_atk * 3.5, Color(1.0, 0.95, 0.35), 380.0, 8)
			health_component.heal(health_component.max_hp * 0.25)
		"valeria":
			_lifesteal_timer = 5.0
			_trigger_melee_burst(base_atk * 3.0, Color(0.95, 0.15, 0.3, 1.0))
			health_component.heal(health_component.max_hp * 0.20)
		_:
			_ultimate_buff_timer = 6.0
			_trigger_melee_burst(base_atk * 3.0, Color(1.0, 0.85, 0.15, 1.0))

func _trigger_melee_burst(dmg: float, arc_color: Color) -> void:
	_attack_duration = 0.25
	_attack_timer = _attack_duration
	_swing_weapon()
	attack_hitbox.damage = dmg
	attack_hitbox.crit_chance = _get_total_crit()
	attack_hitbox.is_heavy_attack = true
	slash_arc.modulate = arc_color
	slash_arc.visible = true
	attack_shape.disabled = false

func _swing_weapon() -> void:
	weapon_pivot.rotation = -1.15
	var tw := weapon_pivot.create_tween()
	tw.tween_property(weapon_pivot, "rotation", 1.15, 0.14)
	tw.tween_property(weapon_pivot, "rotation", 0.0, 0.12)

func _spawn_projectile(dir: Vector2, dmg: float, color: Color, spd: float, pierce: int) -> void:
	var proj := PROJECTILE_SCENE.instantiate() as Projectile
	proj.is_player_projectile = true
	proj.global_position = global_position + Vector2(0, -8)
	proj.hit_target.connect(func(_t): combo_system.register_hit())
	get_parent().add_child(proj)
	proj.setup(dir, dmg, _get_total_crit(), color, spd, pierce)

func _spawn_afterimage() -> void:
	var ghost := Sprite2D.new()
	ghost.texture = body_poly.texture
	ghost.hframes = body_poly.hframes
	ghost.vframes = body_poly.vframes
	ghost.frame = body_poly.frame
	ghost.position = visual_root.global_position + body_poly.position
	ghost.scale = Vector2(visual_root.scale.x * body_poly.scale.x, body_poly.scale.y)
	ghost.modulate = Color(body_poly.modulate.r, body_poly.modulate.g, body_poly.modulate.b, 0.45)
	get_parent().add_child(ghost)
	var tw := ghost.create_tween()
	tw.tween_property(ghost, "modulate:a", 0.0, 0.22)
	tw.finished.connect(ghost.queue_free)

func _apply_equipment_stats() -> void:
	if stats == null:
		return
	var bonus_hp := float(GameManager.perm_upgrades.get("vitality", 0)) * 15.0
	var bonus_def := 0.0
	var m := GameManager.get_hero_mastery(stats.hero_id)
	var surv_rank := int(m.get("survival", 0))
	bonus_hp += float(surv_rank) * 20.0
	bonus_def += float(surv_rank) * 3.0
	if GameManager.equipped_armor:
		bonus_hp += GameManager.equipped_armor.bonus_hp
		bonus_def += GameManager.equipped_armor.bonus_def
	if GameManager.equipped_accessory:
		bonus_hp += GameManager.equipped_accessory.bonus_hp
		bonus_def += GameManager.equipped_accessory.bonus_def
	for b in GameManager.active_boons:
		bonus_hp += b.add_hp
	var prev_ratio := health_component.current_hp / maxf(health_component.max_hp, 1.0)
	health_component.max_hp = stats.max_hp + bonus_hp
	health_component.defense = stats.defense + bonus_def
	health_component.current_hp = clampf(health_component.max_hp * prev_ratio, 1.0, health_component.max_hp)
	health_component.health_changed.emit(health_component.current_hp, health_component.max_hp)

func _get_total_attack() -> float:
	var base_atk := (stats.attack if stats else 20.0) + float(GameManager.perm_upgrades.get("might", 0)) * 3.0
	if GameManager.equipped_weapon:
		base_atk += GameManager.equipped_weapon.bonus_attack
	if GameManager.equipped_accessory:
		base_atk += GameManager.equipped_accessory.bonus_atk
	var pct := 1.0
	if stats != null:
		var m := GameManager.get_hero_mastery(stats.hero_id)
		pct += float(m.get("offense", 0)) * 0.06
	for b in GameManager.active_boons:
		pct += b.add_atk_pct
	return base_atk * pct

func _get_total_crit() -> float:
	var base_crit := stats.crit_chance if stats else 0.10
	if stats != null:
		var m := GameManager.get_hero_mastery(stats.hero_id)
		base_crit += float(m.get("offense", 0)) * 0.02
	if GameManager.equipped_weapon:
		base_crit += GameManager.equipped_weapon.bonus_crit
	if GameManager.equipped_accessory:
		base_crit += GameManager.equipped_accessory.bonus_crit
	for b in GameManager.active_boons:
		base_crit += b.add_crit
	if combo_system != null:
		base_crit += combo_system.get_crit_bonus()
	return clampf(base_crit, 0.0, 1.0)

func _get_total_speed() -> float:
	var base_spd := (stats.move_speed if stats else 150.0) + float(GameManager.perm_upgrades.get("swiftness", 0)) * 10.0
	if GameManager.equipped_accessory:
		base_spd += GameManager.equipped_accessory.bonus_spd
	var pct := 1.0
	if stats != null:
		var m := GameManager.get_hero_mastery(stats.hero_id)
		pct += float(m.get("tech", 0)) * 0.08
	for b in GameManager.active_boons:
		pct += b.add_spd_pct
	return base_spd * pct

func _spawn_dust_puff(pos: Vector2, amt: int = 4) -> void:
	if get_parent() == null:
		return
	var d := CPUParticles2D.new()
	d.global_position = pos
	d.z_index = -1
	d.one_shot = true
	d.explosiveness = 1.0
	d.amount = amt
	d.lifetime = 0.32
	d.spread = 180.0
	d.initial_velocity_min = 12.0
	d.initial_velocity_max = 30.0
	d.gravity = Vector2(0.0, -14.0)
	d.scale_amount_min = 2.0
	d.scale_amount_max = 3.5
	d.color = Color(0.76, 0.70, 0.58, 0.52)
	get_parent().add_child(d)
	d.emitting = true
	get_tree().create_timer(0.45).timeout.connect(d.queue_free)

func _apply_hero_status_to_target(target: Node2D) -> void:
	if not (target is BaseEnemy):
		return
	var e := target as BaseEnemy
	match _hero_id():
		"kaelen": e.apply_status("burn", 3.2)
		"seraphina": e.apply_status("slow", 2.8)
		"sylvan": e.apply_status("poison", 3.5)
		"valeria": e.apply_status("bleed", 3.2)
		"thrain":
			if randf() < 0.35 or _combo_step == 3:
				e.apply_status("stun", 0.55)
		"lyra": e.apply_status("mark", 3.5)
		"eldrin": e.apply_status("slow", 3.0)

func _on_attack_hit_landed(_target: Node2D, final_damage: float, _is_crit: bool) -> void:
	_apply_hero_status_to_target(_target)
	var ult_bonus := 0.0
	var lifesteal_pct := 0.15 if _lifesteal_timer > 0.0 else 0.0
	for b in GameManager.active_boons:
		ult_bonus += 8.0 * b.add_ult_charge_mult
		lifesteal_pct += b.add_lifesteal
	combo_system.register_hit(ult_bonus)
	if lifesteal_pct > 0.0:
		health_component.heal(final_damage * lifesteal_pct)

func _on_ultimate_ready() -> void:
	AudioManager.play_sfx_path("res://assets/audio/sfx/loot_pickup.wav", 0.04, 1.5)
	_spawn_floating_text("¡ULTIMATE!" if TranslationServer.get_locale().begins_with("es") else "ULTIMATE!", Color(1.0, 0.88, 0.24), 13)

func _on_hero_damaged(amount: float, _is_crit: bool) -> void:
	_shake_strength = maxf(_shake_strength, 3.5)
	var lbl := Label.new()
	lbl.text = "-%d" % maxi(1, int(round(amount)))
	lbl.z_index = 55
	lbl.global_position = global_position + Vector2(randf_range(-8.0, 8.0), -36.0)
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.26, 0.26))
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.02))
	lbl.add_theme_constant_override("outline_size", 2)
	get_parent().add_child(lbl)
	var tw := lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 20.0, 0.50)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.50)
	tw.chain().tween_callback(lbl.queue_free)

func _on_died() -> void:
	set_physics_process(false)
	var is_female := _hero_id() in ["lyra", "seraphina", "valeria"]
	AudioManager.play_sfx_path("res://assets/audio/sfx/death_female.ogg" if is_female else "res://assets/audio/sfx/death_male.mp3", 0.04, 1.0)
	visual_root.modulate = Color(0.4, 0.4, 0.4, 0.6)
