class_name TitleScreen
extends Control

## Atmospheric Start / Title Screen with Continue (Auto-Save), New Game, Settings, and Quit.

@onready var bg_tex: TextureRect = $BgArt
@onready var sub_label: Label = $SafeArea/VBox/TitleBox/SubLabel
@onready var continue_btn: Button = $SafeArea/VBox/MenuBox/ContinueBtn
@onready var new_game_btn: Button = $SafeArea/VBox/MenuBox/NewGameBtn
@onready var settings_btn: Button = $SafeArea/VBox/MenuBox/SettingsBtn
@onready var quit_btn: Button = $SafeArea/VBox/MenuBox/QuitBtn
@onready var settings_menu: SettingsMenu = $SettingsMenu

func _ready() -> void:
	if ResourceLoader.exists("res://assets/sprites/ui/title_bg.jpg"):
		bg_tex.texture = load("res://assets/sprites/ui/title_bg.jpg") as Texture2D

	continue_btn.pressed.connect(func(): GameManager.continue_saved_run())
	new_game_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/ui/HeroSelect.tscn"))
	settings_btn.pressed.connect(func(): settings_menu.open_menu())
	quit_btn.pressed.connect(func(): get_tree().quit())
	_setup_achievements_btn()

	LocalizationManager.language_changed.connect(func(_l): _refresh_texts())
	_refresh_texts()

	if ResourceLoader.exists("res://assets/audio/music/forest_flute.ogg"):
		AudioManager.play_music(load("res://assets/audio/music/forest_flute.ogg"))
	if ResourceLoader.exists("res://assets/audio/ambience/forest_oakhaven.mp3"):
		AudioManager.play_ambience(load("res://assets/audio/ambience/forest_oakhaven.mp3"))
	_spawn_title_embers()

func _spawn_title_embers() -> void:
	var p := CPUParticles2D.new()
	p.position = Vector2(360.0, 420.0)
	p.amount = 34
	p.lifetime = 5.5
	p.preprocess = 2.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(460.0, 40.0)
	p.direction = Vector2(0.18, -1.0)
	p.spread = 22.0
	p.gravity = Vector2(8.0, -18.0)
	p.initial_velocity_min = 18.0
	p.initial_velocity_max = 46.0
	p.scale_amount_min = 1.6
	p.scale_amount_max = 3.4
	p.color = Color(1.0, 0.62, 0.22, 0.72)
	add_child(p)
	move_child(p, 1)

var _ach_btn: Button = null
var _ach_overlay: ColorRect = null
var _codex_btn: Button = null
var _horde_btn: Button = null
var _rush_btn: Button = null
var _daily_btn: Button = null

func _setup_achievements_btn() -> void:
	var menu_box := settings_btn.get_parent()
	if menu_box == null:
		return
	_horde_btn = Button.new()
	_horde_btn.pressed.connect(func():
		GameManager.reset_run_state(false)
		get_tree().change_scene_to_file("res://scenes/maps/HordeArena.tscn")
	)
	menu_box.add_child(_horde_btn)
	menu_box.move_child(_horde_btn, settings_btn.get_index())

	_rush_btn = Button.new()
	_rush_btn.pressed.connect(func():
		GameManager.reset_run_state(false)
		get_tree().change_scene_to_file("res://scenes/maps/BossRush.tscn")
	)
	menu_box.add_child(_rush_btn)
	menu_box.move_child(_rush_btn, settings_btn.get_index())

	_daily_btn = Button.new()
	_daily_btn.pressed.connect(func():
		var dt := Time.get_date_dict_from_system()
		var dseed := int(dt.year) * 10000 + int(dt.month) * 100 + int(dt.day)
		seed(dseed)
		GameManager.reset_run_state(false)
		GameManager.set_difficulty((DifficultyConfig.Level.VETERAN if (dseed % 2 == 0) else DifficultyConfig.Level.ABYSS))
		GameManager.game_mode = "horde"
		get_tree().change_scene_to_file("res://scenes/maps/HordeArena.tscn")
	)
	menu_box.add_child(_daily_btn)
	menu_box.move_child(_daily_btn, settings_btn.get_index())

	_ach_btn = Button.new()
	_ach_btn.pressed.connect(_open_achievements)
	menu_box.add_child(_ach_btn)
	menu_box.move_child(_ach_btn, quit_btn.get_index())

	_codex_btn = Button.new()
	_codex_btn.pressed.connect(_open_bestiary)
	menu_box.add_child(_codex_btn)
	menu_box.move_child(_codex_btn, quit_btn.get_index())

func _open_bestiary() -> void:
	if _ach_overlay != null:
		_ach_overlay.queue_free()
	var is_es := TranslationServer.get_locale().begins_with("es")
	_ach_overlay = ColorRect.new()
	_ach_overlay.color = Color(0.03, 0.02, 0.04, 0.86)
	_ach_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_ach_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ach_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(460, 300)
	panel.theme = load("res://assets/ui/game_theme.tres") as Theme
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "BESTIARIO — 10 JEFES" if is_es else "BESTIARY — 10 BOSSES"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color(1.0, 0.84, 0.28))
	vbox.add_child(title)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 4)
	vbox.add_child(grid)

	var bosses := [
		["vorlag", "I. Vorlag"], ["morwen", "II. Morwen"],
		["vaelen", "III. Vaelen"], ["korgath", "IV. Korgath"],
		["thornmaw", "V. Thornmaw"], ["chronoshusk", "VI. Chronos-Husk"],
		["gorgar", "VII. Gorgar"], ["ignis", "VIII. Ignis"],
		["vespera", "IX. Lady Vespera"], ["malakor", "X. Malakor"]
	]
	for b in bosses:
		var slug: String = b[0]
		var slain := bool(GameManager.defeated_bosses.get(slug, false))
		var row := HBoxContainer.new()
		var tex := TextureRect.new()
		tex.custom_minimum_size = Vector2(28, 28)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var p_path := "res://assets/sprites/enemies/boss_%s%s.png" % [slug, "_p2" if slain else ""]
		if ResourceLoader.exists(p_path):
			tex.texture = load(p_path) as Texture2D
		if not slain:
			tex.modulate = Color(0.25, 0.25, 0.30, 0.85)
		row.add_child(tex)
		var lbl := Label.new()
		lbl.text = "%s %s" % [b[1], "✓" if slain else "🔒"]
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", Color(0.45, 0.96, 0.56) if slain else Color(0.65, 0.62, 0.58))
		row.add_child(lbl)
		grid.add_child(row)

	var close_btn := Button.new()
	close_btn.text = tr("UI_CLOSE")
	close_btn.pressed.connect(func(): _ach_overlay.queue_free(); _ach_overlay = null)
	vbox.add_child(close_btn)

func _open_achievements() -> void:
	if _ach_overlay != null:
		_ach_overlay.queue_free()
	var is_es := TranslationServer.get_locale().begins_with("es")
	_ach_overlay = ColorRect.new()
	_ach_overlay.color = Color(0.03, 0.02, 0.04, 0.84)
	_ach_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_ach_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ach_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(400, 290)
	panel.theme = load("res://assets/ui/game_theme.tres") as Theme
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "LOGROS" if is_es else "ACHIEVEMENTS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(1.0, 0.84, 0.28))
	vbox.add_child(title)

	for aid in GameManager.ACHIEVEMENT_DEFS.keys():
		var info: Dictionary = GameManager.ACHIEVEMENT_DEFS[aid]
		var unlocked := bool(GameManager.unlocked_achievements.get(aid, false))
		var lbl := Label.new()
		var mark := "★" if unlocked else "☆"
		lbl.text = "%s  %s  (+%d)" % [mark, String(info["es" if is_es else "en"]), int(info["reward"])]
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", Color(0.45, 0.96, 0.56) if unlocked else Color(0.68, 0.66, 0.62))
		vbox.add_child(lbl)

	var close_btn := Button.new()
	close_btn.text = tr("UI_CLOSE")
	close_btn.pressed.connect(func(): _ach_overlay.queue_free(); _ach_overlay = null)
	vbox.add_child(close_btn)

func _refresh_texts() -> void:
	sub_label.text = tr("UI_TITLE_SUB")
	continue_btn.text = tr("UI_CONTINUE")
	continue_btn.disabled = not GameManager.has_saved_run()
	new_game_btn.text = tr("UI_NEW_GAME")
	settings_btn.text = tr("UI_SETTINGS")
	if _horde_btn != null:
		var is_es := TranslationServer.get_locale().begins_with("es")
		_horde_btn.text = ("HORDA (Máx %d)" % GameManager.best_horde_wave) if (GameManager.best_horde_wave > 0 and is_es) else (("HORDE (Best %d)" % GameManager.best_horde_wave) if GameManager.best_horde_wave > 0 else ("ARENA DE HORDAS" if is_es else "HORDE ARENA"))
	if _rush_btn != null:
		var br := GameManager.best_boss_rush_sec
		_rush_btn.text = ("BOSS RUSH (%d:%02d)" % [br / 60, br % 60]) if br > 0 else "BOSS RUSH"
	if _daily_btn != null:
		_daily_btn.text = "DESAFÍO DIARIO" if TranslationServer.get_locale().begins_with("es") else "DAILY TRIAL"
	if _ach_btn != null:
		_ach_btn.text = "LOGROS" if TranslationServer.get_locale().begins_with("es") else "TROPHIES"
	if _codex_btn != null:
		_codex_btn.text = "BESTIARIO" if TranslationServer.get_locale().begins_with("es") else "BESTIARY"
	quit_btn.text = tr("UI_QUIT")
