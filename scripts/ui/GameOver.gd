class_name GameOver
extends Control

## Overlay shown when the hero's HP reaches 0, allowing Retry or Back to Menu.

@onready var title_label: Label = $Center/Panel/Margin/VBox/TitleLabel
@onready var retry_btn: Button = $Center/Panel/Margin/VBox/RetryBtn
@onready var menu_btn: Button = $Center/Panel/Margin/VBox/MenuBtn

var _stats_label: Label = null
var _shop_btn: Button = null
var _shop_overlay: UpgradeShop = null

func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	retry_btn.pressed.connect(_on_retry)
	menu_btn.pressed.connect(_on_menu)
	_setup_retention_ui()

func _setup_retention_ui() -> void:
	var vbox := title_label.get_parent()
	if vbox == null:
		return
	_stats_label = Label.new()
	_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stats_label.add_theme_font_size_override("font_size", 11)
	_stats_label.add_theme_color_override("font_color", Color(0.95, 0.88, 0.66))
	vbox.add_child(_stats_label)
	vbox.move_child(_stats_label, retry_btn.get_index())

	_shop_btn = Button.new()
	_shop_btn.pressed.connect(_open_sanctuary)
	vbox.add_child(_shop_btn)
	vbox.move_child(_shop_btn, menu_btn.get_index())

func _open_sanctuary() -> void:
	if _shop_overlay == null and ResourceLoader.exists("res://scenes/ui/UpgradeShop.tscn"):
		var packed := load("res://scenes/ui/UpgradeShop.tscn") as PackedScene
		_shop_overlay = packed.instantiate() as UpgradeShop
		_shop_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(_shop_overlay)
	if _shop_overlay != null:
		_shop_overlay.open_shop()

func show_game_over() -> void:
	var is_es := TranslationServer.get_locale().begins_with("es")
	title_label.text = tr("UI_GAME_OVER")
	if _stats_label != null:
		_stats_label.text = GameManager.format_run_summary()
	if _shop_btn != null:
		_shop_btn.text = ("SANTUARIO (%d Almas)" if is_es else "SANCTUARY (%d Souls)") % GameManager.souls
	retry_btn.text = tr("UI_RETRY")
	menu_btn.text = tr("UI_BACK_MENU")
	visible = true
	AudioManager.set_ducked(true)
	get_tree().paused = true

func _on_retry() -> void:
	AudioManager.set_ducked(false)
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_menu() -> void:
	AudioManager.set_ducked(false)
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/ui/HeroSelect.tscn")
