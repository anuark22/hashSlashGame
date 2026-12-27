class_name BaseEnemy
extends CharacterBody2D

## Base enemy controller with difficulty scaling, knockback, and hit flash.

const LOOT_SCENE := preload("res://scenes/interactables/LootDrop.tscn")

@export var base_max_hp: float = 80.0
@export var base_damage: float = 12.0
@export var base_speed: float = 70.0
@export var soul_reward: int = 10
@export var drop_chance: float = 0.35
@export var is_boss_enemy: bool = false
@export var aggro_range: float = 310.0
@export var melee_attack_range: float = 30.0

@onready var health_component: HealthComponent = $HealthComponent
@onready var hurtbox: HurtboxComponent = $HurtboxComponent
@onready var sprite_poly: CanvasItem = $Polygon2D

var _target: Node2D = null
var _knockback_velocity: Vector2 = Vector2.ZERO
var _flash_timer: float = 0.0
var _anim_timer: float = 0.0
var _attack_sfx_cd: float = 0.0
var _attack_anim_timer: float = 0.0
var _has_anim_sheet: bool = false
var _base_sprite_pos: Vector2 = Vector2.ZERO
var _base_sprite_scale: Vector2 = Vector2.ONE
var _is_aggroed: bool = false
var _hp_bar_bg: ColorRect = null
var _hp_bar_fill: ColorRect = null
var _status_burn_t: float = 0.0
var _status_poison_t: float = 0.0
var _status_bleed_t: float = 0.0
var _status_slow_t: float = 0.0
var _status_stun_t: float = 0.0
var _status_mark_t: float = 0.0
var _status_tick_t: float = 0.0
var _boss_slug: String = ""
var _is_dying: bool = false
var _phase_aura_ring: Line2D = null
var _phase_aura_particles: CPUParticles2D = null
var elite_affix: String = "" # "", "swift", "fiery", "vampiric", "armored"
var _affix_label: Label = null
var _status_label: Label = null

func apply_elite_affix(affix: String) -> void:
	if is_boss_enemy or affix.is_empty():
		return
	elite_affix = affix
	var is_es := TranslationServer.get_locale().begins_with("es")
	var col := Color.WHITE
	var tag := ""
	match affix:
		"swift":
			base_speed *= 1.35
			soul_reward += 10
			col = Color(0.32, 0.90, 1.0)
			tag = "VELOZ" if is_es else "SWIFT"
		"fiery":
			soul_reward += 12
			col = Color(1.0, 0.45, 0.14)
			tag = "ÍGNEO" if is_es else "FIERY"
		"vampiric":
			soul_reward += 12
			col = Color(0.96, 0.18, 0.34)
			tag = "VAMPÍRICO" if is_es else "VAMPIRIC"
		"armored":
			health_component.max_hp *= 1.45
			health_component.current_hp = health_component.max_hp
			drop_chance = 1.0
			soul_reward += 15
			col = Color(1.0, 0.84, 0.25)
			tag = "ACORAZADO" if is_es else "ARMORED"
	if sprite_poly != null:
		sprite_poly.modulate = col.lerp(Color.WHITE, 0.35)
	if _affix_label == null:
		_affix_label = Label.new()
		_affix_label.z_index = 32
		_affix_label.position = Vector2(-22.0, -52.0)
		_affix_label.add_theme_font_size_override("font_size", 7)
		_affix_label.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.04))
		_affix_label.add_theme_constant_override("outline_size", 2)
		add_child(_affix_label)
	_affix_label.text = "★ %s" % tag
	_affix_label.add_theme_color_override("font_color", col)

func _load_boss_sheet(slug: String, spr_scale: float = 0.78, y_off: float = -28.0) -> void:
	_boss_slug = slug
	if not (sprite_poly is Sprite2D):
		return
	var spr := sprite_poly as Sprite2D
	var bsheet := "res://assets/sprites/enemies/boss_%s_sheet.png" % slug
	if ResourceLoader.exists(bsheet):
		spr.region_enabled = false
		spr.texture = load(bsheet) as Texture2D
		spr.hframes = 4
		spr.vframes = 2
		spr.frame = 0
		spr.scale = Vector2(spr_scale, spr_scale)
		spr.position = Vector2(0.0, y_off)
		_base_sprite_pos = spr.position
		_base_sprite_scale = spr.scale
		_has_anim_sheet = true

func _trigger_boss_phase_transform(phase_num: int, aura_col: Color) -> void:
	AudioManager.play_sfx_path("res://assets/audio/sfx/boss_roar.wav", 0.04, 2.5)
	AudioManager.play_sfx_path("res://assets/audio/sfx/explosion_blast.ogg", 0.06, 1.5)
	GameManager.trigger_hitstop(0.28, 0.22)

	# Auto-swap to bespoke SDXL Phase-2 animated 4x2 sheet if available, else static P2 sprite
	var p2_sheet_path := "res://assets/sprites/enemies/boss_%s_p2_sheet.png" % _boss_slug
	var p2_path := "res://assets/sprites/enemies/boss_%s_p2.png" % _boss_slug
	if not _boss_slug.is_empty() and ResourceLoader.exists(p2_sheet_path) and sprite_poly is Sprite2D:
		var spr := sprite_poly as Sprite2D
		spr.region_enabled = false
		spr.texture = load(p2_sheet_path) as Texture2D
		spr.hframes = 4
		spr.vframes = 2
		spr.frame = 0
		_has_anim_sheet = true
	elif not _boss_slug.is_empty() and ResourceLoader.exists(p2_path) and sprite_poly is Sprite2D:
		var spr := sprite_poly as Sprite2D
		spr.texture = load(p2_path) as Texture2D
		spr.hframes = 1
		spr.vframes = 1
		_has_anim_sheet = false

	# Flash & dramatic scale pulse
	sprite_poly.modulate = Color(2.4, 1.6, 1.2)
	_flash_timer = 0.28
	var target_sc := 1.24 if phase_num == 2 else 1.42
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(target_sc, target_sc), 0.38).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)

	# Rotating elemental rune ring under boss
	if _phase_aura_ring == null:
		_phase_aura_ring = Line2D.new()
		_phase_aura_ring.z_index = -1
		_phase_aura_ring.width = 3.0
		var pts := PackedVector2Array()
		for i in range(25):
			var a := float(i) * TAU / 24.0
			pts.append(Vector2(cos(a) * 38.0, sin(a) * 18.0))
		_phase_aura_ring.points = pts
		add_child(_phase_aura_ring)
	_phase_aura_ring.default_color = Color(aura_col.r, aura_col.g, aura_col.b, 0.78)
	_phase_aura_ring.visible = true

	# Continuous elemental rising aura particles
	if _phase_aura_particles == null:
		_phase_aura_particles = CPUParticles2D.new()
		_phase_aura_particles.z_index = 2
		_phase_aura_particles.amount = 22
		_phase_aura_particles.lifetime = 0.9
		_phase_aura_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		_phase_aura_particles.emission_rect_extents = Vector2(26.0, 10.0)
		_phase_aura_particles.direction = Vector2(0.0, -1.0)
		_phase_aura_particles.spread = 28.0
		_phase_aura_particles.gravity = Vector2(0.0, -55.0)
		_phase_aura_particles.initial_velocity_min = 24.0
		_phase_aura_particles.initial_velocity_max = 58.0
		_phase_aura_particles.scale_amount_min = 2.5
		_phase_aura_particles.scale_amount_max = 4.8
		add_child(_phase_aura_particles)
	_phase_aura_particles.color = Color(aura_col.r, aura_col.g, aura_col.b, 0.85)

	# Floating Phase banner above boss
	var is_es := TranslationServer.get_locale().begins_with("es")
	var roman := "II" if phase_num == 2 else "III"
	var lbl := Label.new()
	lbl.text = ("%s %s" % ["FASE" if is_es else "PHASE", roman])
	lbl.z_index = 60
	lbl.global_position = global_position + Vector2(-28.0, -68.0)
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", aura_col.lerp(Color.WHITE, 0.35))
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.02))
	lbl.add_theme_constant_override("outline_size", 3)
	if get_parent() != null:
		get_parent().add_child(lbl)
		var ltw := lbl.create_tween().set_parallel(true)
		ltw.tween_property(lbl, "position:y", lbl.position.y - 34.0, 1.35)
		ltw.tween_property(lbl, "modulate:a", 0.0, 1.35)
		ltw.chain().tween_callback(lbl.queue_free)

func _play_boss_death_and_finish(on_defeated_cb: Callable) -> void:
	if _is_dying:
		return
	_is_dying = true
	set_physics_process(false)
	collision_layer = 0
	collision_mask = 0
	if hurtbox != null:
		hurtbox.set_deferred("monitoring", false)
		hurtbox.set_deferred("monitorable", false)
	if _phase_aura_ring != null:
		_phase_aura_ring.visible = false
	if _phase_aura_particles != null:
		_phase_aura_particles.emitting = false

	# Swap to bespoke SDXL death sprite if available
	var d_path := "res://assets/sprites/enemies/boss_%s_death.png" % _boss_slug
	if not _boss_slug.is_empty() and ResourceLoader.exists(d_path) and sprite_poly is Sprite2D:
		var spr := sprite_poly as Sprite2D
		spr.texture = load(d_path) as Texture2D
		spr.hframes = 1
		spr.vframes = 1
		_has_anim_sheet = false

	if not _boss_slug.is_empty():
		GameManager.mark_boss_defeated(_boss_slug)
	AudioManager.play_sfx_path("res://assets/audio/sfx/death_boss.wav", 0.04, 2.5)
	GameManager.trigger_hitstop(0.18, 0.28)
	GameManager.run_kills += 1
	GameManager.run_bosses += 1
	GameManager.unlock_achievement("first_blood")
	GameManager.unlock_achievement("boss_slayer")

	# Staggered collapse explosions over 1.35s
	for i in range(4):
		var delay := float(i) * 0.30
		get_tree().create_timer(delay).timeout.connect(func():
			if not is_instance_valid(self) or get_parent() == null:
				return
			AudioManager.play_sfx_path("res://assets/audio/sfx/explosion_blast.ogg", 0.14, 0.5)
			var sp := CPUParticles2D.new()
			sp.global_position = global_position + Vector2(randf_range(-24.0, 24.0), randf_range(-34.0, 8.0))
			sp.z_index = 42
			sp.one_shot = true
			sp.explosiveness = 1.0
			sp.amount = 18
			sp.lifetime = 0.55
			sp.spread = 180.0
			sp.initial_velocity_min = 35.0
			sp.initial_velocity_max = 120.0
			sp.gravity = Vector2(0.0, 60.0)
			sp.scale_amount_min = 3.0
			sp.scale_amount_max = 6.5
			sp.color = Color(1.0, 0.45, 0.16, 0.92) if (i % 2 == 0) else Color(0.88, 0.78, 0.62, 0.85)
			get_parent().add_child(sp)
			sp.emitting = true
			get_tree().create_timer(0.7).timeout.connect(sp.queue_free)
		)

	var dtw := create_tween().set_parallel(true)
	dtw.tween_property(sprite_poly, "modulate", Color(1.6, 0.55, 0.25, 0.0), 1.45).set_ease(Tween.EASE_IN)
	dtw.tween_property(sprite_poly, "position:y", sprite_poly.position.y + 18.0, 1.45)
	dtw.tween_property(sprite_poly, "scale", Vector2(_base_sprite_scale.x * 1.15, _base_sprite_scale.y * 0.45), 1.45)
	dtw.chain().tween_callback(func():
		GameManager.add_souls(soul_reward)
		_try_spawn_loot()
		if on_defeated_cb.is_valid():
			on_defeated_cb.call()
		queue_free()
	)

func apply_status(kind: String, duration: float) -> void:
	if is_boss_enemy and kind == "stun":
		duration *= 0.35
	match kind:
		"burn": _status_burn_t = maxf(_status_burn_t, duration)
		"poison": _status_poison_t = maxf(_status_poison_t, duration)
		"bleed": _status_bleed_t = maxf(_status_bleed_t, duration)
		"slow": _status_slow_t = maxf(_status_slow_t, duration)
		"stun": _status_stun_t = maxf(_status_stun_t, duration)
		"mark": _status_mark_t = maxf(_status_mark_t, duration)

func _ready() -> void:
	_base_sprite_pos = sprite_poly.position
	_base_sprite_scale = sprite_poly.scale
	if not is_boss_enemy and sprite_poly is Sprite2D:
		var spr := sprite_poly as Sprite2D
		var esheet := "res://assets/sprites/enemies/enemy_ranged_sheet.png" if self is RangedEnemy else "res://assets/sprites/enemies/enemy_melee_sheet.png"
		if ResourceLoader.exists(esheet):
			spr.region_enabled = false
			spr.texture = load(esheet) as Texture2D
			spr.hframes = 4
			spr.vframes = 2
			spr.frame = 0
			spr.scale = Vector2(0.62, 0.62)
			spr.position = Vector2(0.0, -18.0)
			_base_sprite_pos = spr.position
			_base_sprite_scale = spr.scale
			_has_anim_sheet = true
	var hp_mult := GameManager.difficulty.enemy_hp_mult if GameManager.difficulty else 1.0
	health_component.setup(base_max_hp * hp_mult, 4.0)
	health_component.health_changed.connect(_on_enemy_hp_bar_changed)
	hurtbox.hit_received.connect(_on_hit_received)
	health_component.died.connect(_on_died)
	if not is_boss_enemy:
		_create_mini_hp_bar()
	_create_ground_shadow()

	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		_target = players[0]

func _create_ground_shadow() -> void:
	var sh := Polygon2D.new()
	sh.z_index = -2
	var rx := 24.0 if is_boss_enemy else 12.0
	var ry := 8.0 if is_boss_enemy else 4.5
	var pts := PackedVector2Array()
	for i in range(12):
		var a := float(i) * TAU / 12.0
		pts.append(Vector2(cos(a) * rx, sin(a) * ry + 2.0))
	sh.polygon = pts
	sh.color = Color(0.0, 0.0, 0.0, 0.42 if is_boss_enemy else 0.34)
	add_child(sh)

func _create_mini_hp_bar() -> void:
	_hp_bar_bg = ColorRect.new()
	_hp_bar_bg.color = Color(0.08, 0.06, 0.08, 0.85)
	_hp_bar_bg.size = Vector2(28.0, 4.0)
	_hp_bar_bg.position = Vector2(-14.0, -40.0)
	_hp_bar_bg.z_index = 30
	_hp_bar_bg.visible = false
	add_child(_hp_bar_bg)

	_hp_bar_fill = ColorRect.new()
	_hp_bar_fill.color = Color(0.88, 0.18, 0.22, 0.96)
	_hp_bar_fill.size = Vector2(26.0, 2.0)
	_hp_bar_fill.position = Vector2(1.0, 1.0)
	_hp_bar_bg.add_child(_hp_bar_fill)

func _on_enemy_hp_bar_changed(current: float, maximum: float) -> void:
	if _hp_bar_bg == null or _hp_bar_fill == null or maximum <= 0.0:
		return
	var ratio := clampf(current / maximum, 0.0, 1.0)
	_hp_bar_bg.visible = ratio < 0.999 and ratio > 0.0
	_hp_bar_fill.size.x = 26.0 * ratio

func _physics_process(delta: float) -> void:
	if _is_dying:
		return
	if _phase_aura_ring != null and _phase_aura_ring.visible:
		_phase_aura_ring.rotation += 2.2 * delta
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			sprite_poly.modulate = Color(1.0, 1.0, 1.0)

	# Process elemental status effects (Burn / Poison / Bleed / Slow / Stun / Mark)
	if _status_burn_t > 0.0: _status_burn_t = maxf(0.0, _status_burn_t - delta)
	if _status_poison_t > 0.0: _status_poison_t = maxf(0.0, _status_poison_t - delta)
	if _status_bleed_t > 0.0: _status_bleed_t = maxf(0.0, _status_bleed_t - delta)
	if _status_slow_t > 0.0: _status_slow_t = maxf(0.0, _status_slow_t - delta)
	if _status_stun_t > 0.0: _status_stun_t = maxf(0.0, _status_stun_t - delta)
	if _status_mark_t > 0.0: _status_mark_t = maxf(0.0, _status_mark_t - delta)

	if _status_burn_t > 0.0 or _status_poison_t > 0.0 or _status_bleed_t > 0.0:
		_status_tick_t -= delta
		if _status_tick_t <= 0.0:
			_status_tick_t = 0.65
			var dot := 0.0
			var dot_col := Color(1.0, 0.45, 0.12)
			if _status_burn_t > 0.0:
				dot += 6.0; dot_col = Color(1.0, 0.48, 0.14)
			if _status_poison_t > 0.0:
				dot += 5.0; dot_col = Color(0.32, 0.96, 0.42)
			if _status_bleed_t > 0.0:
				dot += 6.0; dot_col = Color(0.95, 0.18, 0.24)
			if dot > 0.0:
				health_component.take_damage(dot, false)
				_spawn_status_tick_vfx(dot_col)

	if _flash_timer <= 0.0:
		if _status_stun_t > 0.0:
			sprite_poly.modulate = Color(1.15, 1.05, 0.55)
		elif _status_slow_t > 0.0:
			sprite_poly.modulate = Color(0.58, 0.86, 1.25)
		elif _status_mark_t > 0.0:
			sprite_poly.modulate = Color(0.95, 0.58, 1.25)
		elif _status_burn_t > 0.0:
			sprite_poly.modulate = Color(1.22, 0.72, 0.48)
		elif _status_poison_t > 0.0:
			sprite_poly.modulate = Color(0.62, 1.15, 0.65)
		elif _status_bleed_t > 0.0:
			sprite_poly.modulate = Color(1.22, 0.62, 0.62)

	# Compact floating status glyph indicator above enemy
	var glyphs: Array[String] = []
	if _status_burn_t > 0.0: glyphs.append("🔥")
	if _status_poison_t > 0.0: glyphs.append("☠")
	if _status_bleed_t > 0.0: glyphs.append("🩸")
	if _status_slow_t > 0.0: glyphs.append("❄")
	if _status_stun_t > 0.0: glyphs.append("⚡")
	if _status_mark_t > 0.0: glyphs.append("◎")
	if not glyphs.is_empty():
		if _status_label == null:
			_status_label = Label.new()
			_status_label.z_index = 34
			_status_label.position = Vector2(-18.0, -60.0 if is_boss_enemy else -49.0)
			_status_label.add_theme_font_size_override("font_size", 9)
			add_child(_status_label)
		_status_label.visible = true
		_status_label.text = "".join(glyphs)
	elif _status_label != null:
		_status_label.visible = false

	if _status_stun_t > 0.0:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	if _knockback_velocity.length() > 5.0:
		velocity = _knockback_velocity
		_knockback_velocity = _knockback_velocity.move_toward(Vector2.ZERO, 500.0 * delta)
	elif _target != null:
		var dist := global_position.distance_to(_target.global_position)
		if is_boss_enemy or dist <= aggro_range:
			_is_aggroed = true
		if not _is_aggroed:
			velocity = Vector2.ZERO
			_animate_enemy(delta, 0.0)
			move_and_slide()
			return
		var dir := (_target.global_position - global_position).normalized()
		var slow_mult := 0.55 if _status_slow_t > 0.0 else 1.0
		var spd := base_speed * slow_mult * (GameManager.difficulty.enemy_speed_mult if GameManager.difficulty else 1.0)
		velocity = dir * spd if dist > 22.0 else Vector2.ZERO
		if _attack_sfx_cd > 0.0:
			_attack_sfx_cd -= delta
		elif dist <= melee_attack_range and not is_boss_enemy:
			AudioManager.play_sfx_path("res://assets/audio/sfx/enemy_attack.wav", 0.14, -4.0)
			_attack_sfx_cd = 1.25
			_attack_anim_timer = 0.36
			_deal_melee_damage_to_target()
		_animate_enemy(delta, dir.x)
	else:
		velocity = Vector2.ZERO
		_animate_enemy(delta, 0.0)

	move_and_slide()

func _deal_melee_damage_to_target() -> void:
	if _target == null or not (_target is BaseHero):
		return
	var hero := _target as BaseHero
	if hero.z_height >= 12.0:
		return
	var dmg_mult := GameManager.difficulty.enemy_damage_mult if GameManager.difficulty else 1.0
	hero.health_component.take_damage(base_damage * dmg_mult, false)
	if elite_affix == "vampiric":
		health_component.heal(12.0)

func _animate_enemy(delta: float, facing_x: float) -> void:
	if sprite_poly is Sprite2D and absf(facing_x) > 0.08:
		(sprite_poly as Sprite2D).flip_h = facing_x < 0.0
	_anim_timer += delta
	if _attack_anim_timer > 0.0:
		_attack_anim_timer = maxf(0.0, _attack_anim_timer - delta)
	if _has_anim_sheet and sprite_poly is Sprite2D:
		var spr := sprite_poly as Sprite2D
		spr.position = _base_sprite_pos
		spr.scale = _base_sprite_scale
		if _attack_anim_timer > 0.0:
			var idx: int = clampi(int((1.0 - (_attack_anim_timer / 0.36)) * 4.0), 0, 3)
			spr.frame = 4 + idx
		elif velocity.length() > 8.0:
			spr.frame = int(_anim_timer * 7.0) % 4
		else:
			spr.frame = 0
		return
	if velocity.length() > 8.0:
		sprite_poly.position = _base_sprite_pos + Vector2(0.0, -absf(sin(_anim_timer * 10.0)) * 2.0)
		sprite_poly.scale = _base_sprite_scale
	else:
		sprite_poly.position = _base_sprite_pos
		sprite_poly.scale = Vector2(_base_sprite_scale.x, _base_sprite_scale.y * (1.0 + sin(_anim_timer * 3.5) * 0.025))

func _spawn_status_tick_vfx(col: Color) -> void:
	if get_parent() == null:
		return
	var sp := CPUParticles2D.new()
	sp.global_position = global_position + Vector2(0.0, -22.0)
	sp.z_index = 40
	sp.one_shot = true
	sp.explosiveness = 1.0
	sp.amount = 4
	sp.lifetime = 0.25
	sp.spread = 180.0
	sp.initial_velocity_min = 18.0
	sp.initial_velocity_max = 42.0
	sp.gravity = Vector2(0.0, -30.0)
	sp.scale_amount_min = 2.0
	sp.scale_amount_max = 3.5
	sp.color = col
	get_parent().add_child(sp)
	sp.emitting = true
	get_tree().create_timer(0.35).timeout.connect(sp.queue_free)

func _spawn_death_vfx() -> void:
	if get_parent() == null:
		return
	var sp := CPUParticles2D.new()
	sp.global_position = global_position + Vector2(0.0, -16.0)
	sp.z_index = 38
	sp.one_shot = true
	sp.explosiveness = 1.0
	sp.amount = 26 if is_boss_enemy else 14
	sp.lifetime = 0.65 if is_boss_enemy else 0.45
	sp.spread = 180.0
	sp.initial_velocity_min = 35.0
	sp.initial_velocity_max = 125.0 if is_boss_enemy else 85.0
	sp.gravity = Vector2(0.0, 90.0)
	sp.scale_amount_min = 3.0
	sp.scale_amount_max = 6.0 if is_boss_enemy else 4.5
	sp.color = Color(1.0, 0.45, 0.16, 0.92) if is_boss_enemy else Color(0.55, 0.50, 0.56, 0.85)
	get_parent().add_child(sp)
	sp.emitting = true
	get_tree().create_timer(0.8).timeout.connect(sp.queue_free)

func _on_hit_received(attack_data: Dictionary) -> void:
	_is_aggroed = true
	_flash_timer = 0.10
	sprite_poly.modulate = Color(3.0, 3.0, 3.0)
	var push_dir := (global_position - (attack_data.origin as Vector2)).normalized()
	_knockback_velocity = push_dir * float(attack_data.knockback)
	var dmg_val: int = maxi(1, int(round(float(attack_data.get("damage", 10.0)))))
	if _status_mark_t > 0.0:
		dmg_val = int(round(float(dmg_val) * 1.25))
		health_component.take_damage(float(dmg_val) * 0.25, false)
	var is_crit: bool = bool(attack_data.get("is_crit", false))
	_spawn_damage_number(dmg_val, is_crit)
	_spawn_hit_sparks(is_crit)
	if is_crit:
		AudioManager.play_sfx_path("res://assets/audio/sfx/crit_hit.ogg", 0.08, 1.5)
		AudioManager.play_sfx_path("res://assets/audio/sfx/impact_heavy.ogg", 0.08, -1.5)
		GameManager.trigger_hitstop(0.08, 0.045)

func _spawn_damage_number(amount: int, is_crit: bool) -> void:
	var lbl := Label.new()
	lbl.text = "%d!" % amount if is_crit else str(amount)
	lbl.z_index = 50
	lbl.global_position = global_position + Vector2(randf_range(-10.0, 10.0), -34.0)
	lbl.add_theme_font_size_override("font_size", 14 if is_crit else 10)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.22) if is_crit else Color(1.0, 1.0, 1.0))
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.05))
	lbl.add_theme_constant_override("outline_size", 2)
	get_parent().add_child(lbl)
	var tw := lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 24.0, 0.55)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.55)
	tw.chain().tween_callback(lbl.queue_free)

func _spawn_hit_sparks(is_crit: bool) -> void:
	var sp := CPUParticles2D.new()
	sp.global_position = global_position + Vector2(0.0, -16.0)
	sp.z_index = 45
	sp.one_shot = true
	sp.explosiveness = 1.0
	sp.amount = 10 if is_crit else 5
	sp.lifetime = 0.28
	sp.spread = 180.0
	sp.initial_velocity_min = 40.0
	sp.initial_velocity_max = 95.0
	sp.gravity = Vector2(0.0, 120.0)
	sp.scale_amount_min = 2.0
	sp.scale_amount_max = 4.0
	sp.color = Color(1.0, 0.82, 0.20) if is_crit else Color(1.0, 0.42, 0.25)
	get_parent().add_child(sp)
	sp.emitting = true
	get_tree().create_timer(0.45).timeout.connect(sp.queue_free)

func _on_died() -> void:
	AudioManager.play_sfx_path("res://assets/audio/sfx/death_boss.wav" if is_boss_enemy else "res://assets/audio/sfx/death_enemy.wav", 0.10, 1.5 if is_boss_enemy else -1.5)
	_spawn_death_vfx()
	if elite_affix == "fiery" and _target != null and global_position.distance_to(_target.global_position) <= 68.0:
		(_target as BaseHero).health_component.take_damage(base_damage * 0.85, false)
		AudioManager.play_sfx_path("res://assets/audio/sfx/explosion_blast.ogg", 0.12, -2.5)
	GameManager.run_kills += 1
	GameManager.unlock_achievement("first_blood")
	if is_boss_enemy:
		GameManager.run_bosses += 1
		GameManager.unlock_achievement("boss_slayer")
	GameManager.add_souls(soul_reward)
	_try_spawn_loot()
	queue_free()

func _try_spawn_loot() -> void:
	var chance := 1.0 if is_boss_enemy else drop_chance
	if randf() <= chance:
		var luck := (GameManager.difficulty.reward_mult if GameManager.difficulty else 1.0) + float(GameManager.perm_upgrades.get("fortune", 0)) * 0.10
		var item := EquipmentData.roll_random_drop(is_boss_enemy, luck)
		var drop := LOOT_SCENE.instantiate() as LootDrop
		drop.global_position = global_position
		drop.setup(item)
		get_parent().call_deferred("add_child", drop)
	if not is_boss_enemy and randf() <= 0.18:
		call_deferred("_spawn_hp_potion", global_position + Vector2(randf_range(-16.0, 16.0), 8.0))

func _spawn_hp_potion(pos: Vector2) -> void:
	if not ResourceLoader.exists("res://assets/sprites/props/potion_hp.png"):
		return
	var area := Area2D.new()
	area.global_position = pos
	area.collision_layer = 32
	area.collision_mask = 2
	var glow := Sprite2D.new()
	glow.texture = load("res://assets/sprites/vfx/light_radial.png") as Texture2D
	glow.scale = Vector2(0.24, 0.24)
	glow.modulate = Color(1.0, 0.25, 0.30, 0.55)
	area.add_child(glow)
	var spr := Sprite2D.new()
	spr.texture = load("res://assets/sprites/props/potion_hp.png") as Texture2D
	spr.scale = Vector2(0.42, 0.42)
	area.add_child(spr)
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 14.0
	shape.shape = c
	area.add_child(shape)
	area.body_entered.connect(func(body: Node2D):
		if body is BaseHero:
			var hero := body as BaseHero
			var heal_amt := hero.health_component.max_hp * 0.25
			hero.health_component.heal(heal_amt)
			AudioManager.play_sfx_path("res://assets/audio/sfx/loot_pickup.wav", 0.12, 0.0)
			var lbl := Label.new()
			lbl.text = "+%d HP" % int(round(heal_amt))
			lbl.z_index = 55
			lbl.global_position = hero.global_position + Vector2(-14.0, -38.0)
			lbl.add_theme_font_size_override("font_size", 11)
			lbl.add_theme_color_override("font_color", Color(0.32, 0.98, 0.45))
			lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.08, 0.04))
			lbl.add_theme_constant_override("outline_size", 2)
			hero.get_parent().add_child(lbl)
			var tw := lbl.create_tween()
			tw.set_parallel(true)
			tw.tween_property(lbl, "position:y", lbl.position.y - 22.0, 0.55)
			tw.tween_property(lbl, "modulate:a", 0.0, 0.55)
			tw.chain().tween_callback(lbl.queue_free)
			area.queue_free()
	)
	get_parent().add_child(area)
