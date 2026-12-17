class_name GameOver
extends Control

## Overlay shown when the hero's HP reaches 0, allowing Retry or Back to Menu.

@onready var title_label: Label = $Center/Panel/Margin/VBox/TitleLabel
@onready var retry_btn: Button = $Center/Panel/Margin/VBox/RetryBtn
@onready var menu_btn: Button = $Center/Panel/Margin/VBox/MenuBtn

func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	retry_btn.pressed.connect(_on_retry)
	menu_btn.pressed.connect(_on_menu)

func show_game_over() -> void:
	title_label.text = tr("UI_GAME_OVER")
	retry_btn.text = tr("UI_RETRY")
	menu_btn.text = tr("UI_BACK_MENU")
	visible = true
	get_tree().paused = true

func _on_retry() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/ui/HeroSelect.tscn")
