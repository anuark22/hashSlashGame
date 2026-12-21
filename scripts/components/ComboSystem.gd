class_name ComboSystem
extends Node

## Tracks combo hit chains and Ultimate (Fury) gauge accumulation.
## Combo decays after 4s without hits, while Ultimate gauge persists.

signal combo_changed(combo_count: int)
signal ultimate_charge_changed(current: float, required: float)
signal ultimate_ready()

@export var combo_decay_seconds: float = 4.0
@export var charge_required: float = 100.0
@export var charge_per_hit: float = 8.0

var combo_count: int = 0
var ultimate_charge: float = 0.0
var _decay_timer: float = 0.0

func _process(delta: float) -> void:
	if combo_count > 0:
		_decay_timer -= delta
		if _decay_timer <= 0.0:
			combo_count = 0
			combo_changed.emit(combo_count)

func register_hit(bonus_charge: float = 0.0) -> void:
	combo_count += 1
	if combo_count > GameManager.run_max_combo:
		GameManager.run_max_combo = combo_count
	if combo_count >= 10:
		GameManager.unlock_achievement("combo_b")
	if combo_count >= 25:
		GameManager.unlock_achievement("combo_s")
	_decay_timer = combo_decay_seconds
	combo_changed.emit(combo_count)

	if ultimate_charge < charge_required:
		var combo_bonus := minf(float(combo_count) * 0.4, 8.0)
		ultimate_charge = minf(charge_required, ultimate_charge + charge_per_hit + combo_bonus + bonus_charge)
		ultimate_charge_changed.emit(ultimate_charge, charge_required)
		if ultimate_charge >= charge_required:
			ultimate_ready.emit()

func is_ultimate_ready() -> bool:
	return ultimate_charge >= charge_required

func get_combo_rank() -> String:
	if combo_count >= 25:
		return "S"
	elif combo_count >= 16:
		return "A"
	elif combo_count >= 10:
		return "B"
	elif combo_count >= 5:
		return "C"
	return "D"

func get_rank_color() -> Color:
	match get_combo_rank():
		"S": return Color(1.0, 0.84, 0.20)
		"A": return Color(0.84, 0.42, 1.0)
		"B": return Color(0.32, 0.88, 1.0)
		"C": return Color(0.45, 0.96, 0.52)
		_: return Color(0.88, 0.86, 0.82)

func get_crit_bonus() -> float:
	match get_combo_rank():
		"S": return 0.15
		"A": return 0.09
		"B": return 0.05
		"C": return 0.02
		_: return 0.0

func get_soul_mult() -> float:
	match get_combo_rank():
		"S": return 1.50
		"A": return 1.30
		"B": return 1.20
		"C": return 1.10
		_: return 1.0

func add_bonus_charge(amount: float) -> void:
	if ultimate_charge < charge_required:
		ultimate_charge = minf(charge_required, ultimate_charge + amount)
		ultimate_charge_changed.emit(ultimate_charge, charge_required)
		if ultimate_charge >= charge_required:
			ultimate_ready.emit()

func consume_ultimate() -> bool:
	if not is_ultimate_ready():
		return false
	ultimate_charge = 0.0
	ultimate_charge_changed.emit(ultimate_charge, charge_required)
	return true
