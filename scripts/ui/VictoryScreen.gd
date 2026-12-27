class_name VictoryScreen
extends Control

## Displayed after defeating Malakor, the Demon King of Ash.

@onready var title_label: Label = $Center/Panel/Margin/VBox/TitleLabel
@onready var sub_label: Label = $Center/Panel/Margin/VBox/SubLabel
@onready var stats_label: Label = $Center/Panel/Margin/VBox/StatsLabel
@onready var menu_btn: Button = $Center/Panel/Margin/VBox/MenuBtn

func _ready() -> void:
	GameManager.unlock_achievement("champion")
	title_label.text = tr("UI_VICTORY_TITLE")
	sub_label.text = tr("UI_VICTORY_SUB")
	var h_name := GameManager.selected_hero.display_name if GameManager.selected_hero else "Hero"
	var diff_name := GameManager.difficulty.display_name if GameManager.difficulty else "Warrior"
	stats_label.text = "%s | %s | %s\n%s" % [h_name, diff_name, tr("HUD_SOULS") % GameManager.souls, GameManager.format_run_summary()]
	menu_btn.text = tr("UI_BACK_MENU")
	menu_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/ui/HeroSelect.tscn"))

	var vbox := menu_btn.get_parent()
	if vbox != null:
		var is_es := TranslationServer.get_locale().begins_with("es")
		var ngp_btn := Button.new()
		ngp_btn.text = "NUEVA PARTIDA+" if is_es else "NEW GAME+"
		ngp_btn.pressed.connect(func():
			var next_lvl := mini(int(GameManager.difficulty.level) + 1, DifficultyConfig.Level.ABYSS)
			GameManager.set_difficulty(next_lvl as DifficultyConfig.Level)
			GameManager.reset_run_state(true)
			get_tree().change_scene_to_file("res://scenes/maps/Map1_Oakhaven.tscn")
		)
		vbox.add_child(ngp_btn)
		vbox.move_child(ngp_btn, menu_btn.get_index())
