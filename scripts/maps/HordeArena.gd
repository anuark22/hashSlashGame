class_name HordeArena
extends Node2D

## Endless Horde Survival Arena: escalating waves with Elites, Boons & Rare loot every 3 waves.

const ENEMY_MELEE := preload("res://scenes/enemies/BaseEnemy.tscn")
const ENEMY_RANGED := preload("res://scenes/enemies/RangedEnemy.tscn")
const LOOT_DROP := preload("res://scenes/interactables/LootDrop.tscn")

@onready var hero: BaseHero = $BaseHero
@onready var hud: HUD = $HUD

var _wave: int = 0
var _alive: int = 0
var _spawning: bool = false

func _ready() -> void:
	GameManager.game_mode = "horde"
	GameManager.reset_run_stats()
	hud.bind_hero(hero)
	var is_es := TranslationServer.get_locale().begins_with("es")
	hud.show_raw_banner("ARENA DE HORDAS" if is_es else "HORDE ARENA", 2.8)
	if ResourceLoader.exists("res://assets/audio/music/boss_battle_a.ogg"):
		AudioManager.play_music(load("res://assets/audio/music/boss_battle_a.ogg"), 1.0)
	elif ResourceLoader.exists("res://assets/audio/music/boss_tension.ogg"):
		AudioManager.play_music(load("res://assets/audio/music/boss_tension.ogg"), 1.0)
	if ResourceLoader.exists("res://assets/audio/ambience/dungeon_catacombs.ogg"):
		AudioManager.play_ambience(load("res://assets/audio/ambience/dungeon_catacombs.ogg"))
	if hero != null:
		var cam := hero.get_node_or_null("Camera2D") as Camera2D
		if cam != null:
			cam.limit_left = -420
			cam.limit_right = 420
			cam.limit_top = -280
			cam.limit_bottom = 280
	get_tree().create_timer(1.8).timeout.connect(_start_next_wave)

func _start_next_wave() -> void:
	if not is_inside_tree() or _spawning:
		return
	_spawning = true
	_wave += 1
	if _wave > GameManager.best_horde_wave:
		GameManager.best_horde_wave = _wave
		GameManager._save_data()
	var is_es := TranslationServer.get_locale().begins_with("es")
	hud.show_raw_banner(("OLEADA %d" if is_es else "WAVE %d") % _wave, 2.2)

	var count := 4 + _wave * 2
	_alive = count
	var variants := [
		"res://scripts/enemies/DasherEnemy.gd",
		"res://scripts/enemies/BomberEnemy.gd",
		"res://scripts/enemies/BruteEnemy.gd",
		"res://scripts/enemies/CasterEnemy.gd"
	]
	var affixes := ["swift", "fiery", "vampiric", "armored"]
	for i in range(count):
		var use_ranged := (i % 4 == 3)
		var e := (ENEMY_RANGED if use_ranged else ENEMY_MELEE).instantiate() as BaseEnemy
		if not use_ranged and _wave >= 2 and i % 3 == 0:
			var scr := load(variants[randi() % variants.size()]) as Script
			if scr != null:
				e.set_script(scr)
		var angle := float(i) * TAU / float(count) + randf_range(-0.2, 0.2)
		var dist := randf_range(210.0, 290.0)
		e.global_position = Vector2(cos(angle) * dist, sin(angle) * dist * 0.68)
		e.base_max_hp *= (1.0 + float(_wave - 1) * 0.16)
		e.base_damage *= (1.0 + float(_wave - 1) * 0.10)
		add_child(e)
		if i == 0 and _wave >= 2:
			e.apply_elite_affix(affixes[randi() % affixes.size()])
		e.tree_exited.connect(_on_enemy_removed)
	_spawning = false

func _on_enemy_removed() -> void:
	if not is_inside_tree():
		return
	_alive = maxi(0, _alive - 1)
	if _alive == 0 and not _spawning:
		if _wave % 3 == 0:
			if hero != null:
				hero.health_component.heal(hero.health_component.max_hp * 0.30)
			var drop := LOOT_DROP.instantiate() as LootDrop
			drop.global_position = Vector2(0.0, -24.0)
			drop.setup(EquipmentData.roll_random_drop(true, 1.2))
			call_deferred("add_child", drop)
			hud.show_boon_choices()
		get_tree().create_timer(1.6).timeout.connect(_start_next_wave)
