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
	var pool := BoonData.get_all_boons()
	pool.shuffle()
	_choices = pool.slice(0, 3)

	for child in cards_row.get_children():
		child.queue_free()

	header_label.text = tr("UI_CHOOSE_BOON")
	for boon in _choices:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(150, 95)
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.text = "%s\n\n%s" % [tr(boon.title_key), tr(boon.desc_key)]
		btn.modulate = boon.accent_color.lerp(Color.WHITE, 0.35)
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
