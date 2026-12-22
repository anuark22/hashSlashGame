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
var _cd_skill_label: Label = null
var _cd_dash_label: Label = null
var _ult_ready: bool = false
var _ult_pulse_t: float = 0.0

func _ready() -> void:
	add_to_group("touch_controls")
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = GameManager.is_mobile_ui_visible and not get_tree().paused
	_reset_joystick()
	_release_all_actions()
	_bind_action_button(btn_attack, "attack")
	_bind_action_button(btn_skill1, "skill_1")
	_bind_action_button(btn_dash, "dash")
	_bind_action_button(btn_jump, "jump")
	_bind_action_button(btn_ultimate, "ultimate")
	_cd_skill_label = _create_cd_label(btn_skill1)
	_cd_dash_label = _create_cd_label(btn_dash)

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

func _create_cd_label(btn: TextureButton) -> Label:
	var lbl := Label.new()
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.visible = false
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.80))
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.04))
	lbl.add_theme_constant_override("outline_size", 3)
	btn.add_child(lbl)
	return lbl

func _process(delta: float) -> void:
	var show_touch := GameManager.is_mobile_ui_visible and not get_tree().paused
	if visible != show_touch:
		visible = show_touch
		if not show_touch:
			_reset_joystick()
			_release_all_actions()
	if not show_touch:
		return
	if _ult_ready and btn_ultimate != null:
		_ult_pulse_t += delta * 6.5
		var s := 1.0 + sin(_ult_pulse_t) * 0.075
		btn_ultimate.scale = Vector2(s, s)
		btn_ultimate.modulate = Color(1.22 + sin(_ult_pulse_t) * 0.12, 1.08, 0.68, 1.0)

func _on_cooldown_updated(skill_name: String, remaining: float, _total: float) -> void:
	if skill_name == "skill_1":
		btn_skill1.modulate.a = 0.48 if remaining > 0.0 else 1.0
		if _cd_skill_label != null:
			_cd_skill_label.visible = remaining > 0.05
			_cd_skill_label.text = "%.1f" % remaining
	elif skill_name == "dash":
		btn_dash.modulate.a = 0.48 if remaining > 0.0 else 1.0
		if _cd_dash_label != null:
			_cd_dash_label.visible = remaining > 0.05
			_cd_dash_label.text = "%.1f" % remaining

func _on_ult_charge_changed(current: float, required: float) -> void:
	_ult_ready = current >= required
	if not _ult_ready:
		btn_ultimate.scale = Vector2.ONE
		btn_ultimate.modulate = Color(0.7, 0.7, 0.7, 0.45)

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
