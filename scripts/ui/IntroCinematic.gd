class_name IntroCinematic
extends Control

## Skippable 16-bit pixel-art intro sequence with 3 full-screen illustrations.

const NEXT_SCENE := "res://scenes/maps/Map1_Oakhaven.tscn"
const LINES := ["INTRO_LINE_1", "INTRO_LINE_2", "INTRO_LINE_3"]
const SLIDES := [
	"res://assets/sprites/cinematic/intro_1.jpg",
	"res://assets/sprites/cinematic/intro_2.jpg",
	"res://assets/sprites/cinematic/intro_3.jpg"
]

@onready var slide_tex: TextureRect = $SlideArt
@onready var text_label: Label = $SafeArea/VBox/StoryPanel/Margin/TextLabel
@onready var next_btn: Button = $SafeArea/VBox/BottomRow/NextBtn
@onready var skip_btn: Button = $SafeArea/VBox/BottomRow/SkipBtn

var _line_index: int = 0

func _ready() -> void:
	next_btn.pressed.connect(_on_next)
	skip_btn.pressed.connect(_finish)
	if ResourceLoader.exists("res://assets/audio/ambience/forest_oakhaven.mp3"):
		AudioManager.play_ambience(load("res://assets/audio/ambience/forest_oakhaven.mp3"))
	if ResourceLoader.exists("res://assets/audio/music/forest_flute.ogg"):
		AudioManager.play_music(load("res://assets/audio/music/forest_flute.ogg"))
	_show_line()

func _show_line() -> void:
	if ResourceLoader.exists(SLIDES[_line_index]):
		slide_tex.texture = load(SLIDES[_line_index]) as Texture2D
	text_label.text = tr(LINES[_line_index])
	next_btn.text = tr("UI_NEXT")
	skip_btn.text = tr("UI_SKIP")

func _on_next() -> void:
	_line_index += 1
	if _line_index >= LINES.size():
		_finish()
	else:
		_show_line()

func _finish() -> void:
	get_tree().change_scene_to_file(NEXT_SCENE)
