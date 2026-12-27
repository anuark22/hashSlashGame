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
		_make("crimson_thirst", "BOON_VAMP_TITLE", "BOON_VAMP_DESC", Color(0.88, 0.18, 0.30), 0.0, 0.0, 0.0, 0.0, 0.0, 0.08),
		_make("ashen_edge", "Filo de Ceniza" if _is_es() else "Ashen Edge", "+15% ATK & +6% CRIT", Color(1.0, 0.56, 0.22), 0.15, 0.0, 0.06, 0.0, 0.0, 0.0),
		_make("iron_bulwark", "Baluarte de Hierro" if _is_es() else "Iron Bulwark", "+60 HP", Color(0.68, 0.78, 0.92), 0.0, 60.0, 0.0, 0.0, 0.0, 0.0),
		_make("storm_step", "Paso de Tormenta" if _is_es() else "Storm Step", "+14% SPD & +15% Carga Ult" if _is_es() else "+14% SPD & +15% Ult Charge", Color(0.32, 0.88, 1.0), 0.0, 0.0, 0.0, 0.14, 0.15, 0.0),
		_make("blood_chalice", "Cáliz de Sangre" if _is_es() else "Blood Chalice", "+30 HP & +6% Robo de Vida" if _is_es() else "+30 HP & +6% Lifesteal", Color(0.95, 0.22, 0.36), 0.0, 30.0, 0.0, 0.0, 0.0, 0.06),
		_make("solar_precision", "Precisión Solar" if _is_es() else "Solar Precision", "+18% CRIT", Color(1.0, 0.86, 0.26), 0.0, 0.0, 0.18, 0.0, 0.0, 0.0),
		_make("eclipse_echo", "Eco del Eclipse" if _is_es() else "Eclipse Echo", "+12% ATK & +25% Carga Ult" if _is_es() else "+12% ATK & +25% Ult Charge", Color(0.72, 0.36, 0.96), 0.12, 0.0, 0.0, 0.0, 0.25, 0.0)
	]

static func _is_es() -> bool:
	return TranslationServer.get_locale().begins_with("es")

static func get_duo_boons(owned_ids: Array[String]) -> Array[BoonData]:
	var duos: Array[BoonData] = []
	if "flame_brand" in owned_ids and "deadly_focus" in owned_ids and not ("duo_inferno_crit" in owned_ids):
		duos.append(_make("duo_inferno_crit", "DUO: Llamas Críticas", "+30% ATK & +15% CRIT", Color(1.0, 0.72, 0.15), 0.30, 0.0, 0.15, 0.0, 0.0, 0.0))
	if "titan_heart" in owned_ids and "crimson_thirst" in owned_ids and not ("duo_blood_titan" in owned_ids):
		duos.append(_make("duo_blood_titan", "DUO: Titán Inmortal", "+80 HP & +12% Robo de Vida", Color(1.0, 0.25, 0.42), 0.0, 80.0, 0.0, 0.0, 0.0, 0.12))
	if "wind_stride" in owned_ids and "chrono_surge" in owned_ids and not ("duo_tempest_chrono" in owned_ids):
		duos.append(_make("duo_tempest_chrono", "DUO: Tormenta Temporal", "+25% SPD & +50% Carga Ult", Color(0.45, 0.92, 1.0), 0.0, 0.0, 0.0, 0.25, 0.50, 0.0))
	if "ashen_edge" in owned_ids and "solar_precision" in owned_ids and not ("duo_dawn_execution" in owned_ids):
		duos.append(_make("duo_dawn_execution", "DUO: Ejecución del Alba", "+35% ATK & +20% CRIT", Color(1.0, 0.85, 0.22), 0.35, 0.0, 0.20, 0.0, 0.0, 0.0))
	if "iron_bulwark" in owned_ids and "blood_chalice" in owned_ids and not ("duo_undying_guard" in owned_ids):
		duos.append(_make("duo_undying_guard", "DUO: Guardia Eterna", "+110 HP & +10% Robo de Vida", Color(0.95, 0.36, 0.48), 0.0, 110.0, 0.0, 0.0, 0.0, 0.10))
	if "storm_step" in owned_ids and "eclipse_echo" in owned_ids and not ("duo_void_runner" in owned_ids):
		duos.append(_make("duo_void_runner", "DUO: Caminante del Vacío", "+25% SPD, +20% ATK & +40% Ult", Color(0.68, 0.48, 1.0), 0.20, 0.0, 0.0, 0.25, 0.40, 0.0))
	return duos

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
