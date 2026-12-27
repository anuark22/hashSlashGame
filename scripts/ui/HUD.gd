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
var _gear_btn: Button = null
var _flask_btn: Button = null
var _gear_layer: CanvasLayer = null
var _gear_overlay: ColorRect = null
var _gear_panel: PanelContainer = null
var _gear_scroll: ScrollContainer = null
var _gear_cards_box: VBoxContainer = null
var _gear_title: Label = null
var _hp_ghost_bar: ColorRect = null
var _hp_ghost_ratio: float = 1.0
var _hp_target_ratio: float = 1.0
var _low_hp_vignette: ColorRect = null
var _vignette_t: float = 0.0
var _compass_label: Label = null
var _tut_step: int = 0
var _tut_timer: float = 0.0
var _tut_active: bool = false

func _ready() -> void:
	boss_box.visible = false
	banner_label.visible = false
	settings_btn.pressed.connect(func(): settings_menu.open_menu())
	menu_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/ui/HeroSelect.tscn"))
	_setup_gear_overlay()
	_setup_hp_feedback()
	_setup_compass()
	_maybe_start_tutorial()
	LocalizationManager.language_changed.connect(_on_language_changed)
	_on_language_changed("")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_I or event.keycode == KEY_TAB:
			if _gear_overlay != null and _gear_overlay.visible:
				_toggle_gear_overlay()
				get_viewport().set_input_as_handled()
			elif not get_tree().paused and not settings_menu.visible and not boon_select.visible and not game_over.visible:
				_toggle_gear_overlay()
				get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE and _gear_overlay != null and _gear_overlay.visible:
			_toggle_gear_overlay()
			get_viewport().set_input_as_handled()
		elif (event.keycode == KEY_Q or event.keycode == KEY_F) and not get_tree().paused and _bound_hero != null:
			_bound_hero.try_use_flask()
			get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			banner_label.visible = false

	# Smooth ghost HP bar trailing damage
	if _hp_ghost_bar != null and hp_bar != null:
		if _hp_ghost_ratio > _hp_target_ratio:
			_hp_ghost_ratio = move_toward(_hp_ghost_ratio, _hp_target_ratio, 0.45 * delta)
		else:
			_hp_ghost_ratio = _hp_target_ratio
		_hp_ghost_bar.size = Vector2(hp_bar.size.x * _hp_ghost_ratio, hp_bar.size.y)

	# Pulsing crimson vignette when HP < 25%
	if _low_hp_vignette != null:
		if _hp_target_ratio > 0.0 and _hp_target_ratio <= 0.25:
			_vignette_t += delta * 5.0
			_low_hp_vignette.visible = true
			_low_hp_vignette.color.a = 0.12 + absf(sin(_vignette_t)) * 0.14
		else:
			_low_hp_vignette.visible = false

	_update_compass()
	_update_tutorial(delta)

func _setup_compass() -> void:
	_compass_label = Label.new()
	_compass_label.z_index = 18
	_compass_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_compass_label.add_theme_font_size_override("font_size", 14)
	_compass_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34, 0.92))
	_compass_label.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.02))
	_compass_label.add_theme_constant_override("outline_size", 3)
	_compass_label.visible = false
	add_child(_compass_label)

func _update_compass() -> void:
	if _compass_label == null or _bound_hero == null:
		return
	if get_tree().paused or (_gear_overlay != null and _gear_overlay.visible) or settings_menu.visible or boon_select.visible or game_over.visible:
		_compass_label.visible = false
		return
	var scene := get_tree().current_scene
	if scene == null:
		_compass_label.visible = false
		return
	var target_node: Node2D = null
	var tag := ""
	var portal := scene.get_node_or_null("PortalGate") as Node2D
	if portal != null and portal.visible:
		target_node = portal
		tag = "PORTAL"
	else:
		var boss_n := scene.get_node_or_null("Boss") as Node2D
		if boss_n != null and is_instance_valid(boss_n):
			target_node = boss_n
			tag = "BOSS"
	if target_node == null:
		_compass_label.visible = false
		return
	var dist := _bound_hero.global_position.distance_to(target_node.global_position)
	if dist < 240.0:
		_compass_label.visible = false
		return
	var vp := get_viewport().get_visible_rect().size
	var dir := (target_node.global_position - _bound_hero.global_position).normalized()
	var arrow := "→"
	if absf(dir.y) > absf(dir.x) * 1.2:
		arrow = "↑" if dir.y < 0.0 else "↓"
	elif dir.x < 0.0:
		arrow = "←"
	_compass_label.visible = true
	_compass_label.text = "%s %s %dm" % [tag, arrow, int(round(dist / 24.0))]
	_compass_label.position = Vector2(vp.x * 0.5 - 42.0, 56.0) + dir * 22.0

func _maybe_start_tutorial() -> void:
	var scene := get_tree().current_scene
	if scene == null or not String(scene.name).begins_with("Map1"):
		return
	var cfg := ConfigFile.new()
	if cfg.load("user://settings.cfg") == OK and bool(cfg.get_value("tutorial", "seen", false)):
		return
	_tut_active = true
	_tut_step = 0
	_tut_timer = 0.8

func _update_tutorial(delta: float) -> void:
	if not _tut_active:
		return
	_tut_timer -= delta
	if _tut_timer > 0.0:
		return
	var is_es := TranslationServer.get_locale().begins_with("es")
	var tips_es := [
		"CONSEJO 1/3: Muévete y encadena combos de 3 golpes para subir Rango (D→S).",
		"CONSEJO 2/3: Haz DASH para esquivas perfectas y SALTA + ATACA para golpe en picado.",
		"CONSEJO 3/3: Rompe muros agrietados para Pergaminos y usa los Santuarios para guardar."
	]
	var tips_en := [
		"TIP 1/3: Move & chain 3-hit combos to raise your Rank (D→S) for extra Crit & Souls.",
		"TIP 2/3: DASH through attacks for Perfect Dodge, and JUMP + ATTACK for Air Slam.",
		"TIP 3/3: Break cracked walls for Lore Scrolls & touch Shrines to save your run."
	]
	var tips := tips_es if is_es else tips_en
	if _tut_step < tips.size():
		show_raw_banner(tips[_tut_step], 4.8)
		_tut_step += 1
		_tut_timer = 5.4
	else:
		_tut_active = false
		var cfg := ConfigFile.new()
		cfg.load("user://settings.cfg")
		cfg.set_value("tutorial", "seen", true)
		cfg.save("user://settings.cfg")

func _setup_hp_feedback() -> void:
	_low_hp_vignette = ColorRect.new()
	_low_hp_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_low_hp_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_low_hp_vignette.color = Color(0.85, 0.06, 0.08, 0.0)
	_low_hp_vignette.visible = false
	add_child(_low_hp_vignette)
	move_child(_low_hp_vignette, 0)

	if hp_bar != null:
		_hp_ghost_bar = ColorRect.new()
		_hp_ghost_bar.color = Color(1.0, 0.88, 0.42, 0.65)
		_hp_ghost_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hp_ghost_bar.show_behind_parent = true
		_hp_ghost_bar.position = Vector2.ZERO
		_hp_ghost_bar.size = hp_bar.size
		hp_bar.add_child(_hp_ghost_bar)

func bind_hero(hero: BaseHero) -> void:
	_bound_hero = hero
	minimap.bind_hero(hero)
	_update_hero_label()
	hero.health_component.health_changed.connect(_on_health_changed)
	hero.health_component.died.connect(func(): game_over.show_game_over())
	hero.combo_system.combo_changed.connect(_on_combo_changed)
	hero.combo_system.ultimate_charge_changed.connect(_on_ult_changed)
	hero.flask_changed.connect(_on_flask_changed)
	_on_flask_changed(hero.flask_charges, hero.max_flask_charges)
	GameManager.souls_changed.connect(_on_souls_changed)
	GameManager.equipment_changed.connect(_update_weapon_label)
	GameManager.loot_notification.connect(func(msg: String): show_raw_banner(msg, 3.0))
	GameManager.achievement_unlocked.connect(func(_id: String, title: String, reward: int):
		var is_es := TranslationServer.get_locale().begins_with("es")
		show_raw_banner(("🏆 LOGRO: %s  (+%d Almas)" if is_es else "🏆 ACHIEVEMENT: %s  (+%d Souls)") % [title, reward], 4.2)
		AudioManager.play_sfx_path("res://assets/audio/sfx/loot_pickup.wav", 0.03, 2.0)
	)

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
	if _gear_btn != null:
		_gear_btn.text = "EQUIPO" if TranslationServer.get_locale().begins_with("es") else "GEAR"
	if _gear_title != null:
		_gear_title.text = "EQUIPAMIENTO" if TranslationServer.get_locale().begins_with("es") else "EQUIPMENT"
	_update_hero_label()
	if not _boss_name_key.is_empty():
		boss_label.text = tr(_boss_name_key)
	if not _quest_key.is_empty() and quest_label.visible:
		quest_label.text = tr(_quest_key)

func _setup_gear_overlay() -> void:
	var btn_row := settings_btn.get_parent()
	_flask_btn = Button.new()
	_flask_btn.text = "x3"
	_flask_btn.focus_mode = Control.FOCUS_NONE
	if ResourceLoader.exists("res://assets/sprites/props/potion_hp.png"):
		_flask_btn.icon = load("res://assets/sprites/props/potion_hp.png") as Texture2D
		_flask_btn.expand_icon = true
	_flask_btn.custom_minimum_size = Vector2(56, 0)
	_flask_btn.pressed.connect(func():
		if _bound_hero != null:
			_bound_hero.try_use_flask()
	)
	btn_row.add_child(_flask_btn)
	btn_row.move_child(_flask_btn, 0)

	_gear_btn = Button.new()
	_gear_btn.text = "GEAR"
	_gear_btn.focus_mode = Control.FOCUS_NONE
	_gear_btn.pressed.connect(_toggle_gear_overlay)
	btn_row.add_child(_gear_btn)
	btn_row.move_child(_gear_btn, 0)

	_gear_layer = CanvasLayer.new()
	_gear_layer.layer = 40
	_gear_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_gear_layer)

	_gear_overlay = ColorRect.new()
	_gear_overlay.color = Color(0.03, 0.02, 0.04, 0.84)
	_gear_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gear_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_gear_overlay.visible = false
	_gear_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	_gear_layer.add_child(_gear_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gear_overlay.add_child(center)

	_gear_panel = PanelContainer.new()
	_gear_panel.custom_minimum_size = Vector2(460, 220)
	_gear_panel.theme = load("res://assets/ui/game_theme.tres") as Theme
	center.add_child(_gear_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	_gear_panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	margin.add_child(vbox)

	var header := HBoxContainer.new()
	_gear_title = Label.new()
	_gear_title.text = "EQUIPMENT"
	_gear_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gear_title.add_theme_font_size_override("font_size", 18)
	_gear_title.add_theme_color_override("font_color", Color(0.96, 0.80, 0.36))
	header.add_child(_gear_title)

	var close_btn := Button.new()
	close_btn.text = "X"
	close_btn.custom_minimum_size = Vector2(32, 32)
	close_btn.pressed.connect(_toggle_gear_overlay)
	header.add_child(close_btn)
	vbox.add_child(header)

	_gear_scroll = ScrollContainer.new()
	_gear_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_gear_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_gear_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_gear_scroll.custom_minimum_size = Vector2(440, 220)
	vbox.add_child(_gear_scroll)

	_gear_cards_box = VBoxContainer.new()
	_gear_cards_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gear_cards_box.add_theme_constant_override("separation", 6)
	_gear_scroll.add_child(_gear_cards_box)

func _toggle_gear_overlay() -> void:
	if _gear_overlay == null:
		return
	var opening := not _gear_overlay.visible
	_gear_overlay.visible = opening
	AudioManager.play_sfx_path("res://assets/audio/sfx/ui_gear_open.ogg" if opening else "res://assets/audio/sfx/ui_gear_close.ogg", 0.05, -2.0)
	AudioManager.set_ducked(opening)
	get_tree().paused = opening
	if _compass_label != null and opening:
		_compass_label.visible = false
	if opening:
		if _gear_scroll != null:
			var vp := get_viewport().get_visible_rect().size
			var max_h := clampf(vp.y - 84.0, 180.0, 320.0)
			var max_w := clampf(vp.x - 64.0, 340.0, 500.0)
			_gear_scroll.custom_minimum_size = Vector2(max_w, max_h)
			if _gear_panel != null:
				_gear_panel.custom_minimum_size = Vector2(max_w + 24.0, max_h + 56.0)
		_refresh_gear_cards()

func _refresh_gear_cards() -> void:
	if _gear_cards_box == null:
		return
	for ch in _gear_cards_box.get_children():
		ch.queue_free()
	var is_es: bool = TranslationServer.get_locale().begins_with("es")

	# 1. Weapon card
	var wpn := GameManager.equipped_weapon
	var w_name := tr(wpn.name_key) if wpn != null else ("Ninguna" if is_es else "None")
	var w_stats := ("+%.0f ATK  +%.0f%% CRIT" % [wpn.bonus_attack, wpn.bonus_crit * 100.0]) if wpn != null else ("Base" if not is_es else "Base")
	var w_tex := "res://assets/sprites/props/weapon_hell_greatsword.png" if (wpn != null and wpn.bonus_attack >= 12.0) else "res://assets/sprites/props/loot_weapon.png"
	_add_gear_card("ARMA" if is_es else "WEAPON", w_name, w_stats, w_tex, Color(0.95, 0.72, 0.25))

	# 2. Armor card
	var arm := GameManager.equipped_armor
	var a_name := arm.get_display_name() if arm != null else ("Ninguna" if is_es else "None")
	var a_stats := ("+%.0f DEF  +%.0f HP" % [arm.bonus_def, arm.bonus_hp]) if arm != null else "-"
	var a_tex := "res://assets/sprites/props/relic_spectral_shield.png" if (arm != null and arm.rarity >= EquipmentData.Rarity.RARE) else "res://assets/sprites/props/loot_armor.png"
	var a_col := arm.get_rarity_color() if arm != null else Color(0.65, 0.65, 0.70)
	_add_gear_card("ARMADURA" if is_es else "ARMOR", a_name, a_stats, a_tex, a_col)

	# 3. Accessory card
	var acc := GameManager.equipped_accessory
	var c_name := acc.get_display_name() if acc != null else ("Ninguno" if is_es else "None")
	var c_stats := ("+%.0f%% CRIT  +%.0f SPD" % [acc.bonus_crit * 100.0, acc.bonus_spd]) if acc != null else "-"
	var c_tex := "res://assets/sprites/props/relic_cursed_crown.png" if (acc != null and acc.rarity >= EquipmentData.Rarity.RARE) else "res://assets/sprites/props/loot_accessory.png"
	var c_col := acc.get_rarity_color() if acc != null else Color(0.65, 0.65, 0.70)
	_add_gear_card("ACCESORIO" if is_es else "ACCESSORY", c_name, c_stats, c_tex, c_col)

	# 4. Live Total Stats + Active Boons summary
	if _bound_hero != null:
		var tot_lbl := Label.new()
		tot_lbl.text = "HP %d  |  ATK %d  |  DEF %d  |  CRIT %d%%  |  SPD %d" % [
			int(round(_bound_hero.health_component.max_hp)),
			int(round(_bound_hero._get_total_attack())),
			int(round(_bound_hero.health_component.defense)),
			int(round(_bound_hero._get_total_crit() * 100.0)),
			int(round(_bound_hero._get_total_speed()))
		]
		tot_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tot_lbl.add_theme_font_size_override("font_size", 11)
		tot_lbl.add_theme_color_override("font_color", Color(0.95, 0.86, 0.56))
		_gear_cards_box.add_child(tot_lbl)

	if not GameManager.active_boons.is_empty():
		var b_names: Array[String] = []
		for b in GameManager.active_boons:
			b_names.append(tr(b.title_key))
		var b_lbl := Label.new()
		b_lbl.text = ("%s: %s" % ["Bendiciones" if is_es else "Boons", ", ".join(b_names)])
		b_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b_lbl.add_theme_font_size_override("font_size", 10)
		b_lbl.add_theme_color_override("font_color", Color(0.76, 0.88, 1.0))
		_gear_cards_box.add_child(b_lbl)

	# 5. Advanced Forge row (Reforge weapon / Upgrade rarity with Souls)
	var forge_row := HBoxContainer.new()
	forge_row.add_theme_constant_override("separation", 8)
	forge_row.alignment = BoxContainer.ALIGNMENT_CENTER

	var reforge_btn := Button.new()
	reforge_btn.text = ("Forjar Arma (+4 ATK, 40 Almas)" if is_es else "Forge Weapon (+4 ATK, 40 Souls)")
	reforge_btn.disabled = GameManager.souls < 40
	reforge_btn.pressed.connect(func():
		if GameManager.souls < 40:
			return
		GameManager.souls -= 40
		GameManager.souls_changed.emit(GameManager.souls)
		if GameManager.equipped_weapon == null:
			GameManager.equipped_weapon = WeaponData.create_weapon("forged_blade", "EQ_BLADE_DROP", 6.0, 0.03)
		else:
			GameManager.equipped_weapon.bonus_attack += 4.0
			GameManager.equipped_weapon.bonus_crit = minf(0.50, GameManager.equipped_weapon.bonus_crit + 0.01)
		GameManager.weapon_equipped.emit(GameManager.equipped_weapon)
		GameManager.equipment_changed.emit()
		AudioManager.play_sfx_path("res://assets/audio/sfx/forge_anvil.ogg", 0.05, 1.2)
		_refresh_gear_cards()
	)
	forge_row.add_child(reforge_btn)

	if arm != null and arm.rarity < EquipmentData.Rarity.LEGENDARY:
		var up_arm_btn := Button.new()
		up_arm_btn.text = ("Mejorar Armadura (50)" if is_es else "Upgrade Armor (50)")
		up_arm_btn.disabled = GameManager.souls < 50
		up_arm_btn.pressed.connect(func():
			if GameManager.souls < 50 or GameManager.equipped_armor == null:
				return
			GameManager.souls -= 50
			GameManager.souls_changed.emit(GameManager.souls)
			GameManager.equipped_armor.rarity = (int(GameManager.equipped_armor.rarity) + 1) as EquipmentData.Rarity
			GameManager.equipped_armor.bonus_hp += 14.0
			GameManager.equipped_armor.bonus_def += 3.0
			GameManager.equipment_changed.emit()
			AudioManager.play_sfx_path("res://assets/audio/sfx/equip_armor.ogg", 0.05, 1.2)
			_refresh_gear_cards()
		)
		forge_row.add_child(up_arm_btn)

	_gear_cards_box.add_child(forge_row)

func _add_gear_card(slot_label: String, item_name: String, stats_text: String, icon_path: String, border_col: Color) -> void:
	var card := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.11, 0.09, 0.07, 0.94)
	st.border_color = border_col.lerp(Color(0.68, 0.54, 0.24), 0.35)
	st.set_border_width_all(2)
	st.set_corner_radius_all(3)
	st.set_content_margin_all(5)
	card.add_theme_stylebox_override("panel", st)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	card.add_child(hbox)

	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(38, 38)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists(icon_path):
		icon.texture = load(icon_path) as Texture2D
	hbox.add_child(icon)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 0)
	var l_slot := Label.new()
	l_slot.text = slot_label
	l_slot.add_theme_font_size_override("font_size", 10)
	l_slot.add_theme_color_override("font_color", border_col)
	info.add_child(l_slot)

	var l_name := Label.new()
	l_name.text = item_name
	l_name.add_theme_font_size_override("font_size", 14)
	info.add_child(l_name)

	var l_stat := Label.new()
	l_stat.text = stats_text
	l_stat.add_theme_font_size_override("font_size", 11)
	l_stat.add_theme_color_override("font_color", Color(0.82, 0.92, 0.84))
	info.add_child(l_stat)
	hbox.add_child(info)

	_gear_cards_box.add_child(card)
	_update_weapon_label()
	_on_souls_changed(GameManager.souls)
	_on_combo_changed(_last_combo)

func _on_health_changed(current: float, maximum: float) -> void:
	hp_bar.max_value = maximum
	hp_bar.value = current
	_hp_target_ratio = clampf(current / maxf(maximum, 1.0), 0.0, 1.0)

func _on_boss_hp_changed(current: float, maximum: float) -> void:
	boss_hp_bar.max_value = maximum
	boss_hp_bar.value = current

func _on_ult_changed(current: float, required: float) -> void:
	ult_bar.max_value = required
	ult_bar.value = current

func _on_combo_changed(count: int) -> void:
	_last_combo = count
	combo_label.visible = count > 0
	if count > 0 and _bound_hero != null and _bound_hero.combo_system != null:
		var rank := _bound_hero.combo_system.get_combo_rank()
		combo_label.text = "%s  [%s]" % [tr("HUD_COMBO") % count, rank]
		combo_label.add_theme_color_override("font_color", _bound_hero.combo_system.get_rank_color())
	else:
		combo_label.text = tr("HUD_COMBO") % count

func _on_souls_changed(amount: int) -> void:
	souls_label.text = tr("HUD_SOULS") % amount

func _on_flask_changed(charges: int, _max_charges: int) -> void:
	if _flask_btn == null:
		return
	_flask_btn.text = "x%d" % charges
	_flask_btn.disabled = charges <= 0
	_flask_btn.modulate = Color(1.0, 1.0, 1.0, 1.0) if charges > 0 else Color(0.55, 0.55, 0.60, 0.72)
