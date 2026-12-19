class_name CampaignMap
extends Node2D

## Generic 10-Map Campaign controller with real 2400px traversal progression.
## The Boss stays dormant until the player crosses into the Boss Arena (x >= boss_trigger_x).

@export var intro_key: String = "MAP1_INTRO"
@export var quest_key: String = "QUEST_MAP1"
@export var weapon_id: String = "ashen_fang"
@export var weapon_key: String = "WPN_ASHEN_FANG"
@export var weapon_atk: float = 6.0
@export var weapon_crit: float = 0.05
@export var boss_name_key: String = "BOSS_VORLAG_NAME"
@export var boss_lore_key: String = "BOSS_VORLAG_LORE"
@export var boss_trigger_x: float = 1660.0
@export var is_final_map: bool = false
@export var ambience_path: String = "res://assets/audio/ambience/forest_oakhaven.mp3"
@export var music_path: String = "res://assets/audio/music/forest_flute.ogg"

const ENEMY_MELEE_SCENE := preload("res://scenes/enemies/BaseEnemy.tscn")
const ENEMY_RANGED_SCENE := preload("res://scenes/enemies/RangedEnemy.tscn")
const PATH_TEX := preload("res://assets/sprites/tilesets/path_cobble.png")
const LIGHT_TEX := preload("res://assets/sprites/vfx/light_radial.png")
const LOOT_DROP_SCENE := preload("res://scenes/interactables/LootDrop.tscn")

@onready var hero: BaseHero = $BaseHero
@onready var hud: HUD = $HUD
@onready var boss: Node2D = $Boss
@onready var lore_scroll: LoreScroll = $LoreScroll
@onready var portal: PortalGate = $PortalGate

var _boss_triggered: bool = false

func _ready() -> void:
	_populate_world_richly()
	_apply_biome_atmosphere()
	hud.bind_hero(hero)
	hud.set_quest(quest_key)
	hud.show_banner(intro_key, 3.8)
	boss.boss_defeated.connect(_on_boss_defeated)
	lore_scroll.collected.connect(_on_quest_completed)

	if ResourceLoader.exists(ambience_path):
		AudioManager.play_ambience(load(ambience_path))
	var chosen_music := _select_biome_music()
	if ResourceLoader.exists(chosen_music):
		AudioManager.play_music(load(chosen_music))
	GameManager.save_checkpoint(scene_file_path, hero.global_position)

func _select_biome_music() -> String:
	var idx := _parse_map_index()
	if idx == 1:
		return "res://assets/audio/music/theme_lost_village.ogg"
	elif idx == 2 or idx == 5:
		return "res://assets/audio/music/theme_swamp.ogg"
	elif idx == 6:
		return "res://assets/audio/music/theme_dream.ogg"
	elif idx == 9:
		return "res://assets/audio/music/theme_plain.ogg"
	return music_path

func _apply_biome_atmosphere() -> void:
	var idx := _parse_map_index()
	var mod := CanvasModulate.new()
	var p_color := Color(1.0, 0.92, 0.45, 0.85)
	var p_grav := Vector2(0.0, -8.0)

	match idx:
		1:
			mod.color = Color(0.92, 0.94, 0.88)
			p_color = Color(1.0, 0.95, 0.42, 0.90) # fireflies
		2, 5:
			mod.color = Color(0.82, 0.94, 0.84)
			p_color = Color(0.45, 0.95, 0.55, 0.75) # swamp spores
		3, 4:
			mod.color = Color(0.80, 0.82, 0.94)
			p_color = Color(0.55, 0.75, 1.0, 0.65) # crypt dust
		6, 8:
			mod.color = Color(0.86, 0.88, 0.95)
			p_color = Color(0.75, 0.88, 1.0, 0.65) # misty motes
		7, 9, 10:
			mod.color = Color(0.96, 0.84, 0.80)
			p_color = Color(1.0, 0.48, 0.16, 0.85) # rising embers
			p_grav = Vector2(12.0, -28.0)
		_:
			mod.color = Color(0.92, 0.92, 0.92)
	add_child(mod)

	if hero != null:
		var amb := CPUParticles2D.new()
		amb.z_index = 20
		amb.amount = 28
		amb.lifetime = 3.2
		amb.preprocess = 1.5
		amb.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		amb.emission_rect_extents = Vector2(280.0, 170.0)
		amb.gravity = p_grav
		amb.initial_velocity_min = 6.0
		amb.initial_velocity_max = 18.0
		amb.scale_amount_min = 1.5
		amb.scale_amount_max = 3.0
		amb.color = p_color
		hero.add_child(amb)

func _process(_delta: float) -> void:
	if not _boss_triggered and hero != null and boss != null:
		if hero.global_position.x >= boss_trigger_x:
			_boss_triggered = true
			if boss.has_method("awaken"):
				boss.awaken()
			hud.bind_boss(boss_name_key, boss.health_component)
			hud.show_raw_banner("%s\n%s" % [tr(boss_name_key), tr(boss_lore_key)], 4.5)

func _on_quest_completed() -> void:
	var reward := WeaponData.create_weapon(weapon_id, weapon_key, weapon_atk, weapon_crit)
	hud.complete_quest(reward)

func _on_boss_defeated() -> void:
	if is_final_map:
		hud.show_banner("UI_VICTORY_TITLE", 4.5)
	else:
		hud.show_banner("UI_PORTAL_OPEN", 4.0)
		hud.show_boon_choices()
	portal.activate()

func _populate_world_richly() -> void:
	var props_root := get_node_or_null("Props") as Node2D
	if props_root == null:
		props_root = Node2D.new()
		props_root.name = "Props"
		props_root.y_sort_enabled = true
		add_child(props_root)

	var rng := RandomNumberGenerator.new()
	rng.seed = hash(name)

	var map_idx := _parse_map_index()
	var is_outdoor_forest := map_idx in [1, 2, 5, 8]
	var max_x := maxf(1800.0, boss_trigger_x - 160.0)

	# 1. Branched side paths & enemy clearings so traversal is never a straight line
	var detours: Array[Vector2] = [
		Vector2(420.0, -210.0),
		Vector2(980.0, 215.0),
		Vector2(1560.0, -215.0),
		Vector2(2180.0, 210.0),
		Vector2(2760.0, -205.0)
	]
	for dpos in detours:
		if dpos.x >= max_x - 180.0:
			continue
		_spawn_side_path(dpos)
		_spawn_detour_pack(dpos, map_idx, rng)
		_spawn_treasure_chest(props_root, dpos + Vector2(0.0, -34.0))

	# Atmospheric banners, ruined gothic arch, soul lanterns, blood fountain & candles marking the Boss Arena entrance
	_spawn_prop_sprite(props_root, "res://assets/sprites/props/ruined_arch.png", Vector2(max_x - 35.0, -32.0), 1.25)
	_spawn_prop_sprite(props_root, "res://assets/sprites/props/skull_banner.png", Vector2(max_x - 85.0, -110.0), 0.95)
	_spawn_prop_sprite(props_root, "res://assets/sprites/props/skull_banner.png", Vector2(max_x - 85.0, 110.0), 0.95)
	_spawn_glow_prop(props_root, "res://assets/sprites/props/soul_lantern.png", Vector2(max_x + 28.0, -96.0), 0.95, Color(0.25, 1.0, 0.58), 1.1, 0.65)
	_spawn_glow_prop(props_root, "res://assets/sprites/props/soul_lantern.png", Vector2(max_x + 28.0, 88.0), 0.95, Color(0.25, 1.0, 0.58), 1.1, 0.65)
	_spawn_glow_prop(props_root, "res://assets/sprites/props/ritual_candle.png", Vector2(max_x - 52.0, 26.0), 0.72, Color(1.0, 0.62, 0.24), 0.75, 0.55)
	_spawn_glow_prop(props_root, "res://assets/sprites/props/iron_brazier_lit.png", Vector2(max_x - 105.0, -78.0), 0.92, Color(1.0, 0.56, 0.16), 1.15, 0.68)
	_spawn_glow_prop(props_root, "res://assets/sprites/props/iron_brazier_lit.png", Vector2(max_x - 105.0, 78.0), 0.92, Color(1.0, 0.56, 0.16), 1.15, 0.68)
	_spawn_glow_prop(props_root, "res://assets/sprites/props/blood_fountain.png", Vector2(max_x - 140.0, 132.0), 0.85, Color(1.0, 0.18, 0.22), 0.95, 0.58)
	_spawn_obstacle_prop(props_root, "res://assets/sprites/props/altar_blood.png", Vector2(max_x - 135.0, -135.0), Vector2(0.85, 0.85), Vector2(44.0, 20.0), true)

	# 2. Ruined & burning structures WITH collision along the route
	var ruin_paths: Array[String] = [
		"res://assets/sprites/props/ruin_cottage.png",
		"res://assets/sprites/props/broken_cart.png",
		"res://assets/sprites/props/ruin_cottage.png",
		"res://assets/sprites/props/burned_barricade.png",
		"res://assets/sprites/props/knight_statue.png",
		"res://assets/sprites/props/cursed_well.png"
	]
	if not is_outdoor_forest:
		ruin_paths = [
			"res://assets/sprites/props/knight_statue.png",
			"res://assets/sprites/props/broken_pillar.png",
			"res://assets/sprites/props/demon_statue.png",
			"res://assets/sprites/props/sarcophagus_moss.png",
			"res://assets/sprites/props/magic_obelisk.png",
			"res://assets/sprites/props/blood_fountain.png"
		]

	var ruin_spots: Array[Vector2] = [
		Vector2(290.0, -110.0),
		Vector2(620.0, 125.0),
		Vector2(880.0, -125.0),
		Vector2(1240.0, 95.0),
		Vector2(1480.0, -110.0),
		Vector2(1820.0, 120.0),
		Vector2(2080.0, -120.0),
		Vector2(2440.0, 110.0),
		Vector2(2920.0, -115.0),
		Vector2(3180.0, 125.0)
	]
	var keep_clear: Array[Vector2] = [Vector2.ZERO]
	for child in get_children():
		if child is Node2D and (child.name.begins_with("Secret") or child.name.begins_with("Hidden") or child.name.begins_with("Checkpoint") or child.name.begins_with("Lore") or child.name.begins_with("Portal")):
			keep_clear.append((child as Node2D).position)

	for i in range(ruin_spots.size()):
		var pos := ruin_spots[i]
		if pos.x >= max_x - 100.0 or _is_near_any(pos, keep_clear, 130.0):
			continue
		var tex_path: String = ruin_paths[i % ruin_paths.size()]
		var burning := (i % 2 == 0)
		_spawn_obstacle_prop(props_root, tex_path, pos, Vector2(1.45, 1.45), Vector2(44.0, 20.0), burning)
		_spawn_breakable_prop(props_root, "res://assets/sprites/props/barrel_wood.png" if (i % 2 == 0) else "res://assets/sprites/props/urn_runic.png", pos + Vector2(rng.randf_range(-42, 42), 26.0), 0.52)
		if i % 3 == 0:
			_spawn_prop_sprite(props_root, "res://assets/sprites/props/demon_skull_trophy.png" if (i % 2 == 0) else "res://assets/sprites/props/bone_shrine.png", pos + Vector2(-48.0, 22.0), 0.90)
		elif i % 3 == 1:
			_spawn_glow_prop(props_root, "res://assets/sprites/props/lantern_post.png" if is_outdoor_forest else "res://assets/sprites/props/iron_brazier_lit.png", pos + Vector2(46.0, 18.0), 0.92, Color(1.0, 0.62, 0.22), 1.05, 0.60)
		elif map_idx >= 7:
			_spawn_glow_prop(props_root, "res://assets/sprites/props/burning_stump.png", pos + Vector2(54.0, 20.0), 0.90, Color(1.0, 0.45, 0.14), 1.0, 0.60)
		elif is_outdoor_forest:
			_spawn_obstacle_prop(props_root, "res://assets/sprites/props/cursed_well.png", pos + Vector2(54.0, 22.0), Vector2(0.85, 0.85), Vector2(30.0, 16.0), false)
		else:
			_spawn_glow_prop(props_root, "res://assets/sprites/props/magic_obelisk.png" if (i % 2 == 0) else "res://assets/sprites/props/ritual_candle.png", pos + Vector2(48.0, 20.0), 0.85 if (i % 2 == 0) else 0.72, Color(0.25, 0.88, 1.0) if (i % 2 == 0) else Color(1.0, 0.62, 0.24), 0.88, 0.55)

	# 3. Dense forest canopy & undergrowth (or dungeon pillars/ruins)
	var tree_lg := "res://assets/sprites/props/dead_willow.png" if (map_idx == 2 or map_idx == 5) else "res://assets/sprites/props/oak_dark.png"
	var tree_md := "res://assets/sprites/props/oak_dark.png" if (map_idx == 1 or map_idx == 8) else "res://assets/sprites/props/dead_willow.png"
	var bush := "res://assets/sprites/props/swamp_reeds.png" if (map_idx == 2 or map_idx == 5) else "res://assets/sprites/props/pine_dark.png"
	var log_prop := "res://assets/sprites/props/moss_trunk.png"
	var rock := "res://assets/sprites/props/moss_rock.png"
	var mush_a := "res://assets/sprites/props/mushroom_glow.png"
	var mush_b := "res://assets/sprites/props/mushroom_glow_tall.png"
	var grave := "res://assets/sprites/props/gravestone_gothic.png"
	var crystal := "res://assets/sprites/props/arcane_crystal.png"

	if is_outdoor_forest:
		# Dense top & bottom forest walls
		for x_step in range(-400, int(max_x) + 450, 82):
			for y_band in [-360.0, -290.0, 290.0, 365.0]:
				var jx: float = float(x_step) + rng.randf_range(-28.0, 28.0)
				var jy: float = float(y_band) + rng.randf_range(-24.0, 24.0)
				if _is_near_any(Vector2(jx, jy), keep_clear, 125.0):
					continue
				var tpath := tree_lg if rng.randf() < 0.6 else tree_md
				var sc := rng.randf_range(1.45, 1.85)
				_spawn_obstacle_prop(props_root, tpath, Vector2(jx, jy), Vector2(sc, sc), Vector2(22.0, 14.0), false)
				if rng.randf() < 0.55:
					_spawn_prop_sprite(props_root, bush, Vector2(jx + rng.randf_range(-34, 34), jy + 18.0), 1.5)
				elif rng.randf() < 0.35:
					_spawn_prop_sprite(props_root, mush_a if rng.randf() < 0.5 else mush_b, Vector2(jx + rng.randf_range(-26, 26), jy + 20.0), 0.72)

		# Playable-zone tree clusters & fallen logs that create winding lanes
		for k in range(34):
			var px := rng.randf_range(160.0, max_x - 120.0)
			var side := -1.0 if (k % 2 == 0) else 1.0
			var py := side * rng.randf_range(85.0, 250.0)
			if _is_near_any(Vector2(px, py), keep_clear, 145.0):
				continue
			var roll := rng.randf()
			if roll < 0.52:
				_spawn_obstacle_prop(props_root, tree_lg if rng.randf() < 0.5 else tree_md, Vector2(px, py), Vector2(1.55, 1.55), Vector2(20.0, 12.0), false)
			elif roll < 0.70:
				_spawn_obstacle_prop(props_root, log_prop, Vector2(px, py), Vector2(1.5, 1.5), Vector2(16.0, 26.0), false)
			elif roll < 0.82:
				_spawn_prop_sprite(props_root, bush, Vector2(px, py), 1.5)
			elif roll < 0.92:
				_spawn_glow_prop(props_root, mush_a if rng.randf() < 0.5 else mush_b, Vector2(px, py), 0.78, Color(0.22, 0.88, 1.0), 0.55, 0.42)
			else:
				_spawn_prop_sprite(props_root, rock if rng.randf() < 0.5 else grave, Vector2(px, py), 1.0)
	else:
		# Dense dungeon/fortress pillars, rubble, pots & braziers
		for x_step in range(-200, int(max_x) + 300, 140):
			for y_band in [-250.0, 250.0]:
				var px := float(x_step) + rng.randf_range(-20.0, 20.0)
				_spawn_obstacle_prop(props_root, "res://assets/sprites/props/broken_pillar.png", Vector2(px, y_band), Vector2(1.05, 1.05), Vector2(22.0, 14.0), rng.randf() < 0.22)
				var decor := "res://assets/sprites/props/sarcophagus_moss.png" if rng.randf() < 0.25 else (crystal if rng.randf() < 0.45 else ("res://assets/sprites/props/iron_brazier_lit.png" if rng.randf() < 0.72 else grave))
				if decor.ends_with("iron_brazier_lit.png"):
					_spawn_glow_prop(props_root, decor, Vector2(px + 28.0, y_band + 16.0), 0.85, Color(1.0, 0.56, 0.16), 0.9, 0.52)
				elif decor.ends_with("arcane_crystal.png"):
					_spawn_glow_prop(props_root, decor, Vector2(px + 28.0, y_band + 16.0), 0.82, Color(0.76, 0.34, 1.0), 0.85, 0.52)
				else:
					_spawn_prop_sprite(props_root, decor, Vector2(px + 28.0, y_band + 16.0), 0.85)

func _is_near_any(pos: Vector2, points: Array[Vector2], radius: float) -> bool:
	for p in points:
		if pos.distance_to(p) < radius:
			return true
	return false

func _parse_map_index() -> int:
	var digits := ""
	for ch in String(name):
		if ch >= "0" and ch <= "9":
			digits += ch
		elif not digits.is_empty():
			break
	return maxi(1, int(digits)) if not digits.is_empty() else 1

func _spawn_side_path(center: Vector2) -> void:
	var poly := Polygon2D.new()
	poly.z_index = -9
	poly.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	poly.texture = PATH_TEX
	poly.color = Color(0.85, 0.82, 0.78, 0.92)
	poly.polygon = PackedVector2Array([
		Vector2(center.x - 140.0, 0.0),
		Vector2(center.x - 80.0, center.y),
		Vector2(center.x + 80.0, center.y),
		Vector2(center.x + 140.0, 0.0),
		Vector2(center.x + 85.0, 0.0),
		Vector2(center.x + 50.0, center.y * 0.68),
		Vector2(center.x - 50.0, center.y * 0.68),
		Vector2(center.x - 85.0, 0.0)
	])
	add_child(poly)

func _spawn_detour_pack(center: Vector2, map_idx: int, rng: RandomNumberGenerator) -> void:
	var count := 3 + mini(2, map_idx / 3)
	var variants: Array[Dictionary] = [
		{"script": "res://scripts/enemies/DasherEnemy.gd", "tex": ""},
		{"script": "res://scripts/enemies/BomberEnemy.gd", "tex": ""},
		{"script": "res://scripts/enemies/BruteEnemy.gd", "tex": ""},
		{"script": "res://scripts/enemies/CasterEnemy.gd", "tex": ""},
		{"script": "res://scripts/enemies/DasherEnemy.gd", "tex": "res://assets/sprites/enemies/enemy_plague_hound.png"},
		{"script": "res://scripts/enemies/CasterEnemy.gd", "tex": "res://assets/sprites/enemies/enemy_wraith.png"},
		{"script": "res://scripts/enemies/BruteEnemy.gd", "tex": "res://assets/sprites/enemies/enemy_golem.png"},
		{"script": "res://scripts/enemies/BomberEnemy.gd", "tex": "res://assets/sprites/enemies/enemy_corrupt_paladin.png"}
	]
	for i in range(count):
		var scene := ENEMY_RANGED_SCENE if (i == count - 1 and map_idx >= 2) else ENEMY_MELEE_SCENE
		var enemy := scene.instantiate() as BaseEnemy
		var elite_tex := ""
		if scene == ENEMY_MELEE_SCENE and i >= 1:
			var v_idx := (map_idx * 2 + i) % variants.size()
			var entry: Dictionary = variants[v_idx]
			var scr := load(String(entry["script"])) as Script
			if scr != null:
				enemy.set_script(scr)
			elite_tex = String(entry["tex"])
		enemy.global_position = center + Vector2(rng.randf_range(-55.0, 55.0), rng.randf_range(-32.0, 32.0))
		enemy.base_max_hp *= (1.0 + float(map_idx - 1) * 0.18)
		enemy.base_damage *= (1.0 + float(map_idx - 1) * 0.12)
		add_child(enemy)
		if not elite_tex.is_empty() and ResourceLoader.exists(elite_tex):
			var spr := enemy.get_node_or_null("Polygon2D") as Sprite2D
			if spr != null:
				spr.region_enabled = false
				spr.texture = load(elite_tex) as Texture2D
				spr.hframes = 1
				spr.vframes = 1
				spr.scale = Vector2(0.88, 0.88)
				spr.modulate = Color.WHITE
				enemy.set("_has_anim_sheet", false)

func _spawn_obstacle_prop(parent: Node2D, tex_path: String, pos: Vector2, sc: Vector2, col_size: Vector2, burning: bool) -> void:
	if not ResourceLoader.exists(tex_path):
		return
	var body := StaticBody2D.new()
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0

	var tex := load(tex_path) as Texture2D
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.scale = sc
	if tex != null:
		spr.offset = Vector2(0.0, -tex.get_height() * 0.35)
	body.add_child(spr)

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = col_size
	shape.shape = rect
	body.add_child(shape)

	if burning:
		_attach_fire_vfx(body, Vector2(0.0, -18.0))
	parent.add_child(body)

func _spawn_prop_sprite(parent: Node2D, tex_path: String, pos: Vector2, sc: float) -> void:
	if not ResourceLoader.exists(tex_path):
		return
	var spr := Sprite2D.new()
	spr.texture = load(tex_path) as Texture2D
	spr.position = pos
	spr.scale = Vector2(sc, sc)
	parent.add_child(spr)

func _attach_fire_vfx(target: Node2D, offset_pos: Vector2) -> void:
	var glow := Sprite2D.new()
	glow.texture = LIGHT_TEX
	glow.position = offset_pos
	glow.scale = Vector2(0.65, 0.55)
	glow.modulate = Color(1.0, 0.45, 0.12, 0.45)
	target.add_child(glow)

	var flames := CPUParticles2D.new()
	flames.position = offset_pos
	flames.amount = 14
	flames.lifetime = 0.75
	flames.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	flames.emission_rect_extents = Vector2(18.0, 6.0)
	flames.direction = Vector2(0.0, -1.0)
	flames.spread = 22.0
	flames.gravity = Vector2(0.0, -35.0)
	flames.initial_velocity_min = 18.0
	flames.initial_velocity_max = 38.0
	flames.scale_amount_min = 3.0
	flames.scale_amount_max = 6.0
	flames.color = Color(1.0, 0.52, 0.12, 0.92)
	target.add_child(flames)

	var smoke := CPUParticles2D.new()
	smoke.position = offset_pos + Vector2(0.0, -12.0)
	smoke.amount = 8
	smoke.lifetime = 1.4
	smoke.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	smoke.emission_rect_extents = Vector2(14.0, 4.0)
	smoke.direction = Vector2(0.15, -1.0)
	smoke.spread = 18.0
	smoke.gravity = Vector2(0.0, -18.0)
	smoke.initial_velocity_min = 12.0
	smoke.initial_velocity_max = 22.0
	smoke.scale_amount_min = 5.0
	smoke.scale_amount_max = 9.0
	smoke.color = Color(0.18, 0.16, 0.16, 0.55)
	target.add_child(smoke)

func _spawn_treasure_chest(parent: Node2D, pos: Vector2) -> void:
	var area := Area2D.new()
	area.position = pos
	area.collision_layer = 32
	area.collision_mask = 2

	var spr := Sprite2D.new()
	spr.texture = load("res://assets/sprites/props/chest_closed.png") as Texture2D
	spr.scale = Vector2(0.65, 0.65)
	area.add_child(spr)

	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 22.0
	shape.shape = c
	area.add_child(shape)

	var state := {"opened": false}
	area.body_entered.connect(func(body: Node2D):
		if not state["opened"] and body.is_in_group("player"):
			state["opened"] = true
			spr.texture = load("res://assets/sprites/props/chest_open.png") as Texture2D
			AudioManager.play_sfx_path("res://assets/audio/sfx/loot_pickup.wav", 0.08, 1.0)
			GameManager.add_souls(20)
			var drop := LOOT_DROP_SCENE.instantiate() as LootDrop
			drop.global_position = area.global_position + Vector2(0.0, 18.0)
			drop.setup(EquipmentData.roll_random_drop(true, 1.25))
			call_deferred("add_child", drop)
	)
	parent.add_child(area)

func _spawn_breakable_prop(parent: Node2D, tex_path: String, pos: Vector2, sc: float) -> void:
	if not ResourceLoader.exists(tex_path):
		return
	var area := Area2D.new()
	area.position = pos
	area.collision_layer = 16
	area.collision_mask = 8

	var spr := Sprite2D.new()
	spr.texture = load(tex_path) as Texture2D
	spr.scale = Vector2(sc, sc)
	area.add_child(spr)

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(24.0, 24.0)
	shape.shape = rect
	area.add_child(shape)

	var broken := {"done": false}
	area.area_entered.connect(func(other: Area2D):
		if broken["done"]:
			return
		if other is HitboxComponent:
			broken["done"] = true
			AudioManager.play_sfx_path("res://assets/audio/sfx/wall_break.ogg", 0.14, -2.0)
			GameManager.add_souls(randi_range(6, 12))
			var sp := CPUParticles2D.new()
			sp.global_position = area.global_position
			sp.one_shot = true
			sp.explosiveness = 1.0
			sp.amount = 10
			sp.lifetime = 0.35
			sp.spread = 180.0
			sp.initial_velocity_min = 35.0
			sp.initial_velocity_max = 90.0
			sp.gravity = Vector2(0.0, 180.0)
			sp.scale_amount_min = 2.5
			sp.scale_amount_max = 4.5
			sp.color = Color(0.58, 0.42, 0.24) if tex_path.contains("barrel") else Color(0.32, 0.85, 0.95)
			get_parent().add_child(sp)
			sp.emitting = true
			get_tree().create_timer(0.5).timeout.connect(sp.queue_free)
			area.queue_free()
	)
	parent.add_child(area)

func _spawn_glow_prop(parent: Node2D, tex_path: String, pos: Vector2, sc: float, glow_color: Color, glow_scale: float, glow_energy: float) -> void:
	if not ResourceLoader.exists(tex_path):
		return
	var holder := Node2D.new()
	holder.position = pos
	var spr := Sprite2D.new()
	spr.texture = load(tex_path) as Texture2D
	spr.scale = Vector2(sc, sc)
	holder.add_child(spr)

	var light := PointLight2D.new()
	light.texture = LIGHT_TEX
	light.color = glow_color
	light.texture_scale = glow_scale
	light.energy = glow_energy
	light.position = Vector2(0.0, -8.0)
	holder.add_child(light)
	parent.add_child(holder)
