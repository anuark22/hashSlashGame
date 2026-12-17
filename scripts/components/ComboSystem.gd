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

func consume_ultimate() -> bool:
	if not is_ultimate_ready():
		return false
	ultimate_charge = 0.0
	ultimate_charge_changed.emit(ultimate_charge, charge_required)
	return true
