class_name TouchControls
extends Control

## Responsive mobile touch controls for landscape screens (16:9 to 20:9).
## Features ornate circular icon buttons with press animations & cooldown dimming.

@export var joystick_radius: float = 40.0

@onready var joystick_base: Control = $SafeArea/HBox/LeftZone/JoystickBase
@onready var joystick_knob: Control = $SafeArea/HBox/LeftZone/JoystickBase/Knob

@onready var btn_attack: TextureButton = $SafeArea/HBox/RightZone/ActionArc/BtnAttack
@onready var btn_skill1: TextureButton = $SafeArea/HBox/RightZone/ActionArc/BtnSkill1
@onready var btn_dash: TextureButton = $SafeArea/HBox/RightZone/ActionArc/BtnDash
@onready var btn_jump: TextureButton = $SafeArea/HBox/RightZone/ActionArc/BtnJump
@onready var btn_ultimate: TextureButton = $SafeArea/HBox/RightZone/ActionArc/BtnUltimate

var _joy_touch_index: int = -1
var _joy_origin: Vector2 = Vector2.ZERO

func _ready() -> void:
	add_to_group("touch_controls")
	visible = GameManager.is_mobile_ui_visible
	_reset_joystick()
	_release_all_actions()
	_bind_action_button(btn_attack, "attack")
	_bind_action_button(btn_skill1, "skill_1")
	_bind_action_button(btn_dash, "dash")
	_bind_action_button(btn_jump, "jump")
	_bind_action_button(btn_ultimate, "ultimate")

	await get_tree().process_frame
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty() and players[0] is BaseHero:
		var hero := players[0] as BaseHero
		var hid := hero._hero_id()
		var atk_path := "res://assets/sprites/ui/icon_attack_%s.png" % hid
		var sk_path := "res://assets/sprites/ui/icon_skill_%s.png" % hid
		var ult_path := "res://assets/sprites/ui/icon_ult_%s.png" % hid
		if ResourceLoader.exists(atk_path):
			btn_attack.texture_normal = load(atk_path) as Texture2D
		if ResourceLoader.exists(sk_path):
			btn_skill1.texture_normal = load(sk_path) as Texture2D
		if ResourceLoader.exists(ult_path):
			btn_ultimate.texture_normal = load(ult_path) as Texture2D
		hero.skill_cooldown_updated.connect(_on_cooldown_updated)
		hero.combo_system.ultimate_charge_changed.connect(_on_ult_charge_changed)
		_on_ult_charge_changed(hero.combo_system.ultimate_charge, hero.combo_system.charge_required)

func _bind_action_button(btn: TextureButton, action_name: String) -> void:
	btn.pivot_offset = btn.size * 0.5
	btn.button_down.connect(func():
		Input.action_press(action_name)
		var tw := btn.create_tween()
		tw.tween_property(btn, "scale", Vector2(0.86, 0.86), 0.06)
	)
	btn.button_up.connect(func():
		Input.action_release(action_name)
		var tw := btn.create_tween()
		tw.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.08)
	)

func _on_cooldown_updated(skill_name: String, remaining: float, _total: float) -> void:
	if skill_name == "skill_1":
		btn_skill1.modulate.a = 0.42 if remaining > 0.0 else 1.0
	elif skill_name == "dash":
		btn_dash.modulate.a = 0.42 if remaining > 0.0 else 1.0

func _on_ult_charge_changed(current: float, required: float) -> void:
	var ready := current >= required
	btn_ultimate.modulate = Color(1.2, 1.1, 0.7, 1.0) if ready else Color(0.7, 0.7, 0.7, 0.45)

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

func _exit_tree() -> void:
	_reset_joystick()
	_release_all_actions()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_reset_joystick()
		_release_all_actions()

func _release_all_actions() -> void:
	for act in ["attack", "skill_1", "dash", "jump", "ultimate"]:
		if InputMap.has_action(act) and Input.is_action_pressed(act):
			Input.action_release(act)

func _reset_joystick() -> void:
	_joy_touch_index = -1
	if joystick_knob != null and joystick_base != null:
		joystick_knob.position = (joystick_base.size * 0.5) - (joystick_knob.size * 0.5)
	GameManager.touch_move_vector = Vector2.ZERO
