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

func _save_data() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value("meta", "souls", souls)
	for k in perm_upgrades.keys():
		cfg.set_value("upgrades", k, perm_upgrades[k])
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

	if equipped:
		equipment_changed.emit()
		loot_notification.emit(tr("LOOT_EQUIPPED") % [tr(item.get_rarity_key()), tr(item.name_key)])
	else:
		var salvage_souls := 10 + int(item.rarity) * 12
		add_souls(salvage_souls)
		loot_notification.emit(tr("LOOT_SALVAGED") % [tr(item.name_key), salvage_souls])

func add_boon(boon: BoonData) -> void:
	active_boons.append(boon)
	equipment_changed.emit()

func reset_run_state(clear_save: bool = true) -> void:
	equipped_weapon = null
	equipped_armor = null
	equipped_accessory = null
	active_boons.clear()
	use_pending_spawn = false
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
