class_name EquipmentData
extends Resource

## Equipment item (Weapon, Armor, or Accessory) with percentage-based rarity tiers.

enum Slot {
	WEAPON,
	ARMOR,
	ACCESSORY
}

enum Rarity {
	COMMON,
	UNCOMMON,
	RARE,
	EPIC,
	LEGENDARY
}

@export var slot: Slot = Slot.ARMOR
@export var rarity: Rarity = Rarity.COMMON
@export var name_key: String = "EQ_IRON_PLATE"
@export var bonus_hp: float = 0.0
@export var bonus_atk: float = 0.0
@export var bonus_def: float = 0.0
@export var bonus_spd: float = 0.0
@export var bonus_crit: float = 0.0

func get_power_score() -> float:
	return bonus_atk * 2.5 + bonus_def * 2.0 + bonus_hp * 0.4 + bonus_spd * 0.3 + bonus_crit * 150.0

func get_rarity_color() -> Color:
	match rarity:
		Rarity.COMMON:
			return Color(0.85, 0.85, 0.85)
		Rarity.UNCOMMON:
			return Color(0.30, 0.88, 0.42)
		Rarity.RARE:
			return Color(0.28, 0.62, 0.98)
		Rarity.EPIC:
			return Color(0.74, 0.34, 0.96)
		Rarity.LEGENDARY:
			return Color(1.0, 0.78, 0.16)
	return Color.WHITE

func get_rarity_key() -> String:
	match rarity:
		Rarity.COMMON: return "RAR_COMMON"
		Rarity.UNCOMMON: return "RAR_UNCOMMON"
		Rarity.RARE: return "RAR_RARE"
		Rarity.EPIC: return "RAR_EPIC"
		Rarity.LEGENDARY: return "RAR_LEGENDARY"
	return "RAR_COMMON"

## Fair percentage-based drop generator:
## Common 45%, Uncommon 28%, Rare 16%, Epic 8%, Legendary 3% (boosted on bosses).
static func roll_random_drop(is_boss: bool = false, luck_mult: float = 1.0) -> EquipmentData:
	var roll := randf() * 100.0
	var rolled_rarity: Rarity
	if is_boss:
		if roll < 10.0 * luck_mult:
			rolled_rarity = Rarity.LEGENDARY
		elif roll < 40.0 * luck_mult:
			rolled_rarity = Rarity.EPIC
		else:
			rolled_rarity = Rarity.RARE
	else:
		if roll < 3.0 * luck_mult:
			rolled_rarity = Rarity.LEGENDARY
		elif roll < 11.0 * luck_mult:
			rolled_rarity = Rarity.EPIC
		elif roll < 27.0 * luck_mult:
			rolled_rarity = Rarity.RARE
		elif roll < 55.0 * luck_mult:
			rolled_rarity = Rarity.UNCOMMON
		else:
			rolled_rarity = Rarity.COMMON

	var mult := 1.0 + float(rolled_rarity) * 0.65
	var item := EquipmentData.new()
	item.rarity = rolled_rarity

	var slot_pick := randi() % 3
	if slot_pick == 0:
		item.slot = Slot.ARMOR
		item.name_key = "EQ_ARMOR_PLATE"
		item.bonus_hp = round(15.0 * mult)
		item.bonus_def = round(4.0 * mult)
	elif slot_pick == 1:
		item.slot = Slot.ACCESSORY
		item.name_key = "EQ_RING_FURY"
		item.bonus_crit = snappedf(0.03 * mult, 0.01)
		item.bonus_spd = round(8.0 * mult)
		item.bonus_atk = round(2.0 * mult)
	else:
		item.slot = Slot.WEAPON
		item.name_key = "EQ_BLADE_DROP"
		item.bonus_atk = round(4.0 * mult)
		item.bonus_crit = snappedf(0.02 * mult, 0.01)

	return item
