class_name HUD
extends CanvasLayer

## Responsive HUD displaying Hero HP, Ultimate/Fury charge, Combo, and Souls.

@onready var hero_label: Label = $SafeArea/TopBar/LeftStats/HeroName
@onready var hp_bar: ProgressBar = $SafeArea/TopBar/LeftStats/HPBar
@onready var ult_bar: ProgressBar = $SafeArea/TopBar/LeftStats/UltBar
@onready var combo_label: Label = $SafeArea/TopBar/RightStats/ComboLabel
@onready var souls_label: Label = $SafeArea/TopBar/RightStats/SoulsLabel

func bind_hero(hero: BaseHero) -> void:
	if hero.stats:
		hero_label.text = "%s — %s" % [hero.stats.display_name, hero.stats.title]
	hero.health_component.health_changed.connect(_on_health_changed)
	hero.combo_system.combo_changed.connect(_on_combo_changed)
	hero.combo_system.ultimate_charge_changed.connect(_on_ult_changed)
	GameManager.souls_changed.connect(_on_souls_changed)

	_on_health_changed(hero.health_component.current_hp, hero.health_component.max_hp)
	_on_ult_changed(hero.combo_system.ultimate_charge, hero.combo_system.charge_required)
	_on_combo_changed(0)
	_on_souls_changed(GameManager.souls)

func _on_health_changed(current: float, maximum: float) -> void:
	hp_bar.max_value = maximum
	hp_bar.value = current

func _on_ult_changed(current: float, required: float) -> void:
	ult_bar.max_value = required
	ult_bar.value = current

func _on_combo_changed(count: int) -> void:
	combo_label.visible = count > 0
	combo_label.text = "%d HIT COMBO!" % count

func _on_souls_changed(amount: int) -> void:
	souls_label.text = "Almas: %d" % amount
