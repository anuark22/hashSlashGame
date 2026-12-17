class_name HUD
extends CanvasLayer

## Responsive HUD displaying Hero HP, Ultimate/Fury, Combo, Souls, Boss HP, and Banners.

@onready var hero_portrait: TextureRect = $SafeArea/RootVBox/TopBar/LeftStats/PortraitFrame/HeroPortrait
@onready var hero_label: Label = $SafeArea/RootVBox/TopBar/LeftStats/BarsCol/HeroName
@onready var hp_bar: ProgressBar = $SafeArea/RootVBox/TopBar/LeftStats/BarsCol/HPBar
@onready var ult_bar: ProgressBar = $SafeArea/RootVBox/TopBar/LeftStats/BarsCol/UltBar
@onready var quest_label: Label = $SafeArea/RootVBox/TopBar/LeftStats/BarsCol/QuestLabel
@onready var weapon_label: Label = $SafeArea/RootVBox/TopBar/LeftStats/BarsCol/WeaponLabel
@onready var gear_label: Label = $SafeArea/RootVBox/TopBar/LeftStats/BarsCol/GearLabel
@onready var boss_box: VBoxContainer = $SafeArea/RootVBox/BossBox
@onready var boss_label: Label = $SafeArea/RootVBox/BossBox/BossName
@onready var boss_hp_bar: ProgressBar = $SafeArea/RootVBox/BossBox/BossHPBar
@onready var combo_label: Label = $SafeArea/RootVBox/TopBar/RightStats/ComboLabel
@onready var souls_label: Label = $SafeArea/RootVBox/TopBar/RightStats/SoulsLabel
@onready var settings_btn: Button = $SafeArea/RootVBox/TopBar/RightStats/BtnRow/SettingsBtn
@onready var menu_btn: Button = $SafeArea/RootVBox/TopBar/RightStats/BtnRow/MenuBtn
@onready var minimap: Minimap = $SafeArea/RootVBox/TopBar/RightStats/Minimap
@onready var banner_label: Label = $SafeArea/RootVBox/BannerLabel
@onready var settings_menu: SettingsMenu = $SettingsMenu
@onready var boon_select: BoonSelect = $BoonSelect
@onready var game_over: GameOver = $GameOver

var _bound_hero: BaseHero = null
var _boss_name_key: String = ""
var _quest_key: String = ""
var _last_combo: int = 0
var _banner_timer: float = 0.0

func _ready() -> void:
	boss_box.visible = false
	banner_label.visible = false
	settings_btn.pressed.connect(func(): settings_menu.open_menu())
	menu_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/ui/HeroSelect.tscn"))
	LocalizationManager.language_changed.connect(_on_language_changed)
	_on_language_changed("")

func _process(delta: float) -> void:
	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			banner_label.visible = false

func bind_hero(hero: BaseHero) -> void:
	_bound_hero = hero
	minimap.bind_hero(hero)
	_update_hero_label()
	hero.health_component.health_changed.connect(_on_health_changed)
	hero.health_component.died.connect(func(): game_over.show_game_over())
	hero.combo_system.combo_changed.connect(_on_combo_changed)
	hero.combo_system.ultimate_charge_changed.connect(_on_ult_changed)
	GameManager.souls_changed.connect(_on_souls_changed)
	GameManager.equipment_changed.connect(_update_weapon_label)
	GameManager.loot_notification.connect(func(msg: String): show_raw_banner(msg, 3.0))

	_on_health_changed(hero.health_component.current_hp, hero.health_component.max_hp)
	_on_ult_changed(hero.combo_system.ultimate_charge, hero.combo_system.charge_required)
	_on_combo_changed(0)
	_on_souls_changed(GameManager.souls)
	_update_weapon_label()

func set_quest(quest_key: String) -> void:
	_quest_key = quest_key
	quest_label.visible = not quest_key.is_empty()
	quest_label.text = tr(quest_key)

func complete_quest(weapon: WeaponData) -> void:
	quest_label.visible = false
	GameManager.equip_weapon(weapon)
	show_raw_banner(tr("QUEST_DONE_BANNER") % [tr(weapon.name_key), int(weapon.bonus_attack)], 4.0)

func show_raw_banner(raw_text: String, duration: float = 3.2) -> void:
	banner_label.text = raw_text
	banner_label.visible = true
	_banner_timer = duration

func _update_weapon_label() -> void:
	if GameManager.equipped_weapon:
		weapon_label.visible = true
		weapon_label.text = tr("HUD_WEAPON") % [tr(GameManager.equipped_weapon.name_key), int(GameManager.equipped_weapon.bonus_attack)]
	else:
		weapon_label.visible = false

	var arm_def := int(GameManager.equipped_armor.bonus_def) if GameManager.equipped_armor else 0
	var acc_crit := int(round(GameManager.equipped_accessory.bonus_crit * 100.0)) if GameManager.equipped_accessory else 0
	if arm_def > 0 or acc_crit > 0:
		gear_label.visible = true
		gear_label.text = tr("HUD_GEAR") % [arm_def, acc_crit]
	else:
		gear_label.visible = false

func bind_boss(name_key: String, health: HealthComponent) -> void:
	_boss_name_key = name_key
	boss_label.text = tr(name_key)
	boss_hp_bar.max_value = health.max_hp
	boss_hp_bar.value = health.current_hp
	boss_box.visible = true
	health.health_changed.connect(_on_boss_hp_changed)
	health.died.connect(func(): boss_box.visible = false)

func show_banner(text_key: String, duration: float = 3.2) -> void:
	banner_label.text = tr(text_key)
	banner_label.visible = true
	_banner_timer = duration

func show_boon_choices() -> void:
	boon_select.open_choices()

func _update_hero_label() -> void:
	if _bound_hero and _bound_hero.stats:
		hero_label.text = "%s — %s" % [_bound_hero.stats.display_name, tr(_bound_hero.stats.title)]
		var p_path := "res://assets/sprites/portraits/%s.jpg" % _bound_hero.stats.hero_id
		if ResourceLoader.exists(p_path):
			hero_portrait.texture = load(p_path) as Texture2D

func _on_language_changed(_locale: String) -> void:
	settings_btn.text = tr("UI_SETTINGS")
	menu_btn.text = tr("UI_BACK_MENU")
	_update_hero_label()
	if not _boss_name_key.is_empty():
		boss_label.text = tr(_boss_name_key)
	if not _quest_key.is_empty() and quest_label.visible:
		quest_label.text = tr(_quest_key)
	_update_weapon_label()
	_on_souls_changed(GameManager.souls)
	_on_combo_changed(_last_combo)

func _on_health_changed(current: float, maximum: float) -> void:
	hp_bar.max_value = maximum
	hp_bar.value = current

func _on_boss_hp_changed(current: float, maximum: float) -> void:
	boss_hp_bar.max_value = maximum
	boss_hp_bar.value = current

func _on_ult_changed(current: float, required: float) -> void:
	ult_bar.max_value = required
	ult_bar.value = current

func _on_combo_changed(count: int) -> void:
	_last_combo = count
	combo_label.visible = count > 0
	combo_label.text = tr("HUD_COMBO") % count

func _on_souls_changed(amount: int) -> void:
	souls_label.text = tr("HUD_SOULS") % amount
