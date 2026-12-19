extends Node

## Manages EN/ES localization: auto-detects OS language on first launch,
## loads translations from CSV, and persists user language preference.

signal language_changed(locale: String)

const SETTINGS_PATH := "user://settings.cfg"
const CSV_PATH := "res://assets/localization/translations.csv"
const SUPPORTED_LOCALES := ["en", "es"]

var current_mode: String = "auto" # "auto", "en", or "es"

func _ready() -> void:
	_load_translations()
	_load_saved_preference()
	apply_language(current_mode)

func _load_translations() -> void:
	# Compiled .translation resources are always bundled inside APK/PCK exports
	var loaded_any := false
	for loc in SUPPORTED_LOCALES:
		var tres_path := "res://assets/localization/translations.%s.translation" % loc
		if ResourceLoader.exists(tres_path):
			var tr_res := ResourceLoader.load(tres_path) as Translation
			if tr_res != null:
				TranslationServer.add_translation(tr_res)
				loaded_any = true
	if loaded_any:
		return
	_load_csv_translations()

func _load_csv_translations() -> void:
	if not FileAccess.file_exists(CSV_PATH):
		return
	var file := FileAccess.open(CSV_PATH, FileAccess.READ)
	if file == null:
		return

	var header := file.get_csv_line()
	if header.size() < 3:
		return

	var translations := {}
	for i in range(1, header.size()):
		var loc := header[i].strip_edges()
		var t := Translation.new()
		t.locale = loc
		translations[i] = t

	while not file.eof_reached():
		var row := file.get_csv_line()
		if row.size() < 2 or row[0].strip_edges().is_empty():
			continue
		var key := row[0].strip_edges()
		for i in range(1, mini(row.size(), header.size())):
			(translations[i] as Translation).add_message(key, row[i])

	for t in translations.values():
		TranslationServer.add_translation(t)

func _load_saved_preference() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		current_mode = str(cfg.get_value("localization", "mode", "auto"))

func apply_language(mode: String) -> void:
	current_mode = mode
	var target_locale := mode
	if mode == "auto" or mode not in SUPPORTED_LOCALES:
		var sys_lang := OS.get_locale_language().to_lower()
		target_locale = "es" if sys_lang == "es" else "en"

	TranslationServer.set_locale(target_locale)
	_save_preference()
	language_changed.emit(target_locale)

func _save_preference() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("localization", "mode", current_mode)
	cfg.save(SETTINGS_PATH)
