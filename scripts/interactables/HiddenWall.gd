class_name HiddenWall
extends StaticBody2D

## Destructible hidden wall that reveals a secret chamber/reward when hit
## by a heavy attack or enough regular hits.

signal revealed()

@export var hits_to_break: int = 2
@export var soul_bonus: int = 25

@onready var wall_poly: Polygon2D = $Polygon2D
@onready var hurtbox: HurtboxComponent = $HurtboxComponent

var _current_hits: int = 0

func _ready() -> void:
	hurtbox.hit_received.connect(_on_hit_received)

func _on_hit_received(attack_data: Dictionary) -> void:
	var dmg_steps := 2 if bool(attack_data.get("is_heavy", false)) else 1
	_current_hits += dmg_steps
	wall_poly.modulate = Color(1.0, 0.85, 0.7)
	if _current_hits >= hits_to_break:
		AudioManager.play_sfx_path("res://assets/audio/sfx/wall_break.ogg", 0.08, 0.0)
		GameManager.run_secrets += 1
		GameManager.unlock_achievement("secret_finder")
		GameManager.add_souls(soul_bonus)
		revealed.emit()
		queue_free()
