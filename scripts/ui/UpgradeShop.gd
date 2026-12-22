class_name UpgradeShop
extends Control

## Responsive Sanctuary Upgrades modal where players spend Souls
## on permanent meta-progression ranks (Vitality, Might, Swiftness, Fortune).

@onready var title_label: Label = $Center/Panel/Margin/VBox/Header/TitleLabel
@onready var souls_label: Label = $Center/Panel/Margin/VBox/Header/SoulsLabel
@onready var rows_box: VBoxContainer = $Center/Panel/Margin/VBox/Rows
@onready var close_btn: Button = $Center/Panel/Margin/VBox/CloseBtn

const UPGRADE_DEFS := [
	{"key": "vitality", "label_key": "UPG_VITALITY"},
	{"key": "might", "label_key": "UPG_MIGHT"},
	{"key": "swiftness", "label_key": "UPG_SWIFTNESS"},
	{"key": "fortune", "label_key": "UPG_FORTUNE"}
]

func _ready() -> void:
	visible = false
	close_btn.pressed.connect(func(): visible = false)
	LocalizationManager.language_changed.connect(func(_l): _refresh())
	GameManager.souls_changed.connect(func(_s): _refresh())
	_refresh()

func open_shop() -> void:
	_refresh()
	visible = true

func _refresh() -> void:
	title_label.text = tr("UI_UPGRADES")
	souls_label.text = tr("HUD_SOULS") % GameManager.souls
	close_btn.text = tr("UI_CLOSE")

	for child in rows_box.get_children():
		child.queue_free()

	for def in UPGRADE_DEFS:
		var k: String = def.key
		var rank := int(GameManager.perm_upgrades.get(k, 0))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = tr(def.label_key)
		row.add_child(lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(150, 24)
		if rank >= GameManager.MAX_UPGRADE_RANK:
			btn.text = tr("UI_MAXED")
			btn.disabled = true
		else:
			var cost := GameManager.get_upgrade_cost(k)
			btn.text = tr("UI_RANK") % [rank, GameManager.MAX_UPGRADE_RANK, cost]
			btn.disabled = GameManager.souls < cost
			btn.pressed.connect(_on_buy.bind(k))
		row.add_child(btn)
		rows_box.add_child(row)

	# Hero Mastery (3-branch lightweight talent tree)
	var is_es := TranslationServer.get_locale().begins_with("es")
	var hid := GameManager.selected_hero.hero_id if GameManager.selected_hero else "kaelen"
	var hname := GameManager.selected_hero.display_name if GameManager.selected_hero else "Kaelen"
	var m := GameManager.get_hero_mastery(hid)
	var pts := int(m.get("points", 0))

	var sep := HSeparator.new()
	rows_box.add_child(sep)

	var m_hdr := Label.new()
	m_hdr.text = ("MAESTRÍA: %s  (Pts: %d)" % [hname, pts]) if is_es else ("MASTERY: %s  (Pts: %d)" % [hname, pts])
	m_hdr.add_theme_color_override("font_color", Color(0.96, 0.80, 0.34))
	rows_box.add_child(m_hdr)

	var branches := [
		{"key": "offense", "es": "Ofensiva (+6% ATK / +2% CRIT)", "en": "Offense (+6% ATK / +2% CRIT)"},
		{"key": "survival", "es": "Supervivencia (+20 HP / +3 DEF)", "en": "Survival (+20 HP / +3 DEF)"},
		{"key": "tech", "es": "Técnica (+8% SPD)", "en": "Tech (+8% SPD)"}
	]
	for bdef in branches:
		var bk: String = bdef.key
		var brank := int(m.get(bk, 0))
		var brow := HBoxContainer.new()
		brow.add_theme_constant_override("separation", 8)
		var blbl := Label.new()
		blbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		blbl.text = String(bdef["es" if is_es else "en"])
		brow.add_child(blbl)
		var bbtn := Button.new()
		bbtn.custom_minimum_size = Vector2(150, 24)
		if brank >= GameManager.MAX_MASTERY_RANK:
			bbtn.text = tr("UI_MAXED")
			bbtn.disabled = true
		else:
			bbtn.text = "%d/%d  (+1)" % [brank, GameManager.MAX_MASTERY_RANK]
			bbtn.disabled = pts <= 0
			bbtn.pressed.connect(_on_buy_mastery.bind(hid, bk))
		brow.add_child(bbtn)
		rows_box.add_child(brow)

func _on_buy_mastery(hero_id: String, branch: String) -> void:
	if GameManager.try_spend_mastery(hero_id, branch):
		AudioManager.play_sfx_path("res://assets/audio/sfx/loot_pickup.wav", 0.08, 1.1)
		_refresh()

func _on_buy(key: String) -> void:
	if GameManager.try_buy_upgrade(key):
		AudioManager.play_sfx_path("res://assets/audio/sfx/impact_heavy.ogg", 0.08, -3.0)
		_refresh()
