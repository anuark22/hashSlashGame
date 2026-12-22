extends Node

## Global game state manager (Autoload).
## Holds selected hero, difficulty, run currency, and touch input state.

signal hero_changed(hero_stats: HeroStats)
signal difficulty_changed(config: DifficultyConfig)
signal souls_changed(new_amount: int)
signal weapon_equipped(weapon: WeaponData)
signal equipment_changed()
signal loot_notification(message: String)
signal upgrades_changed()
signal achievement_unlocked(ach_id: String, title: String, reward_souls: int)

const SAVE_PATH := "user://save.cfg"
const RUN_SAVE_PATH := "user://run_save.cfg"
const MAX_UPGRADE_RANK := 5

var selected_hero: HeroStats
var difficulty: DifficultyConfig
var equipped_weapon: WeaponData = null
var equipped_armor: EquipmentData = null
var equipped_accessory: EquipmentData = null
var active_boons: Array[BoonData] = []
var pending_spawn_pos: Vector2 = Vector2.ZERO
var use_pending_spawn: bool = false
var souls: int = 0
var perm_upgrades: Dictionary = {
	"vitality": 0,
	"might": 0,
	"swiftness": 0,
	"fortune": 0
}
var unlocked_achievements: Dictionary = {}
var defeated_bosses: Dictionary = {}
var hero_mastery: Dictionary = {}
var game_mode: String = "campaign" # "campaign", "boss_rush", "horde"
var best_horde_wave: int = 0
var best_boss_rush_sec: int = 0

const MAX_MASTERY_RANK := 3

func get_hero_mastery(hero_id: String) -> Dictionary:
	if hero_id.is_empty():
		hero_id = "kaelen"
	if not hero_mastery.has(hero_id):
		hero_mastery[hero_id] = {"points": 1, "offense": 0, "survival": 0, "tech": 0}
	return hero_mastery[hero_id]

func get_mastery_points(hero_id: String) -> int:
	return int(get_hero_mastery(hero_id).get("points", 0))

func award_mastery_point(hero_id: String, amount: int = 1) -> void:
	if hero_id.is_empty():
		return
	var m := get_hero_mastery(hero_id)
	m["points"] = int(m.get("points", 0)) + amount
	hero_mastery[hero_id] = m
	_save_data()
	upgrades_changed.emit()

func try_spend_mastery(hero_id: String, branch: String) -> bool:
	if not branch in ["offense", "survival", "tech"]:
		return false
	var m := get_hero_mastery(hero_id)
	var pts := int(m.get("points", 0))
	var rank := int(m.get(branch, 0))
	if pts <= 0 or rank >= MAX_MASTERY_RANK:
		return false
	m["points"] = pts - 1
	m[branch] = rank + 1
	hero_mastery[hero_id] = m
	upgrades_changed.emit()
	_save_data()
	return true

func mark_boss_defeated(slug: String) -> void:
	if slug.is_empty():
		return
	defeated_bosses[slug] = true
	var hid := selected_hero.hero_id if selected_hero else "kaelen"
	award_mastery_point(hid, 1)
	_save_data()
var run_kills: int = 0
var run_bosses: int = 0
var run_max_combo: int = 0
var run_perfect_dodges: int = 0
var run_secrets: int = 0
var run_start_msec: int = 0

const ACHIEVEMENT_DEFS := {
	"first_blood": {"es": "Primera Sangre", "en": "First Blood", "reward": 20},
	"boss_slayer": {"es": "Cazador de Jefes", "en": "Boss Slayer", "reward": 60},
	"combo_b": {"es": "Racha de Acero (x10)", "en": "Steel Streak (x10)", "reward": 25},
	"combo_s": {"es": "Maestro del Combo (x25)", "en": "Combo Master (x25)", "reward": 75},
	"dodge_master": {"es": "Sombra Intocable (3 Esquivas)", "en": "Untouchable (3 Dodges)", "reward": 40},
	"secret_finder": {"es": "Buscador de Secretos", "en": "Secret Finder", "reward": 50},
	"legendary_find": {"es": "Reliquia Legendaria", "en": "Legendary Relic", "reward": 80},
	"champion": {"es": "Vencedor de Vaeloria", "en": "Champion of Vaeloria", "reward": 150}
}

func unlock_achievement(ach_id: String) -> void:
	if bool(unlocked_achievements.get(ach_id, false)) or not ACHIEVEMENT_DEFS.has(ach_id):
		return
	unlocked_achievements[ach_id] = true
	var info: Dictionary = ACHIEVEMENT_DEFS[ach_id]
	var reward: int = int(info.get("reward", 20))
	var title: String = String(info["es" if TranslationServer.get_locale().begins_with("es") else "en"])
	souls += reward
	souls_changed.emit(souls)
	_save_data()
	achievement_unlocked.emit(ach_id, title, reward)

func reset_run_stats() -> void:
	run_kills = 0
	run_bosses = 0
	run_max_combo = 0
	run_perfect_dodges = 0
	run_secrets = 0
	run_start_msec = Time.get_ticks_msec()

func get_run_elapsed_sec() -> int:
	if run_start_msec <= 0:
		return 0
	return maxi(0, (Time.get_ticks_msec() - run_start_msec) / 1000)

func format_run_summary() -> String:
	var secs := get_run_elapsed_sec()
	var is_es := TranslationServer.get_locale().begins_with("es")
	if is_es:
		return "Bajas: %d  |  Combo máx: %d  |  Esquivas: %d  |  Secretos: %d  |  %dm %02ds" % [run_kills, run_max_combo, run_perfect_dodges, run_secrets, secs / 60, secs % 60]
	return "Kills: %d  |  Max Combo: %d  |  Dodges: %d  |  Secrets: %d  |  %dm %02ds" % [run_kills, run_max_combo, run_perfect_dodges, run_secrets, secs / 60, secs % 60]

## Virtual touch input vector updated by TouchControls on mobile
var touch_move_vector: Vector2 = Vector2.ZERO
var is_mobile_ui_visible: bool = true
var _hitstop_token: int = 0

func trigger_hitstop(scale_val: float = 0.08, duration: float = 0.045) -> void:
	_hitstop_token += 1
	var my_token := _hitstop_token
	Engine.time_scale = clampf(scale_val, 0.05, 1.0)
	get_tree().create_timer(duration, true, false, true).timeout.connect(func():
		if _hitstop_token == my_token:
			Engine.time_scale = 1.0
	)

func _ready() -> void:
	difficulty = DifficultyConfig.create_preset(DifficultyConfig.Level.WARRIOR)
	selected_hero = _create_default_kaelen()
	_load_save_data()
	# Show touch controls on mobile OS or when testing touch
	is_mobile_ui_visible = OS.has_feature("mobile") or DisplayServer.is_touchscreen_available() or true

func set_difficulty(level: DifficultyConfig.Level) -> void:
	difficulty = DifficultyConfig.create_preset(level)
	difficulty_changed.emit(difficulty)

func set_hero(stats: HeroStats) -> void:
	selected_hero = stats
	hero_changed.emit(selected_hero)

func add_souls(amount: int) -> void:
	souls += int(round(amount * difficulty.reward_mult))
	souls_changed.emit(souls)
	_save_data()

func get_upgrade_cost(key: String) -> int:
	var rank := int(perm_upgrades.get(key, 0))
	return 25 + rank * 25

func try_buy_upgrade(key: String) -> bool:
	var rank := int(perm_upgrades.get(key, 0))
	if rank >= MAX_UPGRADE_RANK:
		return false
	var cost := get_upgrade_cost(key)
	if souls < cost:
		return false
	souls -= cost
	perm_upgrades[key] = rank + 1
	souls_changed.emit(souls)
	upgrades_changed.emit()
	_save_data()
	return true

func _load_save_data() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		souls = int(cfg.get_value("meta", "souls", 0))
		for k in perm_upgrades.keys():
			perm_upgrades[k] = int(cfg.get_value("upgrades", k, 0))
		if cfg.has_section("achievements"):
			for aid in cfg.get_section_keys("achievements"):
				unlocked_achievements[aid] = bool(cfg.get_value("achievements", aid, false))
		if cfg.has_section("codex"):
			for slug in cfg.get_section_keys("codex"):
				defeated_bosses[slug] = bool(cfg.get_value("codex", slug, false))
		if cfg.has_section("mastery"):
			for hid in cfg.get_section_keys("mastery"):
				var val = cfg.get_value("mastery", hid, {})
				if val is Dictionary:
					hero_mastery[hid] = val
		best_horde_wave = int(cfg.get_value("records", "horde_wave", 0))
		best_boss_rush_sec = int(cfg.get_value("records", "boss_rush_sec", 0))

func _save_data() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value("meta", "souls", souls)
	for k in perm_upgrades.keys():
		cfg.set_value("upgrades", k, perm_upgrades[k])
	for aid in unlocked_achievements.keys():
		cfg.set_value("achievements", aid, bool(unlocked_achievements[aid]))
	for slug in defeated_bosses.keys():
		cfg.set_value("codex", slug, bool(defeated_bosses[slug]))
	for hid in hero_mastery.keys():
		cfg.set_value("mastery", hid, hero_mastery[hid])
	cfg.set_value("records", "horde_wave", best_horde_wave)
	cfg.set_value("records", "boss_rush_sec", best_boss_rush_sec)
	cfg.save(SAVE_PATH)

func equip_weapon(weapon: WeaponData) -> void:
	equipped_weapon = weapon
	weapon_equipped.emit(weapon)
	equipment_changed.emit()

func try_equip_loot(item: EquipmentData) -> void:
	var equipped := false
	match item.slot:
		EquipmentData.Slot.ARMOR:
			if equipped_armor == null or item.get_power_score() > equipped_armor.get_power_score():
				equipped_armor = item
				equipped = true
		EquipmentData.Slot.ACCESSORY:
			if equipped_accessory == null or item.get_power_score() > equipped_accessory.get_power_score():
				equipped_accessory = item
				equipped = true
		EquipmentData.Slot.WEAPON:
			var cur_atk := equipped_weapon.bonus_attack if equipped_weapon else 0.0
			if item.bonus_atk > cur_atk:
				equipped_weapon = WeaponData.create_weapon("drop_blade", item.name_key, item.bonus_atk, item.bonus_crit)
				weapon_equipped.emit(equipped_weapon)
				equipped = true

	var item_name := item.get_display_name()
	if equipped:
		equipment_changed.emit()
		loot_notification.emit(tr("LOOT_EQUIPPED") % [tr(item.get_rarity_key()), item_name])
	else:
		var salvage_souls := 10 + int(item.rarity) * 12
		add_souls(salvage_souls)
		loot_notification.emit(tr("LOOT_SALVAGED") % [item_name, salvage_souls])
	if item.rarity == EquipmentData.Rarity.LEGENDARY:
		unlock_achievement("legendary_find")

func add_boon(boon: BoonData) -> void:
	active_boons.append(boon)
	equipment_changed.emit()

func reset_run_state(clear_save: bool = true) -> void:
	equipped_weapon = null
	equipped_armor = null
	equipped_accessory = null
	active_boons.clear()
	use_pending_spawn = false
	reset_run_stats()
	if clear_save:
		clear_run_save()

func has_saved_run() -> bool:
	var cfg := ConfigFile.new()
	return cfg.load(RUN_SAVE_PATH) == OK and bool(cfg.get_value("run", "active", false))

func clear_run_save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("run", "active", false)
	cfg.save(RUN_SAVE_PATH)

func save_checkpoint(map_scene: String, pos: Vector2) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("run", "active", true)
	cfg.set_value("run", "map_scene", map_scene)
	cfg.set_value("run", "pos", pos)
	cfg.set_value("run", "hero_id", selected_hero.hero_id if selected_hero else "kaelen")
	cfg.set_value("run", "difficulty", int(difficulty.level) if difficulty else 1)
	if equipped_weapon:
		cfg.set_value("weapon", "key", equipped_weapon.name_key)
		cfg.set_value("weapon", "atk", equipped_weapon.bonus_attack)
		cfg.set_value("weapon", "crit", equipped_weapon.bonus_crit)
	_save_equip_slot(cfg, "armor", equipped_armor)
	_save_equip_slot(cfg, "accessory", equipped_accessory)
	var boon_ids: Array[String] = []
	for b in active_boons:
		boon_ids.append(b.boon_id)
	cfg.set_value("run", "boons", boon_ids)
	cfg.save(RUN_SAVE_PATH)

func continue_saved_run() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(RUN_SAVE_PATH) != OK or not bool(cfg.get_value("run", "active", false)):
		return false
	reset_run_state(false)
	var hid := str(cfg.get_value("run", "hero_id", "kaelen"))
	var h_res := load("res://assets/resources/heroes/%s.tres" % hid) as HeroStats
	if h_res:
		selected_hero = h_res
	set_difficulty(int(cfg.get_value("run", "difficulty", 1)) as DifficultyConfig.Level)
	if cfg.has_section("weapon"):
		equipped_weapon = WeaponData.create_weapon("saved", str(cfg.get_value("weapon", "key", "WPN_ASHEN_FANG")), float(cfg.get_value("weapon", "atk", 0.0)), float(cfg.get_value("weapon", "crit", 0.0)))
	equipped_armor = _load_equip_slot(cfg, "armor", EquipmentData.Slot.ARMOR)
	equipped_accessory = _load_equip_slot(cfg, "accessory", EquipmentData.Slot.ACCESSORY)
	var saved_boons: Array = cfg.get_value("run", "boons", [])
	for b in BoonData.get_all_boons():
		if b.boon_id in saved_boons:
			active_boons.append(b)
	pending_spawn_pos = cfg.get_value("run", "pos", Vector2(-180, 0))
	use_pending_spawn = true
	var scene_path := str(cfg.get_value("run", "map_scene", "res://scenes/maps/Map1_Oakhaven.tscn"))
	get_tree().change_scene_to_file(scene_path)
	return true

func _save_equip_slot(cfg: ConfigFile, sec: String, eq: EquipmentData) -> void:
	if eq == null:
		return
	cfg.set_value(sec, "rarity", int(eq.rarity))
	cfg.set_value(sec, "key", eq.name_key)
	cfg.set_value(sec, "hp", eq.bonus_hp)
	cfg.set_value(sec, "atk", eq.bonus_atk)
	cfg.set_value(sec, "def", eq.bonus_def)
	cfg.set_value(sec, "spd", eq.bonus_spd)
	cfg.set_value(sec, "crit", eq.bonus_crit)

func _load_equip_slot(cfg: ConfigFile, sec: String, slot_type: EquipmentData.Slot) -> EquipmentData:
	if not cfg.has_section(sec):
		return null
	var eq := EquipmentData.new()
	eq.slot = slot_type
	eq.rarity = int(cfg.get_value(sec, "rarity", 0)) as EquipmentData.Rarity
	eq.name_key = str(cfg.get_value(sec, "key", "EQ_ARMOR_PLATE"))
	eq.bonus_hp = float(cfg.get_value(sec, "hp", 0.0))
	eq.bonus_atk = float(cfg.get_value(sec, "atk", 0.0))
	eq.bonus_def = float(cfg.get_value(sec, "def", 0.0))
	eq.bonus_spd = float(cfg.get_value(sec, "spd", 0.0))
	eq.bonus_crit = float(cfg.get_value(sec, "crit", 0.0))
	return eq

func _create_default_kaelen() -> HeroStats:
	var stats := HeroStats.new()
	stats.hero_id = "kaelen"
	stats.display_name = "Kaelen"
	stats.title = "HERO_KAELEN_TITLE"
	stats.role = "Vanguardia"
	stats.max_hp = 160.0
	stats.attack = 20.0
	stats.defense = 18.0
	stats.move_speed = 150.0
	stats.crit_chance = 0.10
	stats.ultimate_charge_required = 100.0
	stats.accent_color = Color(0.90, 0.22, 0.27)
	return stats
