class_name SettingsMenu
extends Control

## In-game Settings overlay allowing live language switching (Auto/EN/ES),
## Music/SFX volume sliders, and toggling mobile Touch Controls.

@onready var title_label: Label = $CenterContainer/Panel/Margin/VBox/TitleLabel
@onready var lang_label: Label = $CenterContainer/Panel/Margin/VBox/LangRow/LangLabel
@onready var lang_option: OptionButton = $CenterContainer/Panel/Margin/VBox/LangRow/LangOption
@onready var music_label: Label = $CenterContainer/Panel/Margin/VBox/MusicRow/MusicLabel
@onready var music_slider: HSlider = $CenterContainer/Panel/Margin/VBox/MusicRow/MusicSlider
@onready var sfx_label: Label = $CenterContainer/Panel/Margin/VBox/SfxRow/SfxLabel
@onready var sfx_slider: HSlider = $CenterContainer/Panel/Margin/VBox/SfxRow/SfxSlider
@onready var touch_check: CheckButton = $CenterContainer/Panel/Margin/VBox/TouchCheck
@onready var close_btn: Button = $CenterContainer/Panel/Margin/VBox/CloseBtn

const MODES := ["auto", "en", "es"]

func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().set_quit_on_go_back(false)
	lang_option.item_selected.connect(_on_language_selected)
	music_slider.value_changed.connect(func(val: float): AudioManager.set_music_volume(val))
	sfx_slider.value_changed.connect(func(val: float): AudioManager.set_sfx_volume(val))
	touch_check.toggled.connect(_on_touch_toggled)
	close_btn.pressed.connect(close_menu)
	_add_tutorial_reset_btn()
	_add_pause_nav_buttons()
	LocalizationManager.language_changed.connect(_refresh_texts)
	_refresh_texts("")

func _add_pause_nav_buttons() -> void:
	var vbox := close_btn.get_parent()
	if vbox == null:
		return
	var is_es := TranslationServer.get_locale().begins_with("es")

	var main_menu_btn := Button.new()
	main_menu_btn.name = "MainMenuBtn"
	main_menu_btn.text = "MENÚ PRINCIPAL" if is_es else "MAIN MENU"
	main_menu_btn.pressed.connect(func():
		visible = false
		AudioManager.set_ducked(false)
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/ui/TitleScreen.tscn")
	)
	vbox.add_child(main_menu_btn)

	var quit_btn := Button.new()
	quit_btn.name = "QuitGameBtn"
	quit_btn.text = "SALIR DEL JUEGO" if is_es else "QUIT GAME"
	quit_btn.pressed.connect(func():
		get_tree().quit()
	)
	vbox.add_child(quit_btn)

func _add_tutorial_reset_btn() -> void:
	var vbox := close_btn.get_parent()
	if vbox == null:
		return
	var btn := Button.new()
	btn.name = "ResetTutBtn"
	btn.text = "VER CONSEJOS" if TranslationServer.get_locale().begins_with("es") else "SHOW TIPS"
	btn.pressed.connect(func():
		var cfg := ConfigFile.new()
		cfg.load("user://settings.cfg")
		cfg.set_value("tutorial", "seen", false)
		cfg.save("user://settings.cfg")
		AudioManager.play_sfx_path("res://assets/audio/sfx/loot_pickup.wav", 0.05, -2.0)
		btn.text = "✓"
	)
	vbox.add_child(btn)
	vbox.move_child(btn, close_btn.get_index())

func open_menu() -> void:
	_sync_controls()
	_refresh_texts("")
	visible = true
	AudioManager.set_ducked(true)
	if get_tree().current_scene != null and not (get_tree().current_scene is TitleScreen) and not (get_tree().current_scene is HeroSelect):
		get_tree().paused = true

func close_menu() -> void:
	visible = false
	AudioManager.set_ducked(false)
	get_tree().paused = false

func toggle_menu() -> void:
	if visible:
		close_menu()
	else:
		open_menu()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if _can_toggle_pause():
			toggle_menu()
			get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _can_toggle_pause():
			toggle_menu()

func _can_toggle_pause() -> bool:
	var cur := get_tree().current_scene
	if cur == null:
		return false
	if visible:
		return true
	if get_tree().paused:
		return false
	return not (cur is TitleScreen) and not (cur is HeroSelect)

func _sync_controls() -> void:
	var idx := MODES.find(LocalizationManager.current_mode)
	if idx >= 0:
		lang_option.selected = idx
	music_slider.value = AudioManager.music_volume
	sfx_slider.value = AudioManager.sfx_volume
	touch_check.button_pressed = GameManager.is_mobile_ui_visible

func _refresh_texts(_locale: String) -> void:
	title_label.text = tr("UI_SETTINGS")
	lang_label.text = tr("UI_LANGUAGE")
	music_label.text = tr("UI_MUSIC_VOL")
	sfx_label.text = tr("UI_SFX_VOL")
	touch_check.text = tr("UI_TOUCH_CONTROLS")
	close_btn.text = tr("UI_CLOSE")
	var vbox := close_btn.get_parent()
	if vbox != null:
		var is_es := TranslationServer.get_locale().begins_with("es")
		var mm := vbox.get_node_or_null("MainMenuBtn") as Button
		if mm != null:
			mm.text = "MENÚ PRINCIPAL" if is_es else "MAIN MENU"
			var cur := get_tree().current_scene
			mm.visible = cur != null and not (cur is TitleScreen)
		var qb := vbox.get_node_or_null("QuitGameBtn") as Button
		if qb != null:
			qb.text = "SALIR DEL JUEGO" if is_es else "QUIT GAME"
		var rt := vbox.get_node_or_null("ResetTutBtn") as Button
		if rt != null:
			rt.text = "VER CONSEJOS" if is_es else "SHOW TIPS"

	var prev := lang_option.selected
	lang_option.clear()
	lang_option.add_item(tr("UI_LANG_AUTO"), 0)
	lang_option.add_item(tr("UI_LANG_EN"), 1)
	lang_option.add_item(tr("UI_LANG_ES"), 2)
	lang_option.selected = clampi(prev if prev >= 0 else MODES.find(LocalizationManager.current_mode), 0, 2)

func _on_language_selected(index: int) -> void:
	if index >= 0 and index < MODES.size():
		LocalizationManager.apply_language(MODES[index])

func _on_touch_toggled(enabled: bool) -> void:
	GameManager.is_mobile_ui_visible = enabled
	for node in get_tree().get_nodes_in_group("touch_controls"):
		node.visible = enabled
