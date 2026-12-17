class_name BoonData
extends Resource

## Hades-style blessing/relic offered in a 3-card choice after major encounters.

@export var boon_id: String = "flame_brand"
@export var title_key: String = "BOON_FLAME_TITLE"
@export var desc_key: String = "BOON_FLAME_DESC"
@export var accent_color: Color = Color(1.0, 0.45, 0.15)
@export var add_atk_pct: float = 0.0
@export var add_hp: float = 0.0
@export var add_crit: float = 0.0
@export var add_spd_pct: float = 0.0
@export var add_ult_charge_mult: float = 0.0
@export var add_lifesteal: float = 0.0

static func get_all_boons() -> Array[BoonData]:
	return [
		_make("flame_brand", "BOON_FLAME_TITLE", "BOON_FLAME_DESC", Color(1.0, 0.42, 0.15), 0.20, 0.0, 0.0, 0.0, 0.0, 0.0),
		_make("titan_heart", "BOON_TITAN_TITLE", "BOON_TITAN_DESC", Color(0.25, 0.85, 0.45), 0.0, 45.0, 0.0, 0.0, 0.0, 0.0),
		_make("deadly_focus", "BOON_CRIT_TITLE", "BOON_CRIT_DESC", Color(0.95, 0.80, 0.18), 0.0, 0.0, 0.12, 0.0, 0.0, 0.0),
		_make("wind_stride", "BOON_WIND_TITLE", "BOON_WIND_DESC", Color(0.35, 0.85, 1.0), 0.0, 0.0, 0.0, 0.20, 0.0, 0.0),
		_make("chrono_surge", "BOON_CHRONO_TITLE", "BOON_CHRONO_DESC", Color(0.75, 0.40, 0.98), 0.0, 0.0, 0.0, 0.0, 0.35, 0.0),
		_make("crimson_thirst", "BOON_VAMP_TITLE", "BOON_VAMP_DESC", Color(0.88, 0.18, 0.30), 0.0, 0.0, 0.0, 0.0, 0.0, 0.08)
	]

static func _make(id: String, t_key: String, d_key: String, col: Color, atk_pct: float, hp: float, crit: float, spd_pct: float, ult_mult: float, vamp: float) -> BoonData:
	var b := BoonData.new()
	b.boon_id = id
	b.title_key = t_key
	b.desc_key = d_key
	b.accent_color = col
	b.add_atk_pct = atk_pct
	b.add_hp = hp
	b.add_crit = crit
	b.add_spd_pct = spd_pct
	b.add_ult_charge_mult = ult_mult
	b.add_lifesteal = vamp
	return b
