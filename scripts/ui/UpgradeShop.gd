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

func _on_buy(key: String) -> void:
	if GameManager.try_buy_upgrade(key):
		AudioManager.play_sfx_path("res://assets/audio/sfx/impact_heavy.ogg", 0.08, -3.0)
		_refresh()
