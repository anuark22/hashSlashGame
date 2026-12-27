class_name HeroSelect
extends Control

## Responsive Hero & Difficulty Selection screen for 16:9 to 20:9 displays.

const HERO_PATHS := [
	"res://assets/resources/heroes/kaelen.tres",
	"res://assets/resources/heroes/lyra.tres",
	"res://assets/resources/heroes/seraphina.tres",
	"res://assets/resources/heroes/thrain.tres",
	"res://assets/resources/heroes/sylvan.tres",
	"res://assets/resources/heroes/valeria.tres",
	"res://assets/resources/heroes/eldrin.tres"
]

const INTRO_SCENE := "res://scenes/ui/IntroCinematic.tscn"

@onready var header_label: Label = $SafeArea/RootVBox/TopBar/TitleLabel
@onready var upgrades_btn: Button = $SafeArea/RootVBox/TopBar/UpgradesBtn
@onready var settings_btn: Button = $SafeArea/RootVBox/TopBar/SettingsBtn
@onready var upgrade_shop: UpgradeShop = $UpgradeShop
@onready var hero_list: VBoxContainer = $SafeArea/RootVBox/Content/HeroListScroll/HeroList
@onready var hero_portrait: TextureRect = $SafeArea/RootVBox/Content/DetailsPanel/Margin/VBox/HeroHeader/PortraitFrame/PortraitTex
@onready var hero_name_label: Label = $SafeArea/RootVBox/Content/DetailsPanel/Margin/VBox/HeroHeader/NameBox/NameLabel
@onready var hero_role_label: Label = $SafeArea/RootVBox/Content/DetailsPanel/Margin/VBox/HeroHeader/NameBox/RoleLabel
@onready var stats_label: Label = $SafeArea/RootVBox/Content/DetailsPanel/Margin/VBox/StatsLabel
@onready var lore_label: Label = $SafeArea/RootVBox/Content/DetailsPanel/Margin/VBox/LoreLabel
@onready var diff_label: Label = $SafeArea/RootVBox/BottomBar/DiffLabel
@onready var diff_option: OptionButton = $SafeArea/RootVBox/BottomBar/DiffOption
@onready var play_btn: Button = $SafeArea/RootVBox/BottomBar/PlayBtn
@onready var settings_menu: SettingsMenu = $SettingsMenu

var _heroes: Array[HeroStats] = []
var _selected_index: int = 0
var _kit_row: HBoxContainer = null
var _preview_sprite: Sprite2D = null
var _preview_anim_t: float = 0.0
var _preview_has_sheet: bool = false

func _ready() -> void:
	_load_heroes()
	_populate_hero_buttons()
	settings_btn.pressed.connect(func(): settings_menu.open_menu())
	upgrades_btn.pressed.connect(func(): upgrade_shop.open_shop())
	play_btn.pressed.connect(_on_play_pressed)
	diff_option.item_selected.connect(_on_difficulty_selected)
	LocalizationManager.language_changed.connect(_refresh_all_texts)

	_setup_kit_strip()
	_setup_live_preview()
	_select_hero(0)
	_refresh_all_texts("")

func _setup_live_preview() -> void:
	var frame := hero_portrait.get_parent() as Control
	if frame == null:
		return
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(56, 56)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_sprite = Sprite2D.new()
	_preview_sprite.position = Vector2(28.0, 32.0)
	_preview_sprite.scale = Vector2(0.82, 0.82)
	holder.add_child(_preview_sprite)
	var hdr := frame.get_parent()
	if hdr != null:
		hdr.add_child(holder)

func _process(delta: float) -> void:
	if _preview_sprite != null and _preview_has_sheet:
		_preview_anim_t += delta
		_preview_sprite.frame = int(_preview_anim_t * 7.0) % 4

func _setup_kit_strip() -> void:
	var details_vbox := lore_label.get_parent()
	if details_vbox == null:
		return
	_kit_row = HBoxContainer.new()
	_kit_row.add_theme_constant_override("separation", 6)
	_kit_row.alignment = BoxContainer.ALIGNMENT_CENTER
	details_vbox.add_child(_kit_row)

func _refresh_kit_strip(hero_id: String) -> void:
	if _kit_row == null:
		return
	for ch in _kit_row.get_children():
		ch.queue_free()
	var is_es := TranslationServer.get_locale().begins_with("es")
	var kit_desc := {
		"kaelen": ["Corte 3x", "Tajo Ígneo", "Dash", "Furia Solar"] if is_es else ["3x Slash", "Fire Cleave", "Dash", "Solar Fury"],
		"lyra": ["Dagas", "Abanico x5", "Dash", "Tormenta"] if is_es else ["Daggers", "5x Fan", "Dash", "Storm"],
		"seraphina": ["Orbe Gélido", "Nova Hielo", "Dash", "Ventisca"] if is_es else ["Frost Orb", "Ice Nova", "Dash", "Blizzard"],
		"thrain": ["Martillo", "Escudo+Cura", "Dash", "Seísmo"] if is_es else ["Hammer", "Heal Slam", "Dash", "Quake"],
		"sylvan": ["Arco", "Flecha Raíz", "Disparo+Dash", "Tiro Solar"] if is_es else ["Bow", "Root Shot", "Dash Shot", "Sunbeam"],
		"valeria": ["Látigo", "Pacto Sangre", "Dash", "Eclipse"] if is_es else ["Whip", "Blood Pact", "Dash", "Eclipse"],
		"eldrin": ["Rayo", "Onda Cronos", "Dash", "Paradoja"] if is_es else ["Bolt", "Time Wave", "Dash", "Paradox"]
	}
	var names: Array = kit_desc.get(hero_id, ["Ataque", "Habilidad", "Dash", "Ultimate"])
	var icons := [
		"res://assets/sprites/ui/icon_attack_%s.png" % hero_id,
		"res://assets/sprites/ui/icon_skill_%s.png" % hero_id,
		"res://assets/sprites/ui/icon_dash.png",
		"res://assets/sprites/ui/icon_ult_%s.png" % hero_id
	]
	for i in range(4):
		var slot := VBoxContainer.new()
		slot.alignment = BoxContainer.ALIGNMENT_CENTER
		var tex_r := TextureRect.new()
		tex_r.custom_minimum_size = Vector2(28, 28)
		tex_r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var ip: String = icons[i]
		if ResourceLoader.exists(ip):
			tex_r.texture = load(ip) as Texture2D
		slot.add_child(tex_r)
		var lbl := Label.new()
		lbl.text = str(names[i])
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 9)
		lbl.add_theme_color_override("font_color", Color(0.95, 0.88, 0.66))
		slot.add_child(lbl)
		_kit_row.add_child(slot)

func _load_heroes() -> void:
	_heroes.clear()
	for path in HERO_PATHS:
		var res := load(path) as HeroStats
		if res:
			_heroes.append(res)

func _populate_hero_buttons() -> void:
	for child in hero_list.get_children():
		child.queue_free()

	for i in range(_heroes.size()):
		var h := _heroes[i]
		var btn := Button.new()
		btn.text = h.display_name
		btn.custom_minimum_size = Vector2(96, 26)
		btn.pressed.connect(_select_hero.bind(i))
		hero_list.add_child(btn)

func _select_hero(index: int) -> void:
	if index < 0 or index >= _heroes.size():
		return
	_selected_index = index
	var h := _heroes[index]
	GameManager.set_hero(h)
	var sfx_map := {
		"kaelen": "res://assets/audio/sfx/sword_slash.ogg",
		"lyra": "res://assets/audio/sfx/dagger_swing.wav",
		"seraphina": "res://assets/audio/sfx/fire_cast.ogg",
		"thrain": "res://assets/audio/sfx/hammer_swing.wav",
		"sylvan": "res://assets/audio/sfx/bow_shot.ogg",
		"valeria": "res://assets/audio/sfx/whip_slash.wav",
		"eldrin": "res://assets/audio/sfx/arcane_zap.ogg"
	}
	if is_inside_tree():
		AudioManager.play_sfx_path(String(sfx_map.get(h.hero_id, "res://assets/audio/sfx/ui_click.ogg")), 0.08, -4.0)
	_update_hero_details()

func _update_hero_details() -> void:
	if _heroes.is_empty():
		return
	var h := _heroes[_selected_index]
	var p_path := "res://assets/sprites/portraits/%s.jpg" % h.hero_id
	if ResourceLoader.exists(p_path):
		hero_portrait.texture = load(p_path) as Texture2D
	hero_name_label.text = "%s — %s" % [h.display_name, tr(h.title)]
	hero_role_label.text = tr(h.role)
	stats_label.text = "%s: %d  |  %s: %d  |  %s: %d  |  %s: %d  |  %s: %d%%" % [
		tr("STAT_HP"), int(h.max_hp),
		tr("STAT_ATK"), int(h.attack),
		tr("STAT_DEF"), int(h.defense),
		tr("STAT_SPD"), int(h.move_speed),
		tr("STAT_CRIT"), int(round(h.crit_chance * 100.0))
	]
	lore_label.text = tr(h.backstory)
	_refresh_kit_strip(h.hero_id)
	if _preview_sprite != null:
		var sheet_path := "res://assets/sprites/heroes/hero_%s_sheet.png" % h.hero_id
		if ResourceLoader.exists(sheet_path):
			_preview_sprite.texture = load(sheet_path) as Texture2D
			_preview_sprite.hframes = 4
			_preview_sprite.vframes = 2
			_preview_sprite.frame = 0
			_preview_has_sheet = true
		else:
			_preview_has_sheet = false

func _refresh_all_texts(_locale: String) -> void:
	header_label.text = tr("UI_SELECT_HERO")
	upgrades_btn.text = tr("UI_UPGRADES")
	settings_btn.text = tr("UI_SETTINGS")
	diff_label.text = tr("UI_DIFFICULTY")
	play_btn.text = tr("UI_PLAY")

	var prev_diff := GameManager.difficulty.level if GameManager.difficulty else DifficultyConfig.Level.WARRIOR
	diff_option.clear()
	diff_option.add_item(tr("DIFF_APPRENTICE"), DifficultyConfig.Level.APPRENTICE)
	diff_option.add_item(tr("DIFF_WARRIOR"), DifficultyConfig.Level.WARRIOR)
	diff_option.add_item(tr("DIFF_VETERAN"), DifficultyConfig.Level.VETERAN)
	diff_option.add_item(tr("DIFF_ABYSS"), DifficultyConfig.Level.ABYSS)
	diff_option.selected = int(prev_diff)

	_update_hero_details()

func _on_difficulty_selected(index: int) -> void:
	GameManager.set_difficulty(index as DifficultyConfig.Level)

func _on_play_pressed() -> void:
	GameManager.reset_run_state()
	get_tree().change_scene_to_file(INTRO_SCENE)
