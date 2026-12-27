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
var _lightning_timer: float = 7.5
var _lightning_overlay: ColorRect = null
var _route_points: Array[Vector2] = []
var _route_min: Vector2 = Vector2(-900.0, -560.0)
var _route_max: Vector2 = Vector2(4900.0, 560.0)
var _boss_trigger_pos: Vector2 = Vector2(3550.0, 0.0)
var _secret_pos: Vector2 = Vector2(2260.0, -270.0)
var _detour_centers: Array[Vector2] = []

func get_route_points() -> Array[Vector2]:
	return _route_points

func get_route_bounds() -> Rect2:
	return Rect2(_route_min, _route_max - _route_min)

func _ready() -> void:
	_build_winding_route()
	_populate_world_richly()
	_apply_biome_atmosphere()
	_setup_side_quest(_parse_map_index())
	ChapterBanner.show_for_map(self, _parse_map_index())
	hud.bind_hero(hero)
	if hud.minimap != null and hud.minimap.has_method("set_route"):
		hud.minimap.set_route(_route_points, _route_min, _route_max)
	hud.set_quest(quest_key)
	hud.show_banner(intro_key, 3.8)
	boss.boss_defeated.connect(_on_boss_defeated)
	lore_scroll.collected.connect(_on_quest_completed)

	if ResourceLoader.exists(ambience_path):
		AudioManager.play_ambience(load(ambience_path))
	elif _parse_map_index() in [3, 4, 6, 7, 9, 10] and ResourceLoader.exists("res://assets/audio/ambience/dark_citadel_amb.ogg"):
		AudioManager.play_ambience(load("res://assets/audio/ambience/dark_citadel_amb.ogg"))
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

		# Live Biome Weather Layer (Rain / Ash / Fog / Lightning)
		if idx == 2 or idx == 8:
			var rain := CPUParticles2D.new()
			rain.z_index = 24
			rain.amount = 85
			rain.lifetime = 0.85
			rain.preprocess = 0.6
			rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			rain.emission_rect_extents = Vector2(360.0, 210.0)
			rain.direction = Vector2(-0.28, 1.0)
			rain.spread = 4.0
			rain.gravity = Vector2(-40.0, 320.0)
			rain.initial_velocity_min = 240.0
			rain.initial_velocity_max = 320.0
			rain.scale_amount_min = 1.2
			rain.scale_amount_max = 2.0
			rain.color = Color(0.68, 0.82, 1.0, 0.42)
			hero.add_child(rain)
			var l_layer := CanvasLayer.new()
			l_layer.layer = 5
			_lightning_overlay = ColorRect.new()
			_lightning_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
			_lightning_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_lightning_overlay.color = Color(0.86, 0.92, 1.0, 0.0)
			l_layer.add_child(_lightning_overlay)
			add_child(l_layer)
		elif idx == 9 or idx == 10:
			var ash := CPUParticles2D.new()
			ash.z_index = 22
			ash.amount = 50
			ash.lifetime = 3.6
			ash.preprocess = 1.2
			ash.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			ash.emission_rect_extents = Vector2(340.0, 200.0)
			ash.direction = Vector2(-0.2, 1.0)
			ash.gravity = Vector2(-12.0, 26.0)
			ash.initial_velocity_min = 12.0
			ash.initial_velocity_max = 28.0
			ash.scale_amount_min = 1.8
			ash.scale_amount_max = 3.2
			ash.color = Color(0.86, 0.84, 0.88, 0.65)
			hero.add_child(ash)
		elif idx == 3 or idx == 4:
			var fog := CPUParticles2D.new()
			fog.z_index = 18
			fog.amount = 18
			fog.lifetime = 5.0
			fog.preprocess = 2.0
			fog.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			fog.emission_rect_extents = Vector2(340.0, 190.0)
			fog.direction = Vector2(1.0, 0.0)
			fog.gravity = Vector2(6.0, 0.0)
			fog.initial_velocity_min = 8.0
			fog.initial_velocity_max = 16.0
			fog.scale_amount_min = 14.0
			fog.scale_amount_max = 24.0
			fog.color = Color(0.45, 0.56, 0.68, 0.10)
			hero.add_child(fog)

func _process(delta: float) -> void:
	_check_side_quest()
	if _lightning_overlay != null:
		_lightning_timer -= delta
		if _lightning_timer <= 0.0:
			_lightning_timer = randf_range(6.5, 13.0)
			_lightning_overlay.color.a = 0.28
			var tw := _lightning_overlay.create_tween()
			tw.tween_property(_lightning_overlay, "color:a", 0.0, 0.28)
			AudioManager.play_sfx_path("res://assets/audio/sfx/explosion_blast.ogg", 0.18, -14.0)
	if not _boss_triggered and hero != null and boss != null:
		var near_trigger := hero.global_position.distance_to(_boss_trigger_pos) <= 210.0
		var near_boss := hero.global_position.distance_to(boss.global_position) <= 270.0
		if near_trigger or near_boss:
			_boss_triggered = true
			if boss.has_method("awaken"):
				boss.awaken()
			AudioManager.play_sfx_path("res://assets/audio/sfx/boss_roar.wav", 0.05, 1.5)
			var b_idx := _parse_map_index()
			var boss_mus := "res://assets/audio/music/boss_epic_colossal.ogg" if b_idx >= 7 else "res://assets/audio/music/boss_battle_a.ogg"
			if not ResourceLoader.exists(boss_mus):
				boss_mus = "res://assets/audio/music/boss_tension.ogg"
			if ResourceLoader.exists(boss_mus):
				AudioManager.play_music(load(boss_mus), 1.0)
			hud.bind_boss(boss_name_key, boss.health_component)
			# Show only lore in the banner so the boss name isn't duplicated with BossBox
			hud.show_raw_banner(tr(boss_lore_key), 4.2)

func _on_quest_completed() -> void:
	var reward := WeaponData.create_weapon(weapon_id, weapon_key, weapon_atk, weapon_crit)
	hud.complete_quest(reward)

func _on_boss_defeated() -> void:
	if hero != null and hero.has_method("refill_flasks"):
		hero.refill_flasks()
	var biome_music := _select_biome_music()
	if ResourceLoader.exists(biome_music):
		AudioManager.play_music(load(biome_music), 1.8)
	var is_es := TranslationServer.get_locale().begins_with("es")
	hud.show_raw_banner("¡JEFE DERROTADO!" if is_es else "BOSS SLAIN!", 2.8)
	# Give the player a dramatic victory beat after the boss death animation before presenting the reward
	get_tree().create_timer(1.4).timeout.connect(func():
		if not is_inside_tree():
			return
		if is_final_map:
			hud.show_banner("UI_VICTORY_TITLE", 4.5)
		else:
			hud.show_banner("UI_PORTAL_OPEN", 4.0)
			hud.show_boon_choices()
		portal.activate()
	)

func _get_map_waypoints(map_idx: int) -> Array[Vector2]:
	match map_idx:
		1: # Oakhaven — Gentle uphill curving forest climb
			return [
				Vector2(-240, 260),
				Vector2(260, 220),
				Vector2(680, 40),
				Vector2(1180, -140),
				Vector2(1680, -280),
				Vector2(2180, -120),
				Vector2(2660, 90),
				Vector2(3160, -160),
				Vector2(3640, -300),
				Vector2(4100, -300)
			]
		2: # Whispering Mire — Wide serpentine swamp S-curves
			return [
				Vector2(-240, 0),
				Vector2(280, 280),
				Vector2(780, 320),
				Vector2(1180, -120),
				Vector2(1620, -360),
				Vector2(2120, -220),
				Vector2(2480, 260),
				Vector2(2980, 320),
				Vector2(3460, 0),
				Vector2(3980, -80)
			]
		3: # Catacombs — Angular subterranean zigzag halls
			return [
				Vector2(-240, 220),
				Vector2(460, 220),
				Vector2(460, -240),
				Vector2(1180, -240),
				Vector2(1180, 260),
				Vector2(1980, 260),
				Vector2(1980, -280),
				Vector2(2820, -280),
				Vector2(3180, 0),
				Vector2(3720, 0)
			]
		4: # Sunken Crypts — Deep descending loop climbing to the sanctum
			return [
				Vector2(-240, -260),
				Vector2(380, -180),
				Vector2(720, 220),
				Vector2(1240, 420),
				Vector2(1860, 360),
				Vector2(2280, 40),
				Vector2(2560, -320),
				Vector2(3080, -360),
				Vector2(3540, -120),
				Vector2(4020, -120)
			]
		5: # Emerald Blight — Winding spiral spore trail
			return [
				Vector2(-240, 120),
				Vector2(280, -260),
				Vector2(860, -340),
				Vector2(1320, 40),
				Vector2(1740, 340),
				Vector2(2280, 180),
				Vector2(2560, -240),
				Vector2(3120, -340),
				Vector2(3580, 40),
				Vector2(4060, 40)
			]
		6: # Clockwork Abbey — Grand diagonal stair-step ascent
			return [
				Vector2(-240, 420),
				Vector2(420, 420),
				Vector2(680, 120),
				Vector2(1320, 120),
				Vector2(1620, -180),
				Vector2(2260, -180),
				Vector2(2560, -480),
				Vector2(3220, -480),
				Vector2(3620, -480),
				Vector2(4040, -480)
			]
		7: # Magma Forges — Steep mountain switchback climb
			return [
				Vector2(-240, 520),
				Vector2(620, 480),
				Vector2(980, 240),
				Vector2(420, 0),
				Vector2(820, -260),
				Vector2(1580, -320),
				Vector2(1240, -620),
				Vector2(1980, -780),
				Vector2(2680, -780),
				Vector2(3180, -780)
			]
		8: # Bastion — Fortified L-turn ramparts & gatehouse
			return [
				Vector2(-240, 320),
				Vector2(680, 320),
				Vector2(1460, 320),
				Vector2(1860, 260),
				Vector2(1860, -260),
				Vector2(1860, -620),
				Vector2(2460, -620),
				Vector2(3060, -460),
				Vector2(3540, -460),
				Vector2(3980, -460)
			]
		9: # Ashen Ramparts — High-altitude alpine ridge zig-zag
			return [
				Vector2(-240, 480),
				Vector2(380, 220),
				Vector2(980, 380),
				Vector2(1480, 0),
				Vector2(2040, -180),
				Vector2(2360, -520),
				Vector2(2920, -420),
				Vector2(3320, -740),
				Vector2(3820, -740),
				Vector2(4220, -740)
			]
		_: # Map 10 Citadel — Grand ceremonial ascending causeway
			return [
				Vector2(-240, 540),
				Vector2(360, 380),
				Vector2(980, 440),
				Vector2(1420, 140),
				Vector2(1080, -160),
				Vector2(1680, -420),
				Vector2(2360, -340),
				Vector2(2880, -680),
				Vector2(3480, -720),
				Vector2(4040, -720)
			]

func _get_route_texture(map_idx: int) -> Texture2D:
	if map_idx in [2, 5]:
		var bridge := "res://assets/sprites/tilesets/path_wood_bridge.png"
		if ResourceLoader.exists(bridge):
			return load(bridge) as Texture2D
	elif map_idx in [6, 7, 8, 9, 10]:
		var stairs := "res://assets/sprites/tilesets/path_stone_stairs.png"
		if ResourceLoader.exists(stairs):
			return load(stairs) as Texture2D
	return PATH_TEX

func _sample_route(t: float) -> Vector2:
	if _route_points.is_empty():
		return Vector2.ZERO
	if _route_points.size() == 1:
		return _route_points[0]
	var total := 0.0
	var seg_lens: Array[float] = []
	for i in range(_route_points.size() - 1):
		var l := _route_points[i].distance_to(_route_points[i + 1])
		seg_lens.append(l)
		total += l
	if total <= 0.001:
		return _route_points[0]
	var target := clampf(t, 0.0, 1.0) * total
	var acc := 0.0
	for i in range(seg_lens.size()):
		var l := seg_lens[i]
		if acc + l >= target:
			var local_t := (target - acc) / maxf(l, 0.001)
			return _route_points[i].lerp(_route_points[i + 1], local_t)
		acc += l
	return _route_points[_route_points.size() - 1]

func _sample_route_tangent(t: float) -> Vector2:
	var a := _sample_route(maxf(0.0, t - 0.02))
	var b := _sample_route(minf(1.0, t + 0.02))
	var d := b - a
	return d.normalized() if d.length_squared() > 0.0001 else Vector2.RIGHT

func _dist_to_route(pos: Vector2) -> float:
	if _route_points.is_empty():
		return 9999.0
	var best := 999999.0
	for i in range(_route_points.size() - 1):
		var a := _route_points[i]
		var b := _route_points[i + 1]
		var closest := Geometry2D.get_closest_point_to_segment(pos, a, b)
		best = minf(best, pos.distance_to(closest))
	return best

func _smooth_route(raw_pts: Array[Vector2]) -> Array[Vector2]:
	if raw_pts.size() < 3:
		return raw_pts
	var curve := Curve2D.new()
	curve.bake_interval = 42.0
	for i in range(raw_pts.size()):
		var p := raw_pts[i]
		var prev := raw_pts[maxi(0, i - 1)]
		var nxt := raw_pts[mini(raw_pts.size() - 1, i + 1)]
		var handle := (nxt - prev) * 0.22
		curve.add_point(p, -handle if i > 0 else Vector2.ZERO, handle if i < raw_pts.size() - 1 else Vector2.ZERO)
	var baked := curve.get_baked_points()
	var out: Array[Vector2] = []
	for pt in baked:
		out.append(pt)
	return out if out.size() >= 2 else raw_pts

func _build_winding_route() -> void:
	var map_idx := _parse_map_index()
	_route_points = _smooth_route(_get_map_waypoints(map_idx))

	var min_x := _route_points[0].x
	var max_x := _route_points[0].x
	var min_y := _route_points[0].y
	var max_y := _route_points[0].y
	for p in _route_points:
		min_x = minf(min_x, p.x)
		max_x = maxf(max_x, p.x)
		min_y = minf(min_y, p.y)
		max_y = maxf(max_y, p.y)

	_route_min = Vector2(min_x - 620.0, min_y - 520.0)
	_route_max = Vector2(max_x + 760.0, max_y + 520.0)

	# Expand Ground polygon to cover the entire winding map + margin
	var ground := get_node_or_null("Ground") as Polygon2D
	if ground != null:
		ground.polygon = PackedVector2Array([
			Vector2(_route_min.x - 160.0, _route_min.y - 160.0),
			Vector2(_route_max.x + 160.0, _route_min.y - 160.0),
			Vector2(_route_max.x + 160.0, _route_max.y + 160.0),
			Vector2(_route_min.x - 160.0, _route_max.y + 160.0)
		])

	# Hide old straight CobbleMain road if present
	var old_cobble := get_node_or_null("CobbleMain") as CanvasItem
	if old_cobble != null:
		old_cobble.visible = false

	# Rebuild LongArenaBounds collision walls to match the winding bounding box
	var bounds := get_node_or_null("LongArenaBounds") as StaticBody2D
	if bounds != null:
		var bw := _route_max.x - _route_min.x
		var bh := _route_max.y - _route_min.y
		var cx := (_route_min.x + _route_max.x) * 0.5
		var cy := (_route_min.y + _route_max.y) * 0.5
		var top_w := bounds.get_node_or_null("TopWall") as CollisionShape2D
		var bot_w := bounds.get_node_or_null("BottomWall") as CollisionShape2D
		var left_w := bounds.get_node_or_null("LeftWall") as CollisionShape2D
		var right_w := bounds.get_node_or_null("RightWall") as CollisionShape2D
		if top_w != null:
			top_w.position = Vector2(cx, _route_min.y + 12.0)
			var hs := RectangleShape2D.new()
			hs.size = Vector2(bw + 40.0, 24.0)
			top_w.shape = hs
			if bot_w != null:
				bot_w.position = Vector2(cx, _route_max.y - 12.0)
				bot_w.shape = hs
		if left_w != null:
			left_w.position = Vector2(_route_min.x + 12.0, cy)
			var vs := RectangleShape2D.new()
			vs.size = Vector2(24.0, bh + 40.0)
			left_w.shape = vs
			if right_w != null:
				right_w.position = Vector2(_route_max.x - 12.0, cy)
				right_w.shape = vs

	# Clear ALL old straight-line placeholder sprites in Props across all 10 maps
	var props_root := get_node_or_null("Props") as Node2D
	if props_root != null:
		for ch in props_root.get_children():
			var n := String(ch.name)
			if n.begins_with("Tree") or n.begins_with("House") or n.begins_with("Rock") or n.begins_with("Pillar") or n.begins_with("Crystal") or n.begins_with("Obelisk"):
				ch.queue_free()

	# Render the winding main road (border + tiled texture)
	var packed := PackedVector2Array(_route_points)
	var road_border := Line2D.new()
	road_border.name = "WindingRoadBorder"
	road_border.z_index = -9
	road_border.points = packed
	road_border.width = 166.0
	road_border.joint_mode = Line2D.LINE_JOINT_ROUND
	road_border.begin_cap_mode = Line2D.LINE_CAP_ROUND
	road_border.end_cap_mode = Line2D.LINE_CAP_ROUND
	if map_idx in [7, 9, 10] and ResourceLoader.exists("res://assets/sprites/tilesets/wall_cliff_mountain.png"):
		road_border.texture = load("res://assets/sprites/tilesets/wall_cliff_mountain.png") as Texture2D
		road_border.texture_mode = Line2D.LINE_TEXTURE_TILE
		road_border.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		road_border.default_color = Color(0.75, 0.72, 0.70, 0.92)
	else:
		road_border.default_color = Color(0.14, 0.12, 0.10, 0.65)
	add_child(road_border)

	var road := Line2D.new()
	road.name = "WindingRoad"
	road.z_index = -9
	road.points = packed
	road.width = 144.0
	road.texture = _get_route_texture(map_idx)
	road.texture_mode = Line2D.LINE_TEXTURE_TILE
	road.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	road.joint_mode = Line2D.LINE_JOINT_ROUND
	road.begin_cap_mode = Line2D.LINE_CAP_ROUND
	road.end_cap_mode = Line2D.LINE_CAP_ROUND
	road.default_color = Color(0.95, 0.92, 0.88, 0.98)
	add_child(road)

	# Render a wide stone plaza at the Boss Arena end
	var boss_pos := _route_points[_route_points.size() - 1]
	var plaza := Polygon2D.new()
	plaza.name = "BossArenaPlaza"
	plaza.z_index = -9
	plaza.texture = PATH_TEX
	plaza.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	plaza.color = Color(0.86, 0.82, 0.80, 0.96)
	var p_pts := PackedVector2Array()
	for i in range(16):
		var a := float(i) * TAU / 16.0
		p_pts.append(boss_pos + Vector2(cos(a) * 280.0, sin(a) * 210.0))
	plaza.polygon = p_pts
	add_child(plaza)

	# Frame the Boss Arena plaza perimeter so its edge blends naturally with the terrain
	var props_for_ring := get_node_or_null("Props") as Node2D
	if props_for_ring == null:
		props_for_ring = Node2D.new()
		props_for_ring.name = "Props"
		props_for_ring.y_sort_enabled = true
		add_child(props_for_ring)
	for i in range(8):
		var a := float(i) * TAU / 8.0
		var ring_p := boss_pos + Vector2(cos(a) * 282.0, sin(a) * 212.0)
		if ring_p.distance_to(portal.position if portal != null else boss_pos + Vector2(235, 0)) < 75.0:
			continue
		if i % 2 == 0:
			_spawn_glow_prop(props_for_ring, "res://assets/sprites/props/iron_brazier_lit.png", ring_p, 0.85, Color(1.0, 0.56, 0.16), 0.95, 0.56)
		else:
			_spawn_obstacle_prop(props_for_ring, "res://assets/sprites/props/broken_pillar.png" if map_idx not in [1, 2, 5] else "res://assets/sprites/props/moss_rock.png", ring_p, Vector2(0.95, 0.95), Vector2(22.0, 14.0), false)

	# Update Camera2D limits on the hero so climbing vertically works smoothly
	if hero != null:
		if GameManager.use_pending_spawn:
			hero.position = GameManager.pending_spawn_pos
			GameManager.use_pending_spawn = false
		else:
			hero.position = _route_points[0]
		var cam := hero.get_node_or_null("Camera2D") as Camera2D
		if cam != null:
			cam.limit_left = int(_route_min.x)
			cam.limit_top = int(_route_min.y)
			cam.limit_right = int(_route_max.x)
			cam.limit_bottom = int(_route_max.y)

	# Position Boss, Portal, Trigger, Checkpoint, Secret Chamber along the curve
	var end_dir := _sample_route_tangent(0.98)
	if absf(end_dir.x) < 0.2:
		end_dir = Vector2.RIGHT
	_boss_trigger_pos = _sample_route(0.85)
	if boss != null:
		boss.position = boss_pos
	if portal != null:
		portal.position = boss_pos + end_dir * 235.0

	var chk := get_node_or_null("CheckpointShrine") as Node2D
	if chk != null:
		var chk_t := 0.74
		var chk_tan := _sample_route_tangent(chk_t)
		var chk_norm := Vector2(-chk_tan.y, chk_tan.x)
		chk.position = _sample_route(chk_t) + chk_norm * 58.0
		_spawn_wandering_merchant(chk.position + Vector2(64.0, 6.0))
		if ResourceLoader.exists("res://assets/sprites/props/campfire_lit.png"):
			_spawn_glow_prop(self, "res://assets/sprites/props/campfire_lit.png", chk.position + Vector2(-56.0, 12.0), 0.72, Color(1.0, 0.56, 0.16), 1.05, 0.70)

	# Spawn 3 explosive barrels & 1 optional Cursed Altar along the route
	for bt in [0.28, 0.52, 0.66]:
		var bp := _sample_route(bt)
		var btan := _sample_route_tangent(bt)
		var bnrm := Vector2(-btan.y, btan.x)
		_spawn_explosive_barrel(bp + bnrm * 38.0)

	var altar_pos := _sample_route(0.42) + Vector2(0.0, -56.0)
	_spawn_cursed_altar(altar_pos)

	# Secret chamber branches off ~48% along the route
	var sec_anchor := _sample_route(0.48)
	var sec_tan := _sample_route_tangent(0.48)
	var sec_norm := Vector2(-sec_tan.y, sec_tan.x)
	if sec_norm.y > 0.0:
		sec_norm = -sec_norm
	_secret_pos = sec_anchor + sec_norm * 245.0
	var secret := get_node_or_null("SecretChamber") as Node2D
	if secret != null:
		secret.position = _secret_pos
	var hwall := get_node_or_null("HiddenWall1") as Node2D
	if hwall != null:
		# SecretChamber opens on its left side (x = -60)
		hwall.position = _secret_pos + Vector2(-60.0, 0.0)
	if lore_scroll != null:
		lore_scroll.position = _secret_pos

	# Distribute existing Wave enemies, Spikes, and Torches along the winding curve
	var wave_nodes: Array[Node2D] = []
	var spike_nodes: Array[Node2D] = []
	var torch_nodes: Array[Node2D] = []
	for ch in get_children():
		if ch is Node2D:
			var n := String(ch.name)
			if n.begins_with("Wave"):
				wave_nodes.append(ch as Node2D)
			elif n.begins_with("Spike"):
				spike_nodes.append(ch as Node2D)
			elif n.begins_with("Torch"):
				torch_nodes.append(ch as Node2D)

	var rng := RandomNumberGenerator.new()
	rng.seed = hash(name) + 77
	for i in range(wave_nodes.size()):
		var t := lerpf(0.10, 0.78, float(i) / maxf(1.0, float(wave_nodes.size() - 1)))
		var base_p := _sample_route(t)
		var tang := _sample_route_tangent(t)
		var nrm := Vector2(-tang.y, tang.x)
		wave_nodes[i].position = base_p + nrm * rng.randf_range(-44.0, 44.0)

	for i in range(spike_nodes.size()):
		var t := lerpf(0.18, 0.70, float(i) / maxf(1.0, float(spike_nodes.size() - 1)))
		spike_nodes[i].position = _sample_route(t)

	for i in range(torch_nodes.size()):
		var t := lerpf(0.05, 0.90, float(i) / maxf(1.0, float(torch_nodes.size() - 1)))
		var tang := _sample_route_tangent(t)
		var nrm := Vector2(-tang.y, tang.x)
		torch_nodes[i].position = _sample_route(t) + nrm * (82.0 if (i % 2 == 0) else -82.0)

	# Keep AtmosphereParticles centered over the full route bounding box
	var atm := get_node_or_null("AtmosphereParticles") as CPUParticles2D
	if atm != null:
		atm.position = (_route_min + _route_max) * 0.5
		atm.emission_rect_extents = (_route_max - _route_min) * 0.5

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
	var is_mountain := map_idx in [7, 9, 10]
	var boss_pos := _route_points[_route_points.size() - 1] if not _route_points.is_empty() else Vector2(4100.0, 0.0)

	# 1. Branched side paths & enemy clearings curving off the winding main route
	_detour_centers.clear()
	var detour_ts: Array[float] = [0.22, 0.36, 0.60, 0.72]
	for idx_d in range(detour_ts.size()):
		var t: float = detour_ts[idx_d]
		var anchor := _sample_route(t)
		var tang := _sample_route_tangent(t)
		var nrm := Vector2(-tang.y, tang.x)
		var side := -1.0 if (idx_d % 2 == 0) else 1.0
		var dpos := anchor + nrm * (side * 225.0)
		_detour_centers.append(dpos)
		_spawn_side_path_segment(anchor, dpos)
		_spawn_detour_pack(dpos, map_idx, rng)
		var chest_kind := "normal"
		if idx_d == detour_ts.size() - 1:
			chest_kind = "legendary"
		elif idx_d == 1:
			chest_kind = "cursed"
		_spawn_treasure_chest(props_root, dpos + nrm * (side * 34.0), chest_kind)

	# Living crows perched along the route that scatter & fly away when the hero approaches
	if ResourceLoader.exists("res://assets/sprites/props/spectral_crow.png"):
		for ci in range(6):
			var ct := lerpf(0.12, 0.78, float(ci) / 5.0)
			var cp := _sample_route(ct) + Vector2(rng.randf_range(-42.0, 42.0), rng.randf_range(-34.0, 34.0))
			_spawn_living_crow(props_root, cp)

	# Biome-specific monument accents (Clockwork Abbey gears / Volcanic ash trees)
	if map_idx == 6 and ResourceLoader.exists("res://assets/sprites/props/clockwork_gear_ruin.png"):
		for gi in range(4):
			var gp := _sample_route(lerpf(0.16, 0.76, float(gi) / 3.0)) + Vector2(0.0, -135.0 if gi % 2 == 0 else 135.0)
			_spawn_obstacle_prop(props_root, "res://assets/sprites/props/clockwork_gear_ruin.png", gp, Vector2(1.0, 1.0), Vector2(36.0, 20.0), false)
	elif map_idx in [7, 9, 10] and ResourceLoader.exists("res://assets/sprites/props/ash_dead_tree.png"):
		for ai in range(5):
			var ap := _sample_route(lerpf(0.14, 0.78, float(ai) / 4.0)) + Vector2(0.0, -140.0 if ai % 2 == 0 else 140.0)
			_spawn_obstacle_prop(props_root, "res://assets/sprites/props/ash_dead_tree.png", ap, Vector2(1.2, 1.2), Vector2(22.0, 14.0), false)

	# Warm campfire near start + interactive Healing Shrine mid-route
	if ResourceLoader.exists("res://assets/sprites/props/campfire_warm.png"):
		_spawn_glow_prop(props_root, "res://assets/sprites/props/campfire_warm.png", _sample_route(0.05) + Vector2(58.0, -44.0), 0.78, Color(1.0, 0.58, 0.18), 1.15, 0.72)
	if ResourceLoader.exists("res://assets/sprites/props/altar_healing.png"):
		_spawn_healing_shrine(props_root, _sample_route(0.50) + Vector2(0.0, -78.0))

	# Atmospheric banners, ruined gothic arch, soul lanterns, blood fountain & candles framing Boss Arena entry
	var gate_pos := _boss_trigger_pos
	var gate_tan := _sample_route_tangent(0.85)
	var gate_nrm := Vector2(-gate_tan.y, gate_tan.x)
	_spawn_prop_sprite(props_root, "res://assets/sprites/props/ruined_arch.png", gate_pos + Vector2(0.0, -28.0), 1.25)
	_spawn_prop_sprite(props_root, "res://assets/sprites/props/skull_banner.png", gate_pos + gate_nrm * 105.0, 0.95)
	_spawn_prop_sprite(props_root, "res://assets/sprites/props/skull_banner.png", gate_pos - gate_nrm * 105.0, 0.95)
	_spawn_glow_prop(props_root, "res://assets/sprites/props/soul_lantern.png", gate_pos + gate_tan * 45.0 + gate_nrm * 96.0, 0.95, Color(0.25, 1.0, 0.58), 1.1, 0.65)
	_spawn_glow_prop(props_root, "res://assets/sprites/props/soul_lantern.png", gate_pos + gate_tan * 45.0 - gate_nrm * 96.0, 0.95, Color(0.25, 1.0, 0.58), 1.1, 0.65)
	_spawn_glow_prop(props_root, "res://assets/sprites/props/ritual_candle.png", gate_pos - gate_tan * 28.0 + gate_nrm * 32.0, 0.72, Color(1.0, 0.62, 0.24), 0.75, 0.55)
	var brazier_tex := "res://assets/sprites/props/brazier_blue.png" if (map_idx in [3, 4, 6, 8, 10] and ResourceLoader.exists("res://assets/sprites/props/brazier_blue.png")) else "res://assets/sprites/props/iron_brazier_lit.png"
	var brazier_col := Color(0.30, 0.78, 1.0) if brazier_tex.ends_with("brazier_blue.png") else Color(1.0, 0.56, 0.16)
	_spawn_glow_prop(props_root, brazier_tex, gate_pos - gate_tan * 42.0 + gate_nrm * 82.0, 0.92, brazier_col, 1.15, 0.68)
	_spawn_glow_prop(props_root, brazier_tex, gate_pos - gate_tan * 42.0 - gate_nrm * 82.0, 0.92, brazier_col, 1.15, 0.68)
	_spawn_glow_prop(props_root, "res://assets/sprites/props/blood_fountain.png", boss_pos + Vector2(-145.0, 145.0), 0.85, Color(1.0, 0.18, 0.22), 0.95, 0.58)
	_spawn_obstacle_prop(props_root, "res://assets/sprites/props/altar_blood.png", boss_pos + Vector2(-145.0, -145.0), Vector2(0.85, 0.85), Vector2(44.0, 20.0), true)

	# Scatter biome-appropriate ground decals along the winding route (breaks tile repetition)
	var decal_pool: Array[String] = []
	if map_idx in [1, 2, 5]:
		decal_pool = ["res://assets/sprites/props/decal_autumn_leaves.png", "res://assets/sprites/props/decal_bones.png", "res://assets/sprites/props/decal_broken_shield.png"]
	elif map_idx in [7, 9, 10]:
		decal_pool = ["res://assets/sprites/props/decal_lava_crack.png", "res://assets/sprites/props/decal_bones.png", "res://assets/sprites/props/decal_blood_pool.png"]
	else:
		decal_pool = ["res://assets/sprites/props/decal_blood_pool.png", "res://assets/sprites/props/decal_bones.png", "res://assets/sprites/props/decal_broken_shield.png"]
	var valid_decals: Array[String] = []
	for dp in decal_pool:
		if ResourceLoader.exists(dp):
			valid_decals.append(dp)
	if not valid_decals.is_empty():
		for di in range(28):
			var dt := rng.randf_range(0.04, 0.96)
			var base_p := _sample_route(dt)
			var dtang := _sample_route_tangent(dt)
			var dnrm := Vector2(-dtang.y, dtang.x)
			var dspr := Sprite2D.new()
			dspr.texture = load(valid_decals[di % valid_decals.size()]) as Texture2D
			dspr.position = base_p + dnrm * rng.randf_range(-58.0, 58.0)
			dspr.z_index = -8
			dspr.rotation = rng.randf_range(-0.35, 0.35)
			var dsc := rng.randf_range(0.45, 0.72)
			dspr.scale = Vector2(dsc, dsc)
			dspr.modulate = Color(1.0, 1.0, 1.0, 0.88)
			add_child(dspr)

	# Keep clear list (spawn, boss arena, secret chamber, detours, checkpoint, portal)
	var keep_clear: Array[Vector2] = [boss_pos, _secret_pos, _boss_trigger_pos]
	if not _route_points.is_empty():
		keep_clear.append(_route_points[0])
	for d in _detour_centers:
		keep_clear.append(d)
	for child in get_children():
		if child is Node2D and (child.name.begins_with("Secret") or child.name.begins_with("Hidden") or child.name.begins_with("Checkpoint") or child.name.begins_with("Lore") or child.name.begins_with("Portal")):
			keep_clear.append((child as Node2D).position)

	# 2. Ruined & burning structures WITH collision lining the winding route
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

	for i in range(10):
		var t := lerpf(0.08, 0.80, float(i) / 9.0)
		var anchor := _sample_route(t)
		var tang := _sample_route_tangent(t)
		var nrm := Vector2(-tang.y, tang.x)
		var side := -1.0 if (i % 2 == 0) else 1.0
		var pos := anchor + nrm * (side * rng.randf_range(128.0, 158.0))
		if _is_near_any(pos, keep_clear, 140.0):
			continue
		var tex_path: String = ruin_paths[i % ruin_paths.size()]
		var burning := (i % 2 == 0)
		_spawn_obstacle_prop(props_root, tex_path, pos, Vector2(1.42, 1.42), Vector2(44.0, 20.0), burning)
		_spawn_breakable_prop(props_root, "res://assets/sprites/props/barrel_wood.png" if (i % 2 == 0) else "res://assets/sprites/props/urn_runic.png", anchor + nrm * (side * 86.0), 0.52)
		if i % 3 == 0:
			_spawn_prop_sprite(props_root, "res://assets/sprites/props/demon_skull_trophy.png" if (i % 2 == 0) else "res://assets/sprites/props/bone_shrine.png", pos + Vector2(-42.0, 20.0), 0.90)
		elif i % 3 == 1:
			_spawn_glow_prop(props_root, "res://assets/sprites/props/lantern_post.png" if is_outdoor_forest else "res://assets/sprites/props/iron_brazier_lit.png", pos + Vector2(42.0, 18.0), 0.92, Color(1.0, 0.62, 0.22), 1.05, 0.60)
		elif is_mountain:
			_spawn_glow_prop(props_root, "res://assets/sprites/props/burning_stump.png", pos + Vector2(48.0, 20.0), 0.90, Color(1.0, 0.45, 0.14), 1.0, 0.60)

	# 3. Dense corridor-aware forest walls, mountain cliffs, or dungeon pillars guiding the player
	var tree_lg := "res://assets/sprites/props/dead_willow.png" if (map_idx == 2 or map_idx == 5) else "res://assets/sprites/props/oak_dark.png"
	var tree_md := "res://assets/sprites/props/oak_dark.png" if (map_idx == 1 or map_idx == 8) else "res://assets/sprites/props/dead_willow.png"
	var bush := "res://assets/sprites/props/swamp_reeds.png" if (map_idx == 2 or map_idx == 5) else "res://assets/sprites/props/pine_dark.png"
	var log_prop := "res://assets/sprites/props/moss_trunk.png"
	var rock := "res://assets/sprites/props/moss_rock.png"
	var mush_a := "res://assets/sprites/props/mushroom_glow.png"
	var mush_b := "res://assets/sprites/props/mushroom_glow_tall.png"
	var grave := "res://assets/sprites/props/gravestone_gothic.png"
	var crystal := "res://assets/sprites/props/arcane_crystal.png"

	var step_x := 112.0 if is_outdoor_forest else 128.0
	var step_y := 104.0 if is_outdoor_forest else 124.0
	var y_cur := _route_min.y + 80.0
	while y_cur < _route_max.y - 60.0:
		var x_cur := _route_min.x + 80.0
		while x_cur < _route_max.x - 60.0:
			var p := Vector2(x_cur + rng.randf_range(-28.0, 28.0), y_cur + rng.randf_range(-24.0, 24.0))
			var d_route := _dist_to_route(p)
			# Only populate dense walls just outside the walkable corridor (keep performance crisp by capping outer void)
			if d_route >= 118.0 and d_route <= 360.0 and p.distance_to(boss_pos) > 280.0 and not _is_near_any(p, keep_clear, 130.0):
				if is_outdoor_forest:
					var tpath := tree_lg if rng.randf() < 0.58 else tree_md
					var sc := rng.randf_range(1.42, 1.82)
					_spawn_obstacle_prop(props_root, tpath, p, Vector2(sc, sc), Vector2(22.0, 14.0), false)
					if rng.randf() < 0.42:
						_spawn_prop_sprite(props_root, bush, p + Vector2(rng.randf_range(-32, 32), 18.0), 1.45)
					elif rng.randf() < 0.22:
						_spawn_glow_prop(props_root, mush_a if rng.randf() < 0.5 else mush_b, p + Vector2(rng.randf_range(-24, 24), 20.0), 0.72, Color(0.22, 0.88, 1.0), 0.55, 0.42)
				elif is_mountain:
					var roll := rng.randf()
					if roll < 0.62:
						_spawn_obstacle_prop(props_root, rock, p, Vector2(rng.randf_range(1.35, 1.85), rng.randf_range(1.35, 1.85)), Vector2(28.0, 18.0), false)
					elif roll < 0.82:
						_spawn_obstacle_prop(props_root, "res://assets/sprites/props/broken_pillar.png", p, Vector2(1.1, 1.1), Vector2(22.0, 14.0), rng.randf() < 0.35)
					else:
						_spawn_glow_prop(props_root, "res://assets/sprites/props/burning_stump.png" if rng.randf() < 0.5 else "res://assets/sprites/props/iron_brazier_lit.png", p, 0.88, Color(1.0, 0.48, 0.14), 0.95, 0.56)
				else:
					var roll := rng.randf()
					if roll < 0.55:
						_spawn_obstacle_prop(props_root, "res://assets/sprites/props/broken_pillar.png", p, Vector2(1.05, 1.05), Vector2(22.0, 14.0), rng.randf() < 0.20)
					elif roll < 0.78:
						_spawn_glow_prop(props_root, crystal if rng.randf() < 0.5 else "res://assets/sprites/props/iron_brazier_lit.png", p, 0.84, Color(0.76, 0.34, 1.0) if rng.randf() < 0.5 else Color(1.0, 0.56, 0.16), 0.85, 0.52)
					else:
						_spawn_prop_sprite(props_root, grave if rng.randf() < 0.5 else log_prop, p, 0.92)
			x_cur += step_x
		y_cur += step_y

func _spawn_explosive_barrel(pos: Vector2) -> void:
	var tex_path := "res://assets/sprites/props/barrel_explosive.png"
	if not ResourceLoader.exists(tex_path):
		tex_path = "res://assets/sprites/props/barrel_wood.png"
	if not ResourceLoader.exists(tex_path):
		return
	var area := Area2D.new()
	area.position = pos
	area.collision_layer = 16
	area.collision_mask = 8
	var spr := Sprite2D.new()
	spr.texture = load(tex_path) as Texture2D
	spr.scale = Vector2(0.58, 0.58)
	spr.modulate = Color(1.25, 0.52, 0.42)
	area.add_child(spr)
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 16.0
	shape.shape = c
	area.add_child(shape)
	var done := {"flag": false}
	area.area_entered.connect(func(other: Area2D):
		if done["flag"] or not (other is HitboxComponent):
			return
		done["flag"] = true
		AudioManager.play_sfx_path("res://assets/audio/sfx/explosion_blast.ogg", 0.08, 1.5)
		var sp := CPUParticles2D.new()
		sp.global_position = area.global_position
		sp.z_index = 32
		sp.one_shot = true
		sp.explosiveness = 1.0
		sp.amount = 22
		sp.lifetime = 0.45
		sp.spread = 180.0
		sp.initial_velocity_min = 45.0
		sp.initial_velocity_max = 135.0
		sp.scale_amount_min = 3.0
		sp.scale_amount_max = 6.0
		sp.color = Color(1.0, 0.48, 0.12)
		get_parent().add_child(sp)
		sp.emitting = true
		get_tree().create_timer(0.6).timeout.connect(sp.queue_free)
		var cr := Polygon2D.new()
		cr.global_position = area.global_position
		cr.z_index = -8
		var cpts := PackedVector2Array()
		for i in range(12):
			var a := float(i) * TAU / 12.0
			cpts.append(Vector2(cos(a) * 42.0, sin(a) * 22.0))
		cr.polygon = cpts
		cr.color = Color(0.06, 0.04, 0.04, 0.58)
		get_parent().add_child(cr)
		var ctw := cr.create_tween()
		ctw.tween_interval(10.0)
		ctw.tween_property(cr, "modulate:a", 0.0, 4.0)
		ctw.chain().tween_callback(cr.queue_free)
		for n in get_children():
			if n is BaseEnemy and area.global_position.distance_to((n as Node2D).global_position) <= 105.0:
				var e := n as BaseEnemy
				e.health_component.take_damage(55.0, true)
				e.apply_status("burn", 3.0)
				e._on_hit_received({"damage": 55.0, "is_crit": true, "origin": area.global_position, "knockback": 180.0})
		area.queue_free()
	)
	add_child(area)

func _spawn_cursed_altar(pos: Vector2) -> void:
	var tex_path := "res://assets/sprites/props/altar_cursed.png"
	if not ResourceLoader.exists(tex_path):
		tex_path = "res://assets/sprites/props/altar_blood.png"
	if not ResourceLoader.exists(tex_path):
		return
	var area := Area2D.new()
	area.position = pos
	area.collision_layer = 32
	area.collision_mask = 2
	var glow := Sprite2D.new()
	glow.texture = LIGHT_TEX
	glow.scale = Vector2(0.55, 0.55)
	glow.modulate = Color(0.95, 0.18, 0.32, 0.50)
	area.add_child(glow)
	var spr := Sprite2D.new()
	spr.texture = load(tex_path) as Texture2D
	spr.scale = Vector2(0.75, 0.75)
	area.add_child(spr)
	var col := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 26.0
	col.shape = c
	area.add_child(col)
	var used := {"flag": false}
	area.body_entered.connect(func(body: Node2D):
		if used["flag"] or not (body is BaseHero):
			return
		used["flag"] = true
		var h := body as BaseHero
		h.health_component.current_hp = maxf(1.0, h.health_component.current_hp * 0.80)
		h.health_component.health_changed.emit(h.health_component.current_hp, h.health_component.max_hp)
		var drop := LOOT_DROP_SCENE.instantiate() as LootDrop
		drop.global_position = area.global_position + Vector2(0.0, 26.0)
		drop.setup(EquipmentData.roll_random_drop(true, 1.35))
		call_deferred("add_child", drop)
		glow.modulate = Color(0.35, 0.35, 0.35, 0.25)
		AudioManager.play_sfx_path("res://assets/audio/sfx/boss_roar.wav", 0.14, -4.0)
		var is_es := TranslationServer.get_locale().begins_with("es")
		GameManager.loot_notification.emit("Altar Maldito: -20% HP → ¡Reliquia Rara+!" if is_es else "Cursed Altar: -20% HP → Rare+ Relic!")
	)
	add_child(area)

func _spawn_living_crow(parent: Node2D, pos: Vector2) -> void:
	var area := Area2D.new()
	area.position = pos
	area.collision_layer = 0
	area.collision_mask = 2
	var spr := Sprite2D.new()
	spr.texture = load("res://assets/sprites/props/spectral_crow.png") as Texture2D
	spr.scale = Vector2(0.42, 0.42)
	area.add_child(spr)
	var col := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 86.0
	col.shape = c
	area.add_child(col)
	var fled := {"flag": false}
	area.body_entered.connect(func(body: Node2D):
		if fled["flag"] or not (body is BaseHero):
			return
		fled["flag"] = true
		var dir_x := 1.0 if randf() < 0.5 else -1.0
		spr.flip_h = dir_x < 0.0
		var tw := area.create_tween().set_parallel(true)
		tw.tween_property(area, "position", area.position + Vector2(dir_x * 160.0, -190.0), 1.15).set_ease(Tween.EASE_IN)
		tw.tween_property(spr, "modulate:a", 0.0, 1.15)
		tw.chain().tween_callback(area.queue_free)
	)
	parent.add_child(area)

func _spawn_wandering_merchant(pos: Vector2) -> void:
	var tex_path := "res://assets/sprites/props/npc_merchant.png"
	if not ResourceLoader.exists(tex_path):
		tex_path = "res://assets/sprites/props/knight_statue.png"
	if not ResourceLoader.exists(tex_path):
		return
	var area := Area2D.new()
	area.position = pos
	area.collision_layer = 32
	area.collision_mask = 2
	var glow := Sprite2D.new()
	glow.texture = LIGHT_TEX
	glow.scale = Vector2(0.55, 0.55)
	glow.modulate = Color(1.0, 0.82, 0.28, 0.45)
	area.add_child(glow)
	var spr := Sprite2D.new()
	spr.texture = load(tex_path) as Texture2D
	spr.scale = Vector2(0.75, 0.75)
	area.add_child(spr)
	var lbl := Label.new()
	lbl.text = "Herrero (-40)" if TranslationServer.get_locale().begins_with("es") else "Smith (-40)"
	lbl.position = Vector2(-34.0, -44.0)
	lbl.add_theme_font_size_override("font_size", 9)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
	area.add_child(lbl)
	var col := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 28.0
	col.shape = c
	area.add_child(col)
	var bought := {"flag": false}
	area.body_entered.connect(func(body: Node2D):
		if bought["flag"] or not (body is BaseHero):
			return
		if GameManager.souls < 40:
			var is_es := TranslationServer.get_locale().begins_with("es")
			GameManager.loot_notification.emit("Herrero: necesitas 40 Almas para templar tu arma." if is_es else "Smith: need 40 Souls to temper your weapon.")
			return
		bought["flag"] = true
		GameManager.souls -= 40
		GameManager.souls_changed.emit(GameManager.souls)
		GameManager._save_data()
		var cur_w := GameManager.equipped_weapon
		var new_atk := (cur_w.bonus_attack if cur_w != null else 0.0) + 5.0
		var new_crit := (cur_w.bonus_crit if cur_w != null else 0.0) + 0.03
		GameManager.equip_weapon(WeaponData.create_weapon("tempered", cur_w.name_key if cur_w != null else "WPN_ASHEN_FANG", new_atk, new_crit))
		(body as BaseHero).health_component.heal((body as BaseHero).health_component.max_hp * 0.35)
		AudioManager.play_sfx_path("res://assets/audio/sfx/impact_heavy.ogg", 0.08, 0.0)
		lbl.visible = false
		var is_es := TranslationServer.get_locale().begins_with("es")
		GameManager.loot_notification.emit("¡Arma templada (+5 ATK, +3% CRIT) y +35% HP!" if is_es else "Weapon tempered (+5 ATK, +3% CRIT) & +35% HP!")
	)
	add_child(area)

func _spawn_side_path_segment(from_pos: Vector2, to_pos: Vector2) -> void:
	var branch := Line2D.new()
	branch.z_index = -9
	branch.points = PackedVector2Array([from_pos, to_pos])
	branch.width = 76.0
	branch.texture = PATH_TEX
	branch.texture_mode = Line2D.LINE_TEXTURE_TILE
	branch.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	branch.begin_cap_mode = Line2D.LINE_CAP_ROUND
	branch.end_cap_mode = Line2D.LINE_CAP_ROUND
	branch.default_color = Color(0.84, 0.80, 0.76, 0.92)
	add_child(branch)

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
		if i == 0 and rng.randf() < 0.55:
			var affixes := ["swift", "fiery", "vampiric", "armored"]
			enemy.apply_elite_affix(affixes[rng.randi() % affixes.size()])
		if not elite_tex.is_empty():
			var spr := enemy.get_node_or_null("Polygon2D") as Sprite2D
			var elite_sheet := elite_tex.replace(".png", "_sheet.png")
			if spr != null and ResourceLoader.exists(elite_sheet):
				spr.region_enabled = false
				spr.texture = load(elite_sheet) as Texture2D
				spr.hframes = 4
				spr.vframes = 2
				spr.frame = 0
				spr.scale = Vector2(0.66, 0.66)
				enemy._base_sprite_scale = spr.scale
				enemy._has_anim_sheet = true
			elif spr != null and ResourceLoader.exists(elite_tex):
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

var _side_quest_type: String = ""
var _side_quest_target: int = 8
var _side_quest_start_kills: int = 0
var _side_quest_done: bool = false
var _side_quest_chests_opened: int = 0

func _setup_side_quest(map_idx: int) -> void:
	_side_quest_done = false
	_side_quest_start_kills = GameManager.run_kills
	_side_quest_chests_opened = 0
	var mode := map_idx % 3
	if mode == 0:
		_side_quest_type = "kills"
		_side_quest_target = 8
	elif mode == 1:
		_side_quest_type = "combo"
		_side_quest_target = 10
	else:
		_side_quest_type = "chest"
		_side_quest_target = 1

func _check_side_quest() -> void:
	if _side_quest_done or hero == null:
		return
	var done := false
	if _side_quest_type == "kills" and (GameManager.run_kills - _side_quest_start_kills) >= _side_quest_target:
		done = true
	elif _side_quest_type == "combo" and GameManager.run_max_combo >= _side_quest_target:
		done = true
	elif _side_quest_type == "chest" and _side_quest_chests_opened >= _side_quest_target:
		done = true
	if done:
		_side_quest_done = true
		GameManager.add_souls(80)
		AudioManager.play_sfx_path("res://assets/audio/sfx/coins_reward.ogg", 0.06, 1.2)
		if hero.has_method("spawn_floating_text"):
			var is_es := TranslationServer.get_locale().begins_with("es")
			hero.spawn_floating_text("MISIÓN SECUNDARIA +80 ALMAS" if is_es else "SIDE QUEST +80 SOULS", Color(1.0, 0.88, 0.25))
		var drop := LOOT_DROP_SCENE.instantiate() as LootDrop
		drop.global_position = hero.global_position + Vector2(28.0, 0.0)
		drop.setup(EquipmentData.roll_random_drop(true, 1.8))
		call_deferred("add_child", drop)

func _spawn_healing_shrine(parent: Node2D, pos: Vector2) -> void:
	var area := Area2D.new()
	area.position = pos
	area.collision_layer = 32
	area.collision_mask = 2

	var spr := Sprite2D.new()
	spr.texture = load("res://assets/sprites/props/altar_healing.png") as Texture2D
	spr.scale = Vector2(0.88, 0.88)
	area.add_child(spr)

	var glow := PointLight2D.new()
	var grad := Gradient.new()
	grad.set_color(0, Color(0.32, 0.85, 1.0, 0.85))
	grad.set_color(1, Color(0.32, 0.85, 1.0, 0.0))
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill = GradientTexture2D.FILL_RADIAL
	gtex.fill_from = Vector2(0.5, 0.5)
	gtex.fill_to = Vector2(1.0, 0.5)
	gtex.width = 64
	gtex.height = 64
	glow.texture = gtex
	glow.energy = 1.25
	glow.texture_scale = 1.8
	area.add_child(glow)

	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 28.0
	shape.shape = c
	area.add_child(shape)

	var state := {"used": false}
	area.body_entered.connect(func(body: Node2D):
		if not state["used"] and body.is_in_group("player"):
			state["used"] = true
			if "health_component" in body and body.health_component != null:
				var heal_amt: float = float(body.health_component.max_hp) * 0.35
				body.health_component.heal(heal_amt)
			if body.has_method("refill_flasks"):
				body.refill_flasks()
			glow.energy = 0.25
			spr.modulate = Color(0.68, 0.72, 0.78)
			AudioManager.play_sfx_path("res://assets/audio/sfx/loot_pickup.wav", 0.05, 1.35)
			if body.has_method("spawn_floating_text"):
				body.spawn_floating_text("+35% HP", Color(0.45, 0.95, 1.0))
	)
	parent.add_child(area)

func _spawn_treasure_chest(parent: Node2D, pos: Vector2, chest_kind: String = "normal") -> void:
	var area := Area2D.new()
	area.position = pos
	area.collision_layer = 32
	area.collision_mask = 2

	var tex_path := "res://assets/sprites/props/chest_closed.png"
	var base_scale := 0.65
	if chest_kind == "legendary" and ResourceLoader.exists("res://assets/sprites/props/chest_legendary.png"):
		tex_path = "res://assets/sprites/props/chest_legendary.png"
		base_scale = 0.72
	elif chest_kind == "cursed" and ResourceLoader.exists("res://assets/sprites/props/chest_cursed.png"):
		tex_path = "res://assets/sprites/props/chest_cursed.png"
		base_scale = 0.72

	var spr := Sprite2D.new()
	spr.texture = load(tex_path) as Texture2D
	spr.scale = Vector2(base_scale, base_scale)
	area.add_child(spr)

	# Subtle aura glow for special chests
	if chest_kind == "legendary" or chest_kind == "cursed":
		var glow := PointLight2D.new()
		var grad := Gradient.new()
		var gcol := Color(1.0, 0.85, 0.25, 0.85) if chest_kind == "legendary" else Color(0.75, 0.25, 1.0, 0.85)
		grad.set_color(0, gcol)
		grad.set_color(1, Color(gcol.r, gcol.g, gcol.b, 0.0))
		var gtex := GradientTexture2D.new()
		gtex.gradient = grad
		gtex.fill = GradientTexture2D.FILL_RADIAL
		gtex.fill_from = Vector2(0.5, 0.5)
		gtex.fill_to = Vector2(1.0, 0.5)
		gtex.width = 64
		gtex.height = 64
		glow.texture = gtex
		glow.energy = 1.15
		glow.texture_scale = 1.6
		area.add_child(glow)
		var gtw := area.create_tween().set_loops()
		gtw.tween_property(glow, "energy", 1.7, 0.9)
		gtw.tween_property(glow, "energy", 0.85, 0.9)

	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 22.0
	shape.shape = c
	area.add_child(shape)

	var state := {"opened": false}
	area.body_entered.connect(func(body: Node2D):
		if not state["opened"] and body.is_in_group("player"):
			state["opened"] = true
			_side_quest_chests_opened += 1
			_check_side_quest()
			if chest_kind == "normal":
				spr.texture = load("res://assets/sprites/props/chest_open.png") as Texture2D
				AudioManager.play_sfx_path("res://assets/audio/sfx/chest_open.ogg", 0.08, 1.0)
				GameManager.add_souls(20)
				var drop := LOOT_DROP_SCENE.instantiate() as LootDrop
				drop.global_position = area.global_position + Vector2(0.0, 18.0)
				drop.setup(EquipmentData.roll_random_drop(true, 1.25))
				call_deferred("add_child", drop)
			elif chest_kind == "legendary":
				spr.texture = load("res://assets/sprites/props/chest_open.png") as Texture2D
				spr.modulate = Color(1.35, 1.15, 0.55)
				AudioManager.play_sfx_path("res://assets/audio/sfx/chest_open.ogg", 0.05, 2.0)
				AudioManager.play_sfx_path("res://assets/audio/sfx/coins_reward.ogg", 0.05, 1.5)
				GameManager.add_souls(55)
				if body.has_method("spawn_floating_text"):
					body.spawn_floating_text("+55 ALMAS", Color(1.0, 0.9, 0.35))
				var drop := LOOT_DROP_SCENE.instantiate() as LootDrop
				drop.global_position = area.global_position + Vector2(0.0, 18.0)
				drop.setup(EquipmentData.roll_random_drop(true, 2.4))
				call_deferred("add_child", drop)
			else:
				spr.texture = load("res://assets/sprites/props/chest_open.png") as Texture2D
				spr.modulate = Color(0.85, 0.45, 1.25)
				AudioManager.play_sfx_path("res://assets/audio/sfx/chest_cursed.ogg", 0.05, 1.2)
				GameManager.add_souls(65)
				if "current_hp" in body and "max_hp" in body:
					var curse_dmg := maxi(1, int(float(body.max_hp) * 0.12))
					body.current_hp = maxi(1, body.current_hp - curse_dmg)
				if body.has_method("spawn_floating_text"):
					body.spawn_floating_text("COFRE MALDITO! +65", Color(0.85, 0.45, 1.0))
				var drop := LOOT_DROP_SCENE.instantiate() as LootDrop
				drop.global_position = area.global_position + Vector2(0.0, 18.0)
				drop.setup(EquipmentData.roll_random_drop(true, 2.8))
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

	# Organic breathing flicker for torches, braziers, campfires, and soul lanterns
	var dur := randf_range(0.55, 0.95)
	var tw := holder.create_tween().set_loops()
	tw.tween_property(light, "energy", glow_energy * 1.24, dur).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(light, "energy", glow_energy * 0.82, dur * 0.9).set_ease(Tween.EASE_IN_OUT)
