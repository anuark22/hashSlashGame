class_name WeaponData
extends Resource

## Weapon reward unlocked by completing a map's side quest.
## Persists across maps in the current run to aid in harder biomes.

@export var weapon_id: String = "ashen_fang"
@export var name_key: String = "WPN_ASHEN_FANG"
@export var bonus_attack: float = 6.0
@export_range(0.0, 1.0) var bonus_crit: float = 0.05

static func create_weapon(id: String, key: String, atk: float, crit: float) -> WeaponData:
	var w := WeaponData.new()
	w.weapon_id = id
	w.name_key = key
	w.bonus_attack = atk
	w.bonus_crit = crit
	return w
