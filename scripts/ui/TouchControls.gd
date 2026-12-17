class_name TouchControls
extends Control

## Responsive mobile touch controls for landscape screens (16:9 to 20:9).
## Left zone: dynamic/virtual joystick. Right zone: ergonomic action buttons.

@export var joystick_radius: float = 28.0

@onready var joystick_base: Control = $SafeArea/HBox/LeftZone/JoystickBase
@onready var joystick_knob: Control = $SafeArea/HBox/LeftZone/JoystickBase/Knob

@onready var btn_attack: Button = $SafeArea/HBox/RightZone/ActionArc/BtnAttack
@onready var btn_skill1: Button = $SafeArea/HBox/RightZone/ActionArc/BtnSkill1
@onready var btn_dash: Button = $SafeArea/HBox/RightZone/ActionArc/BtnDash
@onready var btn_jump: Button = $SafeArea/HBox/RightZone/ActionArc/BtnJump
@onready var btn_ultimate: Button = $SafeArea/HBox/RightZone/ActionArc/BtnUltimate

var _joy_touch_index: int = -1
var _joy_origin: Vector2 = Vector2.ZERO

func _ready() -> void:
	add_to_group("touch_controls")
	visible = GameManager.is_mobile_ui_visible
	_bind_action_button(btn_attack, "attack")
	_bind_action_button(btn_skill1, "skill_1")
	_bind_action_button(btn_dash, "dash")
	_bind_action_button(btn_jump, "jump")
	_bind_action_button(btn_ultimate, "ultimate")
	LocalizationManager.language_changed.connect(_refresh_button_labels)
	_refresh_button_labels("")

func _refresh_button_labels(_locale: String) -> void:
	btn_attack.text = tr("BTN_ATK")
	btn_skill1.text = tr("BTN_SK1")
	btn_dash.text = tr("BTN_DASH")
	btn_jump.text = tr("BTN_JUMP")
	btn_ultimate.text = tr("BTN_ULT")

func _bind_action_button(btn: Button, action_name: String) -> void:
	btn.button_down.connect(func(): Input.action_press(action_name))
	btn.button_up.connect(func(): Input.action_release(action_name))

func _input(event: InputEvent) -> void:
	if not visible:
		return
	var half_width := get_viewport_rect().size.x * 0.45

	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and touch.position.x < half_width and _joy_touch_index == -1:
			_joy_touch_index = touch.index
			_joy_origin = joystick_base.global_position + joystick_base.size * 0.5
			_update_joystick(touch.position)
		elif not touch.pressed and touch.index == _joy_touch_index:
			_reset_joystick()

	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _joy_touch_index:
			_update_joystick(drag.position)

func _update_joystick(pos: Vector2) -> void:
	var offset := pos - _joy_origin
	if offset.length() > joystick_radius:
		offset = offset.normalized() * joystick_radius
	joystick_knob.position = (joystick_base.size * 0.5) - (joystick_knob.size * 0.5) + offset
	GameManager.touch_move_vector = offset / joystick_radius

func _reset_joystick() -> void:
	_joy_touch_index = -1
	joystick_knob.position = (joystick_base.size * 0.5) - (joystick_knob.size * 0.5)
	GameManager.touch_move_vector = Vector2.ZERO
