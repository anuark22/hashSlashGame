class_name BoonSelect
extends Control

## Hades-style 3-card blessing picker overlay.

signal boon_chosen(boon: BoonData)

@onready var header_label: Label = $Center/VBox/HeaderLabel
@onready var cards_row: HBoxContainer = $Center/VBox/CardsRow

var _choices: Array[BoonData] = []

func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS

func open_choices() -> void:
	var owned_ids: Array[String] = []
	for ob in GameManager.active_boons:
		owned_ids.append(ob.boon_id)
	var pool := BoonData.get_all_boons()
	pool.shuffle()
	var duos := BoonData.get_duo_boons(owned_ids)
	_choices = []
	if not duos.is_empty():
		_choices.append(duos[0])
	for b in pool:
		if _choices.size() >= 3:
			break
		_choices.append(b)

	for child in cards_row.get_children():
		child.queue_free()

	header_label.text = tr("UI_CHOOSE_BOON")
	for boon in _choices:
		var is_duo := boon.boon_id.begins_with("duo_")
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(165, 118)
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var is_raw := boon.title_key != boon.title_key.to_upper() or is_duo
		var title_txt := boon.title_key if is_raw else tr(boon.title_key)
		var desc_txt := boon.desc_key if is_raw else tr(boon.desc_key)
		var badge := "✦ DUO ✦\n" if is_duo else "◆\n"
		btn.text = "%s%s\n\n%s" % [badge, title_txt, desc_txt]
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.14, 0.10, 0.06, 0.96) if is_duo else Color(0.09, 0.08, 0.11, 0.95)
		st.border_color = Color(1.0, 0.80, 0.24) if is_duo else boon.accent_color
		st.set_border_width_all(3 if is_duo else 2)
		st.set_corner_radius_all(5)
		st.set_content_margin_all(10)
		btn.add_theme_stylebox_override("normal", st)
		var st_hov := st.duplicate() as StyleBoxFlat
		st_hov.bg_color = st.bg_color.lightened(0.12)
		st_hov.border_color = st.border_color.lightened(0.22)
		btn.add_theme_stylebox_override("hover", st_hov)
		btn.add_theme_color_override("font_color", Color(1.0, 0.92, 0.62) if is_duo else Color(0.95, 0.94, 0.90))
		btn.pressed.connect(_on_card_picked.bind(boon))
		cards_row.add_child(btn)

	visible = true
	AudioManager.set_ducked(true)
	get_tree().paused = true

func _on_card_picked(boon: BoonData) -> void:
	AudioManager.play_sfx_path("res://assets/audio/sfx/loot_pickup.wav", 0.05, 1.0)
	GameManager.add_boon(boon)
	visible = false
	AudioManager.set_ducked(false)
	get_tree().paused = false
	boon_chosen.emit(boon)
