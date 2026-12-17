class_name HUD
extends CanvasLayer

## Responsive HUD displaying Hero HP, Ultimate/Fury charge, Combo, Souls, and Settings.

@onready var hero_label: Label = $SafeArea/TopBar/LeftStats/HeroName
@onready var hp_bar: ProgressBar = $SafeArea/TopBar/LeftStats/HPBar
@onready var ult_bar: ProgressBar = $SafeArea/TopBar/LeftStats/UltBar
@onready var combo_label: Label = $SafeArea/TopBar/RightStats/ComboLabel
@onready var souls_label: Label = $SafeArea/TopBar/RightStats/SoulsLabel
@onready var settings_btn: Button = $SafeArea/TopBar/RightStats/SettingsBtn
@onready var settings_menu: SettingsMenu = $SettingsMenu

var _bound_hero: BaseHero = null
var _last_combo: int = 0

func _ready() -> void:
	settings_btn.pressed.connect(func(): settings_menu.open_menu())
	LocalizationManager.language_changed.connect(_on_language_changed)
	_on_language_changed("")

func bind_hero(hero: BaseHero) -> void:
	_bound_hero = hero
	_update_hero_label()
	hero.health_component.health_changed.connect(_on_health_changed)
	hero.combo_system.combo_changed.connect(_on_combo_changed)
	hero.combo_system.ultimate_charge_changed.connect(_on_ult_changed)
	GameManager.souls_changed.connect(_on_souls_changed)

	_on_health_changed(hero.health_component.current_hp, hero.health_component.max_hp)
	_on_ult_changed(hero.combo_system.ultimate_charge, hero.combo_system.charge_required)
	_on_combo_changed(0)
	_on_souls_changed(GameManager.souls)

func _update_hero_label() -> void:
	if _bound_hero and _bound_hero.stats:
		hero_label.text = "%s — %s" % [_bound_hero.stats.display_name, tr(_bound_hero.stats.title)]

func _on_language_changed(_locale: String) -> void:
	settings_btn.text = tr("UI_SETTINGS")
	_update_hero_label()
	_on_souls_changed(GameManager.souls)
	_on_combo_changed(_last_combo)

func _on_health_changed(current: float, maximum: float) -> void:
	hp_bar.max_value = maximum
	hp_bar.value = current

func _on_ult_changed(current: float, required: float) -> void:
	ult_bar.max_value = required
	ult_bar.value = current

func _on_combo_changed(count: int) -> void:
	_last_combo = count
	combo_label.visible = count > 0
	combo_label.text = tr("HUD_COMBO") % count

func _on_souls_changed(amount: int) -> void:
	souls_label.text = tr("HUD_SOULS") % amount
