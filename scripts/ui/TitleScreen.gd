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

	LocalizationManager.language_changed.connect(func(_l): _refresh_texts())
	_refresh_texts()

	if ResourceLoader.exists("res://assets/audio/music/forest_flute.ogg"):
		AudioManager.play_music(load("res://assets/audio/music/forest_flute.ogg"))
	if ResourceLoader.exists("res://assets/audio/ambience/forest_oakhaven.mp3"):
		AudioManager.play_ambience(load("res://assets/audio/ambience/forest_oakhaven.mp3"))

func _refresh_texts() -> void:
	sub_label.text = tr("UI_TITLE_SUB")
	continue_btn.text = tr("UI_CONTINUE")
	continue_btn.disabled = not GameManager.has_saved_run()
	new_game_btn.text = tr("UI_NEW_GAME")
	settings_btn.text = tr("UI_SETTINGS")
	quit_btn.text = tr("UI_QUIT")
