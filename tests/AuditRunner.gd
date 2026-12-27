extends Node

## Automated Test & Audit Suite for Ashes of Vaeloria.
## Run headless:
## Godot --headless --path "." --scene "res://tests/AuditRunner.tscn"

var _passed: int = 0
var _failed: int = 0
var _lines: PackedStringArray = []

func _ready() -> void:
	_log("=== ASHES OF VAELORIA — AUDIT & TEST SUITE ===")
	_test_hero_presets()
	_test_localization()
	_test_difficulty_presets()
	_test_equipment_and_loot()
	_test_boons()
	_test_upgrades()
	_test_save_and_checkpoint()
	_test_state_machine_and_pool()
	_test_audio_assets()
	_test_scene_instantiation()
	_test_new_phase_systems()

	_log("=== RESULT: %d PASSED, %d FAILED ===" % [_passed, _failed])
	var f := FileAccess.open("res://tests/audit_report.txt", FileAccess.WRITE)
	if f:
		f.store_string("\n".join(_lines) + "\n")
	get_tree().quit(0 if _failed == 0 else 1)

func _log(msg: String) -> void:
	_lines.append(msg)
	print(msg)

func _assert(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		_log("[PASS] " + label)
	else:
		_failed += 1
		_log("[FAIL] " + label)
		printerr("[FAIL] ", label)

func _test_hero_presets() -> void:
	var hero_files := ["kaelen", "lyra", "seraphina", "thrain", "sylvan", "valeria", "eldrin"]
	for hid in hero_files:
		var path := "res://assets/resources/heroes/%s.tres" % hid
		var res := load(path) as HeroStats
		_assert(res != null and res.max_hp > 0 and res.attack > 0, "Hero preset valid: %s" % hid)
		if res:
			_assert(tr(res.title) != res.title and tr(res.backstory) != res.backstory, "Hero localized title & lore: %s" % hid)
		_assert(load("res://assets/sprites/portraits/%s.jpg" % hid) != null, "Hero portrait loads: %s" % hid)
		_assert(load("res://assets/sprites/heroes/hero_%s.png" % hid) != null, "Hero Nano Banana sprite loads: %s" % hid)
		_assert(load("res://assets/sprites/weapons/wpn_%s.png" % hid) != null, "Hero weapon sprite loads: %s" % hid)

func _test_localization() -> void:
	LocalizationManager.apply_language("en")
	var en_souls := tr("HUD_SOULS")
	var en_go := tr("UI_GAME_OVER")
	LocalizationManager.apply_language("es")
	var es_souls := tr("HUD_SOULS")
	var es_go := tr("UI_GAME_OVER")
	_assert(en_souls != es_souls and en_go != es_go, "Localization switches EN <-> ES cleanly")
	LocalizationManager.apply_language("auto")

func _test_difficulty_presets() -> void:
	var app := DifficultyConfig.create_preset(DifficultyConfig.Level.APPRENTICE)
	var war := DifficultyConfig.create_preset(DifficultyConfig.Level.WARRIOR)
	var vet := DifficultyConfig.create_preset(DifficultyConfig.Level.VETERAN)
	var aby := DifficultyConfig.create_preset(DifficultyConfig.Level.ABYSS)
	_assert(app.enemy_hp_mult < war.enemy_hp_mult and war.enemy_hp_mult < vet.enemy_hp_mult and vet.enemy_hp_mult < aby.enemy_hp_mult, "Difficulty HP scaling is monotonic")

func _test_equipment_and_loot() -> void:
	GameManager.reset_run_state()
	var seen_slots := {}
	for i in range(60):
		var drop := EquipmentData.roll_random_drop(false, 1.0)
		seen_slots[drop.slot] = true
		_assert(drop.get_power_score() > 0.0, "Loot drop #%d has positive power" % i) if i < 3 else null
	_assert(seen_slots.size() == 3, "Loot table produces Weapon, Armor, and Accessory")

	var boss_drop := EquipmentData.roll_random_drop(true, 1.0)
	_assert(int(boss_drop.rarity) >= int(EquipmentData.Rarity.RARE), "Boss drop is at least Rare")

	GameManager.try_equip_loot(boss_drop)
	_assert(GameManager.equipped_weapon != null or GameManager.equipped_armor != null or GameManager.equipped_accessory != null, "GameManager equips loot")
	GameManager.reset_run_state()

func _test_boons() -> void:
	var boons := BoonData.get_all_boons()
	_assert(boons.size() >= 6, "Boon pool has >= 6 blessings")
	GameManager.add_boon(boons[0])
	_assert(GameManager.active_boons.size() == 1, "GameManager registers active boon")
	GameManager.reset_run_state()

func _test_upgrades() -> void:
	var prev_souls := GameManager.souls
	var prev_rank := int(GameManager.perm_upgrades.get("might", 0))
	GameManager.souls = 100
	GameManager.perm_upgrades["might"] = 0
	var bought := GameManager.try_buy_upgrade("might")
	_assert(bought and int(GameManager.perm_upgrades["might"]) == 1 and GameManager.souls == 75, "Sanctuary permanent upgrade purchase & Soul deduction works")
	GameManager.souls = prev_souls
	GameManager.perm_upgrades["might"] = prev_rank
	GameManager._save_data()

func _test_save_and_checkpoint() -> void:
	GameManager.save_checkpoint("res://scenes/maps/Map3_Catacombs.tscn", Vector2(120, 40))
	_assert(GameManager.has_saved_run(), "Auto-save checkpoint persists run state")
	GameManager.clear_run_save()
	_assert(not GameManager.has_saved_run(), "Clear run save resets Continue flag")

func _test_state_machine_and_pool() -> void:
	var sm := StateMachine.new()
	var s1 := State.new(); s1.name = "Idle"
	var s2 := State.new(); s2.name = "Run"
	sm.add_child(s1); sm.add_child(s2)
	sm.initial_state = s1
	add_child(sm)
	sm.transition_to("Run")
	_assert(sm.current_state == s2, "StateMachine transitions cleanly")
	sm.queue_free()

	var pool := ObjectPool.new()
	pool.pooled_scene = load("res://scenes/combat/Projectile.tscn") as PackedScene
	pool.initial_size = 4
	add_child(pool)
	var item := pool.acquire()
	_assert(item != null and (item as CanvasItem).visible, "ObjectPool acquire/release works")
	pool.release(item)
	pool.queue_free()

func _test_audio_assets() -> void:
	var paths := [
		"res://assets/audio/ambience/forest_oakhaven.mp3",
		"res://assets/audio/ambience/dungeon_catacombs.ogg",
		"res://assets/audio/ambience/rain_bastion.ogg",
		"res://assets/audio/music/forest_flute.ogg",
		"res://assets/audio/music/boss_tension.ogg",
		"res://assets/audio/sfx/sword_slash.ogg",
		"res://assets/audio/sfx/impact_heavy.ogg",
		"res://assets/audio/sfx/explosion_blast.ogg",
		"res://assets/audio/sfx/dash_whoosh.ogg",
		"res://assets/audio/sfx/wall_break.ogg"
	]
	for p in paths:
		var stream := load(p) as AudioStream
		_assert(stream != null, "AudioStream loads: %s" % p.get_file())

func _test_scene_instantiation() -> void:
	var scenes := [
		"res://scenes/ui/TitleScreen.tscn",
		"res://scenes/ui/HeroSelect.tscn",
		"res://scenes/ui/IntroCinematic.tscn",
		"res://scenes/maps/Map1_Oakhaven.tscn",
		"res://scenes/maps/Map2_WhisperingMire.tscn",
		"res://scenes/maps/Map3_Catacombs.tscn",
		"res://scenes/maps/Map4_SunkenCrypts.tscn",
		"res://scenes/maps/Map5_EmeraldBlight.tscn",
		"res://scenes/maps/Map6_ClockworkAbbey.tscn",
		"res://scenes/maps/Map7_MagmaForges.tscn",
		"res://scenes/maps/Map8_Bastion.tscn",
		"res://scenes/maps/Map9_AshenRamparts.tscn",
		"res://scenes/maps/Map10_Citadel.tscn",
		"res://scenes/maps/HordeArena.tscn",
		"res://scenes/maps/BossRush.tscn",
		"res://scenes/player/BaseHero.tscn",
		"res://scenes/enemies/BaseEnemy.tscn",
		"res://scenes/enemies/RangedEnemy.tscn",
		"res://scenes/enemies/BossVorlag.tscn",
		"res://scenes/enemies/BossVaelen.tscn",
		"res://scenes/enemies/BossIgnis.tscn",
		"res://scenes/enemies/BossMalakor.tscn",
		"res://scenes/enemies/FantasyBoss.tscn",
		"res://scenes/ui/HUD.tscn",
		"res://scenes/ui/Minimap.tscn",
		"res://scenes/ui/TouchControls.tscn",
		"res://scenes/ui/SettingsMenu.tscn",
		"res://scenes/ui/BoonSelect.tscn",
		"res://scenes/ui/GameOver.tscn",
		"res://scenes/ui/UpgradeShop.tscn",
		"res://scenes/ui/VictoryScreen.tscn",
		"res://scenes/interactables/HiddenWall.tscn",
		"res://scenes/interactables/LoreScroll.tscn",
		"res://scenes/interactables/PortalGate.tscn",
		"res://scenes/interactables/LootDrop.tscn",
		"res://scenes/interactables/SpikeHazard.tscn",
		"res://scenes/interactables/TorchProp.tscn",
		"res://scenes/interactables/CheckpointShrine.tscn",
		"res://scenes/combat/Projectile.tscn"
	]
	for s in scenes:
		var packed := load(s) as PackedScene
		var inst := packed.instantiate() if packed else null
		_assert(inst != null and inst.get_script() != null, "Scene & script valid: %s" % s.get_file())
		if inst and (s.ends_with("BaseEnemy.tscn") or s.ends_with("RangedEnemy.tscn")):
			var spr := inst.get_node_or_null("Polygon2D") as Sprite2D
			_assert(spr != null and not spr.region_enabled, "Enemy sprite region disabled for sheet: %s" % s.get_file())
		if inst:
			inst.free()
	for es in [
		"res://scripts/enemies/DasherEnemy.gd",
		"res://scripts/enemies/BomberEnemy.gd",
		"res://scripts/enemies/BruteEnemy.gd",
		"res://scripts/enemies/CasterEnemy.gd"
	]:
		var scr := load(es) as Script
		_assert(scr != null and scr.can_instantiate(), "Enemy script valid: %s" % es.get_file())

func _test_new_phase_systems() -> void:
	# ComboSystem ranks & scaling
	var cs := ComboSystem.new()
	add_child(cs)
	cs.combo_count = 0
	_assert(cs.get_combo_rank() == "D", "Combo rank D at 0 hits")
	cs.combo_count = 10
	_assert(cs.get_combo_rank() == "B" and cs.get_crit_bonus() > 0.0, "Combo rank B grants crit bonus")
	cs.combo_count = 25
	_assert(cs.get_combo_rank() == "S" and cs.get_soul_mult() >= 1.5, "Combo rank S grants 1.5x soul mult")
	cs.queue_free()

	# Equipment fantasy display names
	var eq := EquipmentData.roll_random_drop(true, 1.0)
	_assert(not eq.get_display_name().is_empty(), "EquipmentData generates display name")

	# Achievement unlock once + Soul reward
	var prev_souls := GameManager.souls
	var had_ach := bool(GameManager.unlocked_achievements.get("first_blood", false))
	GameManager.unlocked_achievements["first_blood"] = false
	GameManager.unlock_achievement("first_blood")
	var after_first := GameManager.souls
	GameManager.unlock_achievement("first_blood")
	_assert(after_first == prev_souls + 20 and GameManager.souls == after_first, "Achievement unlocks once and rewards Souls")
	GameManager.souls = prev_souls
	GameManager.unlocked_achievements["first_blood"] = had_ach
	GameManager._save_data()

	# BossVaelen is flagged as boss
	var vp := load("res://scenes/enemies/BossVaelen.tscn") as PackedScene
	var vi := vp.instantiate() as BossVaelen
	add_child(vi)
	_assert(vi.is_boss_enemy, "BossVaelen has is_boss_enemy=true")
	vi.queue_free()

	# Run summary string works
	_assert(not GameManager.format_run_summary().is_empty(), "GameManager formats run summary")

	# Phase 1-5 checks: 10 animated Phase-2 boss sheets, CC0 audio, BossRush 10/10, Boons 2.0
	for slug in ["vorlag", "morwen", "vaelen", "korgath", "thornmaw", "chronoshusk", "gorgar", "ignis", "vespera", "malakor"]:
		var p2_sh := "res://assets/sprites/enemies/boss_%s_p2_sheet.png" % slug
		_assert(ResourceLoader.exists(p2_sh), "Boss P2 animated sheet exists: %s" % slug)
	for ap in [
		"res://assets/audio/music/boss_battle_a.ogg",
		"res://assets/audio/music/boss_epic_colossal.ogg",
		"res://assets/audio/ambience/dark_citadel_amb.ogg",
		"res://assets/audio/sfx/step_stone_1.ogg",
		"res://assets/audio/sfx/crit_hit.ogg",
		"res://assets/audio/sfx/forge_anvil.ogg"
	]:
		_assert(ResourceLoader.exists(ap), "CC0 audio exists: %s" % ap.get_file())
	_assert(BossRush.BOSS_SCENES.size() == 10, "BossRush has all 10 bosses")
	_assert(BoonData.get_all_boons().size() >= 12, "Boons 2.0 pool has >= 12 blessings")
